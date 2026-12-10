# `orm` Module Reference

`orm` is a small pure-Swalang object-relational mapper backed by the `sqlite`
module. Models are ordinary Swalang classes that inherit from `orm.Model`.
Field order is preserved deterministically, including in the VM.

```swalang
import orm

class User(orm.Model):
    _table = "users"
    _fields = {
        "id": orm.AutoField(),
        "name": orm.TextField(nullable=False, unique=True),
        "age": orm.IntegerField(default=0),
    }

orm.connect("app.db")
User.create_table()

user = User.create(name="Amani", age=30)
print(User.get(id=user.id).name)
```

## Connecting

- `orm.connect(path)`: opens the default database and returns a `Database`.
- `orm.Model.bind(database)`: binds one model to a specific database.
- `orm.transaction()`: returns a `Transaction`.
- `orm.register(model)`: registers a model explicitly.

### `Database`
- `execute(sql, parameters=None)`: executes SQL and returns a cursor.
- `query(sql, parameters=None)`: executes SQL and returns all rows.
- `transaction()`: returns a `Transaction`.
- `close()`: closes the connection.

### `Transaction`
`begin()`, `commit()`, and `rollback()` are explicit. The object also supports
`with`; the context manager commits when the block finishes normally.

```swalang
tx = orm.transaction()
tx.begin()
try:
    User.create(name="Rolled back")
    tx.rollback()
except Exception:
    tx.rollback()
```

Use explicit `begin()` / `commit()` / `rollback()` when the same code must run
on both the interpreter and the VM, because the VM's `with` implementation does
not forward exception information to `__exit__`.

## Fields

All fields accept `primary_key=False`, `nullable=True`, `default=None`,
`default_factory=None`, and `unique=False`.

- `AutoField()`: `INTEGER PRIMARY KEY AUTOINCREMENT`.
- `IntegerField()`: `INTEGER`.
- `FloatField()`: `REAL`.
- `TextField()`: `TEXT`.
- `BooleanField()`: stored as `INTEGER`, returned as `True`/`False`.
- `BlobField()`: `BLOB`.
- `JSONField()`: serialized with the `json` module.
- `DateTimeField()`: stored as ISO-8601 text.
- `ForeignKey(to, on_delete="CASCADE", related_name=None, **options)`:
  creates a `<name>_id` column and a SQLite foreign-key constraint when the
  target model is already registered.

Use `default_factory` for mutable defaults such as `dict` or `list`.

## Models

A model declares `_table` and `_fields`. If `_table` is omitted, the class name
is lowercased and pluralized with `s`.

Class methods:

- `create_table()`, `drop_table()`
- `create(**values)`
- `get(**filters)`: raises `DoesNotExist` or `MultipleObjectsReturned`.
- `filter(**filters)`: returns a `QuerySet`.
- `query()`: returns an empty `QuerySet`.
- `all()`, `count()`, `exists()`

Instance methods:

- `save()`: inserts or updates the row.
- `delete()`: deletes the row and returns the affected count.
- `refresh()`: reloads the row from the database.
- `pk_value()`: returns the primary-key value.

## QuerySet

- `filter(**filters)`: chainable.
- `order_by("name")`, `order_by("-age")`.
- `limit(n)`, `offset(n)`.
- `all()`, `first()`, `count()`, `exists()`.
- `update(**values)`, `delete()`.
- `len(queryset)` and indexing are supported.

Filter suffixes:

| Filter | Meaning |
| --- | --- |
| `name=value` or `name__eq=value` | equality |
| `name__ne=value` | inequality |
| `age__gt`, `__gte`, `__lt`, `__lte` | comparisons |
| `name__contains`, `__startswith`, `__endswith` | text matching |
| `age__in=[1, 2]` | membership |
| `name__isnull=True` | `IS NULL` / `IS NOT NULL` |

Filters may also use column names, for example `author_id=user.id`.

## Relationships

Forward access loads the related row:

```swalang
post = Post.get(title="Hello")
print(post.author.name)
```

Reverse access uses `related_name` and returns a `QuerySet`:

```swalang
class Post(orm.Model):
    _table = "posts"
    _fields = {
        "id": orm.AutoField(),
        "title": orm.TextField(nullable=False),
        "author": orm.ForeignKey("User", related_name="posts"),
    }

print(user.posts.count())
```

Deleting a parent cascades to child rows when SQLite foreign keys are enabled
(the default for connections created by `orm.connect`).

## Errors

- `ORMError`: base class.
- `DoesNotExist`: `get()` found no row.
- `MultipleObjectsReturned`: `get()` found more than one row.
- `IntegrityError`: unique, not-null, check, or foreign-key constraint failed.
