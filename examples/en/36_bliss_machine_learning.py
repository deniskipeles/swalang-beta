import bliss

# The classic iris dataset is bundled with the module.
X, y, feature_names, target_names = bliss.load_iris()
print("iris:", X.shape, "features:", feature_names)
print("classes:", target_names)

X_train, X_test, y_train, y_test = bliss.train_test_split(
    X, y, test_size=0.25, random_state=7
)

pipeline = bliss.Pipeline([
    ("scale", bliss.StandardScaler()),
    ("model", bliss.KNeighborsClassifier(n_neighbors=3)),
])
pipeline.fit(X_train, y_train)
print("knn accuracy:", pipeline.score(X_test, y_test))

logistic = bliss.LogisticRegression(epochs=400)
logistic.fit(X_train, y_train)
print("logistic accuracy:", logistic.score(X_test, y_test))

X_clusters, _ = bliss.make_blobs(n_samples=60, n_features=2, centers=3, random_state=3)
kmeans = bliss.KMeans(n_clusters=3, random_state=3)
kmeans.fit(X_clusters)
print("kmeans centers:", kmeans.cluster_centers_)
print("kmeans inertia:", kmeans.inertia_)

print("confusion matrix:")
for row in bliss.confusion_matrix(y_test, pipeline.predict(X_test)):
    print(" ", row)

print("cross-validation:", bliss.cross_val_score(
    bliss.KNeighborsClassifier(n_neighbors=3), X, y, cv=3
))
