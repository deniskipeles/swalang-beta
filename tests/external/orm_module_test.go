//go:build en

package external_test

import (
	"fmt"
	"path/filepath"
	"testing"
)

func TestORMModule(t *testing.T) {
	database := filepath.Join(t.TempDir(), "orm_test.db")
	evalWrapper(t, fmt.Sprintf(`
import os
import orm

path = "%s"
if os.path.exists(path):
    os.remove(path)

class OrmUser(orm.Model):
    _table = "orm_users"
    _fields = {
        "id": orm.AutoField(),
        "name": orm.TextField(nullable=False, unique=True),
        "age": orm.IntegerField(default=0),
        "active": orm.BooleanField(default=True),
        "profile": orm.JSONField(default_factory=dict),
        "score": orm.FloatField(default=1.5),
        "created": orm.DateTimeField(default="2026-01-01"),
    }

class OrmPost(orm.Model):
    _table = "orm_posts"
    _fields = {
        "id": orm.AutoField(),
        "title": orm.TextField(nullable=False),
        "body": orm.TextField(default=""),
        "author": orm.ForeignKey("OrmUser", related_name="posts"),
    }

db = orm.connect(path)
OrmUser.create_table()
OrmPost.create_table()

alice = OrmUser.create(name="Alice", age=30, profile={"role": "admin"})
bob = OrmUser.create(name="Bob", age=25, active=False)
assert alice.id == 1
assert bob.id == 2
assert alice.active == True
assert alice.profile["role"] == "admin"
assert alice.score == 1.5
assert alice.created == "2026-01-01"
assert bob.active == False

first = OrmPost.create(title="Hello", body="first", author=alice)
second = OrmPost.create(title="Second", author=alice)
assert first.id == 1
assert first.author.name == "Alice"
assert alice.posts.count() == 2

assert OrmUser.get(id=alice.id).name == "Alice"
assert OrmUser.get(name="Bob").age == 25
assert OrmUser.filter(age__gte=26).count() == 1
assert OrmUser.filter(name__contains="li").first().name == "Alice"
assert OrmUser.filter(active=True).count() == 1
assert OrmUser.filter(age__in=[25, 30]).count() == 2
assert OrmUser.query().order_by("-age").first().name == "Alice"
assert OrmUser.query().order_by("id")[0].name == "Alice"
assert len(OrmUser.query()) == 2
assert OrmUser.filter(age__ne=30).count() == 1
assert OrmUser.filter(name__startswith="Al").count() == 1
assert OrmUser.filter(name__endswith="ob").count() == 1
assert OrmUser.filter(score__isnull=False).count() == 2
assert OrmUser.query().order_by("id").offset(1).first().name == "Bob"
assert OrmPost.filter(author_id=alice.id).count() == 2
assert OrmPost.get(title="Hello").author.name == "Alice"

assert OrmUser.get(id=alice.id) == alice
alice.age = 31
alice.save()
assert OrmUser.get(id=alice.id).age == 31
alice.age = 99
alice.refresh()
assert alice.age == 31

OrmPost.filter(author_id=alice.id).update(body="edited")
assert OrmPost.get(title="Hello").body == "edited"
assert OrmUser.count() == 2
assert OrmPost.count() == 2
assert OrmUser.exists()
assert len(OrmUser.all()) == 2
assert OrmUser.filter(name="Nobody").first() == None
assert db.query("SELECT COUNT(*) FROM orm_users")[0][0] == 2
assert orm.register(OrmUser) is OrmUser

try:
    OrmUser.get(name="Nobody")
    assert False
except orm.DoesNotExist:
    pass

tx = orm.transaction()
tx.begin()
OrmUser.create(name="Rollback")
assert OrmUser.count() == 3
tx.rollback()
assert OrmUser.count() == 2

tx = orm.transaction()
tx.begin()
OrmUser.create(name="Committed")
tx.commit()
assert OrmUser.filter(name="Committed").count() == 1

try:
    OrmUser.create(name="Committed")
    assert False
except orm.IntegrityError:
    pass

alice.delete()
assert OrmPost.count() == 0
bob.delete()
assert OrmUser.count() == 1
OrmPost.drop_table()
OrmUser.drop_table()
assert db.query("SELECT COUNT(*) FROM sqlite_master WHERE name = 'orm_users'")[0][0] == 0

db.close()
`, database))
}
