//go:build en

package external_test

import "testing"

func TestBlissModule(t *testing.T) {
	evalWrapper(t, `
import bliss

X, y, feature_names, target_names = bliss.load_iris()
assert X.shape == (150, 4)
assert len(y) == 150
assert target_names[0] == "setosa"

model = bliss.KNeighborsClassifier(n_neighbors=3)
model.fit(X, y)
assert model.score(X, y) > 0.9
assert len(bliss.cross_val_score(bliss.KNeighborsClassifier(n_neighbors=3), X, y, cv=3)) == 3

Xc, yc = bliss.make_classification(n_samples=60, n_features=2, n_classes=2, random_state=3)
for name in ["LogisticRegression", "GaussianNB"]:
    classifier = getattr(bliss, name)()
    classifier.fit(Xc, yc)
    assert classifier.score(Xc, yc) > 0.8

mlp_classifier = bliss.MLPClassifier(epochs=200)
mlp_classifier.fit(Xc, yc)
assert mlp_classifier.score(Xc, yc) > 0.8

Xr, yr = bliss.make_regression(n_samples=40, n_features=2, noise=0.1, random_state=4)
regressor = bliss.LinearRegression()
regressor.fit(Xr, yr)
assert regressor.score(Xr, yr) > 0.9

ridge = bliss.Ridge(alpha=0.1)
ridge.fit(Xr, yr)
assert ridge.score(Xr, yr) > 0.9

mlp = bliss.MLPRegressor(hidden_layer_sizes=(8,), epochs=200, random_state=1)
mlp.fit(Xr, yr)
assert mlp.score(Xr, yr) > 0.5

Xb, yb = bliss.make_blobs(n_samples=45, n_features=2, centers=3, random_state=2)
kmeans = bliss.KMeans(n_clusters=3, random_state=2)
kmeans.fit(Xb)
assert len(kmeans.cluster_centers_) == 3
assert len(kmeans.labels_) == 45

scaler = bliss.StandardScaler()
scaled = scaler.fit_transform(Xc)
assert scaled.shape == Xc.shape
assert abs(bliss._mean(scaled.col(0))) < 0.000001
restored = scaler.inverse_transform(scaled)
assert abs(restored.get(0, 0) - Xc.get(0, 0)) < 0.000001

assert bliss.accuracy_score([1, 0, 1], [1, 1, 1]) == 2.0 / 3.0
assert bliss.mean_squared_error([1.0, 2.0], [1.0, 4.0]) == 2.0
assert bliss.precision_score([1, 1, 0], [1, 0, 1]) == 0.5
assert bliss.recall_score([1, 1, 0], [1, 0, 1]) == 0.5
assert bliss.confusion_matrix([0, 1, 1], [0, 1, 0]) == [[1, 0], [1, 1]]

pipeline = bliss.Pipeline([("scale", bliss.StandardScaler()), ("model", bliss.KNeighborsClassifier(n_neighbors=3))])
pipeline.fit(Xc, yc)
assert pipeline.score(Xc, yc) > 0.8

assert bliss.Matrix([[1, 2], [3, 4]]).dot([[5, 6], [7, 8]]).tolist() == [[19.0, 22.0], [43.0, 50.0]]
assert bliss.Matrix([[2.0, 4.0]]) / bliss.Matrix([[2.0, 2.0]]) == bliss.Matrix([[1.0, 2.0]])
assert bliss.Matrix([[1, 2], [3, 4]]).T.tolist() == [[1, 3], [2, 4]]
assert bliss.eye(2).tolist() == [[1.0, 0.0], [0.0, 1.0]]
assert bliss.zeros(2, 2).tolist() == [[0.0, 0.0], [0.0, 0.0]]
assert bliss.ones(1, 3).tolist() == [[1.0, 1.0, 1.0]]
assert bliss.normalize([[3.0, 4.0]]).tolist() == [[0.6, 0.8]]
assert bliss.normalize([[3.0, 4.0]], "l1").tolist() == [[3.0 / 7.0, 4.0 / 7.0]]
assert bliss.one_hot([0, 2]).tolist() == [[1.0, 0.0], [0.0, 1.0]]
assert bliss.MinMaxScaler().fit_transform([[0, 10], [10, 20]]).tolist() == [[0.0, 0.0], [1.0, 1.0]]
assert bliss.mean_absolute_error([1.0, 2.0], [1.0, 4.0]) == 1.0
assert bliss.r2_score([1.0, 2.0, 3.0], [1.0, 2.0, 3.0]) == 1.0
assert bliss.f1_score([1, 1, 0], [1, 0, 1]) == 0.5
assert bliss.log_loss([1.0, 0.0], [0.9, 0.1]) < 0.11
assert len(bliss.KFold(3, shuffle=True, random_state=0).split(Xc)) == 3

neighbor_regressor = bliss.KNeighborsRegressor(n_neighbors=2)
neighbor_regressor.fit(Xr, yr)
assert neighbor_regressor.score(Xr, yr) > 0.8

assert len(kmeans.fit_predict(Xb)) == 45
assert bliss.Matrix([[1, 2], [3, 4]]).sum() == 10.0
assert abs(bliss._pow(2.0, 3.0) - 8.0) < 0.000001
assert bliss._floor(-1.5) == -2
bliss.set_seed(11)
first_random = bliss.random()
bliss.set_seed(11)
assert bliss.random() == first_random
`)
}
