//go:build en

package vm_test

import (
	"fmt"
	"path/filepath"
	"testing"
)

func useProjectModules(t *testing.T) {
	t.Helper()
	root, err := filepath.Abs("../..")
	if err != nil {
		t.Fatalf("resolve project root: %v", err)
	}
	t.Setenv("SWALANGPATH", filepath.Join(root, "modules"))
}

func TestVMBlissModule(t *testing.T) {
	useProjectModules(t)
	runVM(t, `
import bliss

X, y, feature_names, target_names = bliss.load_iris()
assert X.shape == (150, 4)
assert len(y) == 150

model = bliss.KNeighborsClassifier(n_neighbors=3)
model.fit(X, y)
assert model.score(X, y) > 0.9
assert bliss.cross_val_score(bliss.KNeighborsClassifier(n_neighbors=3), X, y, cv=3) == [0.96, 0.96, 0.96]

Xc, yc = bliss.make_classification(n_samples=60, n_features=2, n_classes=2, random_state=3)
classifier = bliss.LogisticRegression()
classifier.fit(Xc, yc)
assert classifier.score(Xc, yc) > 0.8

nb = bliss.GaussianNB()
nb.fit(Xc, yc)
assert nb.score(Xc, yc) > 0.8

mlp_classifier = bliss.MLPClassifier(epochs=100)
mlp_classifier.fit(Xc, yc)
assert mlp_classifier.score(Xc, yc) > 0.8

Xr, yr = bliss.make_regression(n_samples=40, n_features=2, noise=0.1, random_state=4)
regressor = bliss.LinearRegression()
regressor.fit(Xr, yr)
assert regressor.score(Xr, yr) > 0.9

mlp_regressor = bliss.MLPRegressor(hidden_layer_sizes=(8,), epochs=200, random_state=1)
mlp_regressor.fit(Xr, yr)
assert mlp_regressor.score(Xr, yr) > 0.5

Xb, yb = bliss.make_blobs(n_samples=45, n_features=2, centers=3, random_state=2)
kmeans = bliss.KMeans(n_clusters=3, random_state=2)
kmeans.fit(Xb)
assert len(kmeans.labels_) == 45

scaler = bliss.StandardScaler()
scaled = scaler.fit_transform(Xc)
assert abs(bliss._mean(scaled.col(0))) < 0.000001

assert bliss.Matrix([[1, 2], [3, 4]]).dot([[5, 6], [7, 8]]).tolist() == [[19.0, 22.0], [43.0, 50.0]]
`)
}

func TestVMORMModule(t *testing.T) {
	useProjectModules(t)
	database := filepath.Join(t.TempDir(), "vm_orm.db")
	runVM(t, fmt.Sprintf(`
import os
import orm

path = "%s"
if os.path.exists(path):
    os.remove(path)

class VmUser(orm.Model):
    _table = "vm_users"
    _fields = {
        "id": orm.AutoField(),
        "name": orm.TextField(nullable=False, unique=True),
        "age": orm.IntegerField(default=0),
        "active": orm.BooleanField(default=True),
        "profile": orm.JSONField(default_factory=dict),
    }

class VmPost(orm.Model):
    _table = "vm_posts"
    _fields = {
        "id": orm.AutoField(),
        "title": orm.TextField(nullable=False),
        "author": orm.ForeignKey("VmUser", related_name="posts"),
    }

orm.connect(path)
VmUser.create_table()
VmPost.create_table()

alice = VmUser.create(name="Alice", age=30, profile={"role": "admin"})
bob = VmUser.create(name="Bob", age=25, active=False)
assert alice.id == 1
assert bob.id == 2
assert alice.profile["role"] == "admin"
assert bob.active == False
VmPost.create(title="Hello", author=alice)
VmPost.create(title="Second", author=alice)
assert alice.posts.count() == 2
assert VmPost.get(title="Hello").author.name == "Alice"
assert VmUser.filter(age__gte=26).count() == 1
assert VmUser.query().order_by("-age").first().name == "Alice"

alice.age = 31
alice.save()
assert VmUser.get(id=alice.id).age == 31
alice.age = 99
alice.refresh()
assert alice.age == 31
assert VmUser.filter(name__startswith="Al").count() == 1

tx = orm.transaction()
tx.begin()
VmUser.create(name="Rollback")
assert VmUser.count() == 3
tx.rollback()
assert VmUser.count() == 2

try:
    VmUser.create(name="Alice")
    assert False
except orm.IntegrityError:
    pass

alice.delete()
assert VmPost.count() == 0
`, database))
}
