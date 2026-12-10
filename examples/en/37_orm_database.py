import os
import orm

path = "orm_example.db"
if os.path.exists(path):
    os.remove(path)


class User(orm.Model):
    _table = "users"
    _fields = {
        "id": orm.AutoField(),
        "name": orm.TextField(nullable=False, unique=True),
        "age": orm.IntegerField(default=0),
        "active": orm.BooleanField(default=True),
        "profile": orm.JSONField(default_factory=dict),
    }


class Post(orm.Model):
    _table = "posts"
    _fields = {
        "id": orm.AutoField(),
        "title": orm.TextField(nullable=False),
        "body": orm.TextField(default=""),
        "author": orm.ForeignKey("User", related_name="posts"),
    }


orm.connect(path)
User.create_table()
Post.create_table()

alice = User.create(name="Alice", age=30, profile={"role": "admin"})
bob = User.create(name="Bob", age=25, active=False)

Post.create(title="Hello, Swalang", body="An ORM example.", author=alice)
Post.create(title="Second post", author=alice)

print("users:", User.count(), "posts:", Post.count())
print("alice:", alice)
print("bob active:", bob.active)

adults = User.filter(age__gte=30).order_by("-age")
print("adults:", [user.name for user in adults.all()])

print("alice posts:", alice.posts.count())
print("first post author:", Post.get(title="Hello, Swalang").author.name)

alice.age = 31
alice.save()
print("updated age:", User.get(id=alice.id).age)

Post.filter(author_id=alice.id).update(body="Edited by the ORM.")
print("edited body:", Post.get(title="Hello, Swalang").body)

tx = orm.transaction()
tx.begin()
User.create(name="Temporary")
print("inside transaction:", User.count())
tx.rollback()
print("after rollback:", User.count())

alice.delete()
print("posts after cascade:", Post.count())

orm.connect(path).close()
os.remove(path)
