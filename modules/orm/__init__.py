"""
orm - a small pure-Swalang object-relational mapper backed by sqlite.

Example::

    import orm

    class User(orm.Model):
        _table = "users"
        _fields = {
            "id": orm.AutoField(),
            "name": orm.TextField(nullable=False),
            "age": orm.IntegerField(default=0),
        }

    orm.connect("app.db")
    User.create_table()
    user = User(name="Amani", age=30).save()
    assert User.get(id=user.id).name == "Amani"
"""

import sqlite
import json

__version__ = "1.0.0"

_DATABASE = None
_MODEL_DATABASES = {}
_TABLES = {}
_FIELD_SEQUENCE = 0


class ORMError(Exception):
    pass


class DoesNotExist(ORMError):
    pass


class MultipleObjectsReturned(ORMError):
    pass


class IntegrityError(ORMError):
    pass


def _quote(name):
    return '"' + name.replace('"', '""') + '"'


def _class_name(cls):
    return str(cls).split("'")[1]


def _join(parts, separator):
    result = ""
    for i in range(len(parts)):
        if i > 0:
            result = result + separator
        result = result + parts[i]
    return result


class Database:
    """A thin wrapper around a sqlite connection."""

    def __init__(self, path):
        self.path = path
        self.connection = sqlite.connect(path)
        self.connection.execute("PRAGMA foreign_keys = ON")

    def execute(self, sql, parameters=None):
        try:
            if parameters is None:
                return self.connection.execute(sql)
            return self.connection.execute(sql, tuple(parameters))
        except Exception as error:
            message = str(error)
            lowered = message.lower()
            if "unique" in lowered or "constraint" in lowered or "foreign key" in lowered:
                raise IntegrityError(message)
            raise error

    def execute_close(self, sql, parameters=None):
        cursor = self.execute(sql, parameters)
        cursor.close()
        return cursor

    def fetchall(self, sql, parameters=None):
        cursor = self.execute(sql, parameters)
        rows = cursor.fetchall()
        cursor.close()
        return rows

    def fetchone(self, sql, parameters=None):
        cursor = self.execute(sql, parameters)
        row = cursor.fetchone()
        cursor.close()
        return row

    def run(self, sql, parameters=None):
        cursor = self.execute(sql, parameters)
        result = (cursor.rowcount, cursor.lastrowid)
        cursor.close()
        return result

    def query(self, sql, parameters=None):
        return self.fetchall(sql, parameters)

    def transaction(self):
        return Transaction(self)

    def close(self):
        self.connection.close()


class Transaction:
    def __init__(self, database):
        self.database = database
        self._finished = False

    def begin(self):
        self.database.execute_close("BEGIN")
        self._finished = False
        return self

    def commit(self):
        if not self._finished:
            self.database.execute_close("COMMIT")
            self._finished = True
        return self

    def rollback(self):
        if not self._finished:
            self.database.execute_close("ROLLBACK")
            self._finished = True
        return self

    def __enter__(self):
        return self.begin()

    def __exit__(self, exc_type, exc_value, traceback):
        if self._finished:
            return False
        if exc_type is None:
            self.commit()
        else:
            self.rollback()
        return False


class Field:
    def __init__(self, primary_key=False, nullable=True, default=None, default_factory=None, unique=False):
        global _FIELD_SEQUENCE
        self._sequence = _FIELD_SEQUENCE
        _FIELD_SEQUENCE = _FIELD_SEQUENCE + 1
        self.primary_key = primary_key
        self.nullable = nullable
        self.default = default
        self.default_factory = default_factory
        self.unique = unique
        self.auto_increment = False
        self.name = None
        self.model = None

    def bind(self, model, name):
        self.model = model
        self.name = name
        return self

    def column_name(self):
        return self.name

    def sql_type(self):
        return "TEXT"

    def sql_definition(self):
        parts = [_quote(self.column_name()), self.sql_type()]
        if self.primary_key:
            parts.append("PRIMARY KEY")
        if self.auto_increment:
            parts.append("AUTOINCREMENT")
        if not self.nullable:
            parts.append("NOT NULL")
        if self.unique:
            parts.append("UNIQUE")
        if self.default is not None:
            parts.append("DEFAULT " + self._literal(self.default))
        return _join(parts, " ")

    def _literal(self, value):
        if value is None:
            return "NULL"
        if value is True:
            return "1"
        if value is False:
            return "0"
        if isinstance(value, (int, float)):
            return str(value)
        return "'" + str(value).replace("'", "''") + "'"

    def default_value(self):
        if self.default_factory is not None:
            return self.default_factory()
        if self.default is not None:
            return self.default
        return None

    def to_db(self, value):
        return value

    def from_db(self, value):
        return value


class AutoField(Field):
    def __init__(self):
        super().__init__(primary_key=True, nullable=False)
        self.auto_increment = True

    def sql_type(self):
        return "INTEGER"

    def to_db(self, value):
        return value

    def from_db(self, value):
        return value


class IntegerField(Field):
    def sql_type(self):
        return "INTEGER"

    def to_db(self, value):
        if value is None:
            return None
        return int(value)

    def from_db(self, value):
        if value is None:
            return None
        return int(value)


class FloatField(Field):
    def sql_type(self):
        return "REAL"

    def to_db(self, value):
        if value is None:
            return None
        return float(value)

    def from_db(self, value):
        if value is None:
            return None
        return float(value)


class TextField(Field):
    def sql_type(self):
        return "TEXT"

    def to_db(self, value):
        if value is None:
            return None
        return str(value)

    def from_db(self, value):
        return value


class BooleanField(Field):
    def sql_type(self):
        return "INTEGER"

    def to_db(self, value):
        if value is None:
            return None
        return 1 if value else 0

    def from_db(self, value):
        if value is None:
            return None
        return value != 0


class BlobField(Field):
    def sql_type(self):
        return "BLOB"

    def to_db(self, value):
        if value is None:
            return None
        return bytes(value)

    def from_db(self, value):
        return value


class JSONField(Field):
    def sql_type(self):
        return "TEXT"

    def to_db(self, value):
        if value is None:
            return None
        return json.dumps(value)

    def from_db(self, value):
        if value is None:
            return None
        return json.loads(value)


class DateTimeField(Field):
    """Store an ISO-8601 string or any value whose str() is ISO-like."""

    def sql_type(self):
        return "TEXT"

    def to_db(self, value):
        if value is None:
            return None
        return str(value)

    def from_db(self, value):
        return value


class ForeignKey(IntegerField):
    """An integer column that references another model's primary key."""

    def __init__(self, to, on_delete="CASCADE", related_name=None, **kwargs):
        super().__init__(**kwargs)
        self.to = to
        self.on_delete = on_delete
        self.related_name = related_name

    def column_name(self):
        return self.name + "_id"

    def related_model(self):
        if self.to in Model._registry:
            return Model._registry[self.to]
        return None

    def sql_definition(self):
        parts = [_quote(self.column_name()), "INTEGER"]
        if not self.nullable:
            parts.append("NOT NULL")
        if self.unique:
            parts.append("UNIQUE")
        target = self.related_model()
        if target is not None:
            target._ensure_bound()
            parts.append("REFERENCES " + _quote(target.table_name()) + "(" + _quote(target.pk_name()) + ")")
            if self.on_delete == "CASCADE":
                parts.append("ON DELETE CASCADE")
        return _join(parts, " ")


class Model:
    """Base class for ORM models."""

    _table = None
    _fields = {}
    _database = None
    _registry = {}

    def __init__(self, **kwargs):
        self._persisted = False
        cls = type(self)
        cls._ensure_bound()
        for name in cls.field_names():
            field = cls._fields[name]
            if isinstance(field, ForeignKey):
                column = field.column_name()
                if name in kwargs:
                    related = kwargs[name]
                    if related is None:
                        setattr(self, column, None)
                    else:
                        setattr(self, column, related.pk_value())
                        setattr(self, name, related)
                elif column in kwargs:
                    setattr(self, column, kwargs[column])
                else:
                    setattr(self, column, field.default_value())
            else:
                if name in kwargs:
                    setattr(self, name, kwargs[name])
                else:
                    setattr(self, name, field.default_value())

    @classmethod
    def _ensure_bound(cls):
        if cls is Model:
            return cls
        if cls._table is not None:
            _TABLES[_class_name(cls)] = cls._table
        elif _class_name(cls) not in _TABLES:
            _TABLES[_class_name(cls)] = _class_name(cls).lower() + "s"
        for name in cls._fields:
            field = cls._fields[name]
            if field.name is None:
                field.bind(cls, name)
        Model._registry[_class_name(cls)] = cls
        return cls

    @classmethod
    def bind(cls, database):
        _MODEL_DATABASES[_class_name(cls)] = database
        return cls

    @classmethod
    def table_name(cls):
        cls._ensure_bound()
        return _TABLES[_class_name(cls)]

    @classmethod
    def field_names(cls):
        names = []
        for name in cls._fields:
            names.append(name)
        return sorted(names, key=lambda name: cls._fields[name]._sequence)

    @classmethod
    def pk_name(cls):
        for name in cls.field_names():
            if cls._fields[name].primary_key:
                return name
        return "id"

    @classmethod
    def pk_field(cls):
        return cls._fields[cls.pk_name()]

    @classmethod
    def columns(cls):
        result = []
        for name in cls.field_names():
            result.append(cls._fields[name].column_name())
        return result

    @classmethod
    def _connection(cls):
        database = None
        if _class_name(cls) in _MODEL_DATABASES:
            database = _MODEL_DATABASES[_class_name(cls)]
        if database is None:
            database = _DATABASE
        if database is None:
            raise ORMError("no database connection; call orm.connect() or Model.bind()")
        return database

    @classmethod
    def create_table(cls):
        cls._ensure_bound()
        definitions = []
        for name in cls.field_names():
            definitions.append(cls._fields[name].sql_definition())
        sql = "CREATE TABLE IF NOT EXISTS " + _quote(cls.table_name()) + " (" + _join(definitions, ", ") + ")"
        cls._connection().execute_close(sql)
        return cls

    @classmethod
    def drop_table(cls):
        cls._ensure_bound()
        cls._connection().execute_close("DROP TABLE IF EXISTS " + _quote(cls.table_name()))
        return cls

    @classmethod
    def _from_row(cls, row):
        obj = cls()
        index = 0
        for name in cls.field_names():
            field = cls._fields[name]
            value = field.from_db(row[index])
            if isinstance(field, ForeignKey):
                setattr(obj, field.column_name(), value)
            else:
                setattr(obj, name, value)
            index = index + 1
        obj._persisted = True
        return obj

    def pk_value(self):
        return getattr(self, self.pk_name(), None)

    def save(self):
        cls = type(self)
        cls._ensure_bound()
        database = cls._connection()
        pk_name = cls.pk_name()
        pk_field = cls._fields[pk_name]
        columns = []
        values = []
        for name in cls.field_names():
            field = cls._fields[name]
            if isinstance(field, ForeignKey):
                column = field.column_name()
                value = getattr(self, column, None)
                if value is None:
                    related = getattr(self, name, None)
                    if related is not None:
                        value = related.pk_value()
                        setattr(self, column, value)
            else:
                column = name
                value = getattr(self, name, None)
            if field.primary_key and field.auto_increment and value is None and not self._persisted:
                continue
            columns.append(column)
            values.append(field.to_db(value))
        if self._persisted:
            assignments = []
            parameters = []
            pk_column = pk_field.column_name()
            for i in range(len(columns)):
                if columns[i] == pk_column:
                    continue
                assignments.append(_quote(columns[i]) + " = ?")
                parameters.append(values[i])
            parameters.append(pk_field.to_db(self.pk_value()))
            sql = "UPDATE " + _quote(cls.table_name()) + " SET " + _join(assignments, ", ") + " WHERE " + _quote(pk_column) + " = ?"
            database.run(sql, parameters)
        else:
            placeholders = []
            for _ in columns:
                placeholders.append("?")
            sql = "INSERT INTO " + _quote(cls.table_name()) + " (" + _join([_quote(c) for c in columns], ", ") + ") VALUES (" + _join(placeholders, ", ") + ")"
            _, lastrowid = database.run(sql, values)
            if pk_field.auto_increment and self.pk_value() is None:
                setattr(self, pk_name, lastrowid)
        self._persisted = True
        return self

    def delete(self):
        if not self._persisted:
            return 0
        cls = type(self)
        database = cls._connection()
        pk_field = cls.pk_field()
        rowcount, _ = database.run("DELETE FROM " + _quote(cls.table_name()) + " WHERE " + _quote(pk_field.column_name()) + " = ?", [pk_field.to_db(self.pk_value())])
        self._persisted = False
        return rowcount

    def refresh(self):
        cls = type(self)
        fresh = cls.get(**{cls.pk_name(): self.pk_value()})
        for name in cls.field_names():
            field = cls._fields[name]
            if isinstance(field, ForeignKey):
                setattr(self, field.column_name(), getattr(fresh, field.column_name(), None))
            else:
                setattr(self, name, getattr(fresh, name, None))
        self._persisted = True
        return self

    def __getattr__(self, name):
        cls = type(self)
        if name in cls._fields:
            field = cls._fields[name]
            if isinstance(field, ForeignKey):
                value = getattr(self, field.column_name(), None)
                if value is None:
                    return None
                related = field.related_model()
                if related is None:
                    return None
                return related.get(**{related.pk_name(): value})
            return None
        for class_name in Model._registry:
            other = Model._registry[class_name]
            other._ensure_bound()
            for field_name in other.field_names():
                field = other._fields[field_name]
                if isinstance(field, ForeignKey) and field.to == _class_name(cls) and field.related_name == name:
                    return other.query().filter(**{field.column_name(): self.pk_value()})
        raise AttributeError("'" + _class_name(cls) + "' object has no attribute '" + name + "'")

    def __str__(self):
        parts = []
        for name in self.field_names():
            parts.append(name + "=" + repr(getattr(self, name, None)))
        return _class_name(type(self)) + "(" + _join(parts, ", ") + ")"

    def __repr__(self):
        return self.__str__()

    def __eq__(self, other):
        if not isinstance(other, type(self)):
            return False
        if not self._persisted or not other._persisted:
            return False
        return self.pk_value() == other.pk_value()

    @classmethod
    def create(cls, **kwargs):
        return cls(**kwargs).save()

    @classmethod
    def query(cls):
        return QuerySet(cls)

    @classmethod
    def filter(cls, **kwargs):
        return cls.query().filter(**kwargs)

    @classmethod
    def all(cls):
        return cls.query().all()

    @classmethod
    def get(cls, **kwargs):
        results = cls.query().filter(**kwargs).limit(2).all()
        if len(results) == 0:
            raise DoesNotExist(_class_name(cls) + " matching query does not exist")
        if len(results) > 1:
            raise MultipleObjectsReturned("more than one " + _class_name(cls) + " matched the query")
        return results[0]

    @classmethod
    def count(cls):
        return cls.query().count()

    @classmethod
    def exists(cls):
        return cls.query().exists()


class QuerySet:
    """A lazy query builder for a model."""

    def __init__(self, model):
        self.model = model
        self._filters = []
        self._order = []
        self._limit = None
        self._offset = None

    def _clone(self):
        clone = QuerySet(self.model)
        clone._filters = list(self._filters)
        clone._order = list(self._order)
        clone._limit = self._limit
        clone._offset = self._offset
        return clone

    def _resolve_field(self, column):
        if column in self.model._fields:
            return self.model._fields[column]
        for name in self.model.field_names():
            field = self.model._fields[name]
            if field.column_name() == column:
                return field
        raise ORMError("unknown field '" + column + "' on " + _class_name(self.model))

    def filter(self, **kwargs):
        clone = self._clone()
        for key in kwargs:
            clone._filters.append((key, kwargs[key]))
        return clone

    def order_by(self, *fields):
        clone = self._clone()
        for field in fields:
            clone._order.append(field)
        return clone

    def limit(self, value):
        clone = self._clone()
        clone._limit = value
        return clone

    def offset(self, value):
        clone = self._clone()
        clone._offset = value
        return clone

    def _build_where(self):
        clauses = []
        parameters = []
        for pair in self._filters:
            key = pair[0]
            value = pair[1]
            parts = key.split("__")
            column = parts[0]
            operator = "eq"
            if len(parts) > 1:
                operator = parts[1]
            field = self._resolve_field(column)
            db_column = _quote(field.column_name())
            if operator == "eq":
                if value is None:
                    clauses.append(db_column + " IS NULL")
                else:
                    clauses.append(db_column + " = ?")
                    parameters.append(field.to_db(value))
            elif operator == "ne":
                if value is None:
                    clauses.append(db_column + " IS NOT NULL")
                else:
                    clauses.append(db_column + " != ?")
                    parameters.append(field.to_db(value))
            elif operator == "gt":
                clauses.append(db_column + " > ?")
                parameters.append(field.to_db(value))
            elif operator == "gte":
                clauses.append(db_column + " >= ?")
                parameters.append(field.to_db(value))
            elif operator == "lt":
                clauses.append(db_column + " < ?")
                parameters.append(field.to_db(value))
            elif operator == "lte":
                clauses.append(db_column + " <= ?")
                parameters.append(field.to_db(value))
            elif operator == "contains":
                clauses.append(db_column + " LIKE ?")
                parameters.append("%" + str(value) + "%")
            elif operator == "startswith":
                clauses.append(db_column + " LIKE ?")
                parameters.append(str(value) + "%")
            elif operator == "endswith":
                clauses.append(db_column + " LIKE ?")
                parameters.append("%" + str(value))
            elif operator == "in":
                values = list(value)
                if len(values) == 0:
                    clauses.append("1 = 0")
                else:
                    placeholders = []
                    for _ in values:
                        placeholders.append("?")
                        parameters.append(field.to_db(values[len(placeholders) - 1]))
                    clauses.append(db_column + " IN (" + _join(placeholders, ", ") + ")")
            elif operator == "isnull":
                if value:
                    clauses.append(db_column + " IS NULL")
                else:
                    clauses.append(db_column + " IS NOT NULL")
            else:
                raise ORMError("unsupported filter operator '" + operator + "'")
        return _join(clauses, " AND "), parameters

    def _build_order(self):
        clauses = []
        for item in self._order:
            descending = item.startswith("-")
            column = item[1:] if descending else item
            field = self._resolve_field(column)
            if descending:
                clauses.append(_quote(field.column_name()) + " DESC")
            else:
                clauses.append(_quote(field.column_name()) + " ASC")
        return _join(clauses, ", ")

    def all(self):
        self.model._ensure_bound()
        database = self.model._connection()
        selected = []
        for column in self.model.columns():
            selected.append(_quote(column))
        sql = "SELECT " + _join(selected, ", ") + " FROM " + _quote(self.model.table_name())
        where, parameters = self._build_where()
        if where != "":
            sql = sql + " WHERE " + where
        order = self._build_order()
        if order != "":
            sql = sql + " ORDER BY " + order
        if self._limit is not None:
            sql = sql + " LIMIT " + str(int(self._limit))
        elif self._offset is not None:
            sql = sql + " LIMIT -1"
        if self._offset is not None:
            sql = sql + " OFFSET " + str(int(self._offset))
        rows = database.fetchall(sql, parameters)
        result = []
        for row in rows:
            result.append(self.model._from_row(row))
        return result

    def first(self):
        rows = self.limit(1).all()
        if len(rows) == 0:
            return None
        return rows[0]

    def count(self):
        self.model._ensure_bound()
        database = self.model._connection()
        sql = "SELECT COUNT(*) FROM " + _quote(self.model.table_name())
        where, parameters = self._build_where()
        if where != "":
            sql = sql + " WHERE " + where
        row = database.fetchone(sql, parameters)
        return row[0]

    def exists(self):
        return self.count() > 0

    def delete(self):
        self.model._ensure_bound()
        database = self.model._connection()
        sql = "DELETE FROM " + _quote(self.model.table_name())
        where, parameters = self._build_where()
        if where != "":
            sql = sql + " WHERE " + where
        rowcount, _ = database.run(sql, parameters)
        return rowcount

    def update(self, **kwargs):
        self.model._ensure_bound()
        database = self.model._connection()
        assignments = []
        parameters = []
        for key in kwargs:
            field = self._resolve_field(key)
            assignments.append(_quote(field.column_name()) + " = ?")
            parameters.append(field.to_db(kwargs[key]))
        if len(assignments) == 0:
            return 0
        sql = "UPDATE " + _quote(self.model.table_name()) + " SET " + _join(assignments, ", ")
        where, where_parameters = self._build_where()
        if where != "":
            sql = sql + " WHERE " + where
            for value in where_parameters:
                parameters.append(value)
        rowcount, _ = database.run(sql, parameters)
        return rowcount

    def __len__(self):
        return self.count()

    def __getitem__(self, index):
        return self.all()[index]

    def __iter__(self):
        return iter(self.all())


def connect(path):
    global _DATABASE
    database = Database(path)
    _DATABASE = database
    return database


def register(model):
    model._ensure_bound()
    return model


def transaction():
    if _DATABASE is None:
        raise ORMError("no database connection; call orm.connect() first")
    return _DATABASE.transaction()
