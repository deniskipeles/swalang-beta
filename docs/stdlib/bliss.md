# `bliss` Module Reference

`bliss` is a pure-Swalang machine-learning toolkit. It provides dense
matrices, preprocessing, metrics, classic classifiers and regressors,
clustering, synthetic datasets, and a small model-selection layer. It has no
native dependencies beyond the Swalang runtime.

```swalang
import bliss

X, y, feature_names, target_names = bliss.load_iris()
model = bliss.KNeighborsClassifier(n_neighbors=3)
model.fit(X, y)
print(model.score(X, y))
```

## Matrices

### `Matrix(data, rows=None, cols=None)`
A dense two-dimensional matrix. `data` is a list of rows, or a flat list when
`rows` and `cols` are given.

- `shape`: `(rows, cols)` tuple.
- `rows`, `cols`: dimensions.
- `T`: transpose.
- `tolist()`: list of rows.
- `copy()`: independent copy.
- `row(i)`, `col(j)`: row or column as a list.
- `get(i, j)`, `set(i, j, value)`: element access.
- `dot(other)`: matrix or vector product.
- `transpose()`, `map(fn)`, `sum()`, `mean()`.
- Operators: `+`, `-`, scalar `*` and `/`, element-wise matrix `*` and `/`.

Helpers: `matrix(values)`, `zeros(rows, cols)`, `ones(rows, cols)`,
`eye(size)`.

## Preprocessing

### `StandardScaler(with_mean=True, with_std=True)`
Removes the mean and scales each feature to unit variance.
`fit(X)`, `transform(X)`, `fit_transform(X)`, `inverse_transform(X)`.

### `MinMaxScaler(feature_range=(0.0, 1.0))`
Scales each feature into the requested range. Supports the same methods.

### `normalize(X, norm="l2")`
Normalizes each row with an `l1` or `l2` norm.

### `one_hot(labels, n_classes=None)`
Returns a `Matrix` of one-hot rows.

### `train_test_split(X, y, test_size=0.2, shuffle=True, random_state=None)`
Returns `(X_train, X_test, y_train, y_test)`.

## Metrics

- `accuracy_score(y_true, y_pred)`
- `mean_squared_error(y_true, y_pred)`
- `mean_absolute_error(y_true, y_pred)`
- `r2_score(y_true, y_pred)`
- `precision_score(y_true, y_pred, pos_label=1)`
- `recall_score(y_true, y_pred, pos_label=1)`
- `f1_score(y_true, y_pred, pos_label=1)`
- `confusion_matrix(y_true, y_pred, labels=None)`
- `log_loss(y_true, y_prob, eps=0.000000000000001)`

## Linear Models

### `LinearRegression(fit_intercept=True)`
Ordinary least squares. Attributes `coef_` and `intercept_`.
`fit(X, y)`, `predict(X)`, `score(X, y)`.

### `Ridge(alpha=1.0, fit_intercept=True)`
L2-regularized least squares.

### `LogisticRegression(learning_rate=0.1, epochs=800, tol=0.0000001, fit_intercept=True)`
Binary and one-vs-rest multiclass logistic regression. Attributes `classes_`,
`coef_`, `intercept_`.
`fit(X, y)`, `predict(X)`, `predict_proba(X)`, `decision_function(X)`,
`score(X, y)`.

## Neighbours and Clustering

### `KNeighborsClassifier(n_neighbors=5, weights="uniform")`
`weights` may be `"uniform"` or `"distance"`.
`fit`, `predict`, `predict_proba`, `score`.

### `KNeighborsRegressor(n_neighbors=5, weights="uniform")`
`fit`, `predict`, `score`.

### `KMeans(n_clusters=3, max_iter=100, random_state=None)`
Lloyd's algorithm. Attributes `cluster_centers_`, `labels_`, `inertia_`.
`fit(X)`, `predict(X)`, `fit_predict(X)`.

## Probabilistic and Neural Models

### `GaussianNB()`
Gaussian naive Bayes. `fit`, `predict`, `predict_proba`, `score`.

### `MLPClassifier(hidden_layer_sizes=(16,), activation="relu", learning_rate=0.05, epochs=500, random_state=None, tol=0.000001)`
One-hidden-layer perceptron trained with backpropagation. `activation` may be
`"relu"`, `"tanh"`, or `"sigmoid"`.
`fit`, `predict`, `predict_proba`, `score`.

### `MLPRegressor(hidden_layer_sizes=(16,), activation="relu", learning_rate=0.02, epochs=600, random_state=None, tol=0.0000001)`
Same architecture with a linear output. `fit`, `predict`, `score`.

## Datasets

- `load_iris(return_X_y=False)`: the 150-row Fisher iris dataset. Returns
  `(X, y, feature_names, target_names)`, or `(X, y)` when `return_X_y=True`.
- `make_regression(n_samples=100, n_features=1, noise=0.0, random_state=None)`
- `make_classification(n_samples=100, n_features=2, n_classes=2, random_state=None)`
- `make_blobs(n_samples=100, n_features=2, centers=3, cluster_std=1.0, random_state=None)`

Synthetic generators return `(Matrix, list)`.

## Model Selection

### `KFold(n_splits=5, shuffle=False, random_state=None)`
`split(X)` returns a list of `(train_indices, test_indices)` pairs.

### `cross_val_score(estimator, X, y, cv=5, scoring=None)`
Runs cross-validation. `scoring` may be `None`, `"accuracy"`, `"r2"`, or
`"mse"`. Integer `cv` values use shuffled folds for reproducible results.

### `Pipeline(steps)`
`steps` is a list of `(name, object)` pairs. All but the last object must
implement `fit_transform` and `transform`; the last must implement `fit` and
`predict`. Supports `fit`, `predict`, and `score`.

## Example

```swalang
import bliss

X, y = bliss.make_classification(n_samples=80, n_features=2, n_classes=2, random_state=7)
X_train, X_test, y_train, y_test = bliss.train_test_split(X, y, test_size=0.25, random_state=7)

pipeline = bliss.Pipeline([
    ("scale", bliss.StandardScaler()),
    ("model", bliss.KNeighborsClassifier(n_neighbors=3)),
])
pipeline.fit(X_train, y_train)
print("accuracy:", pipeline.score(X_test, y_test))
```
