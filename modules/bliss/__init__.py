"""
bliss - a pure-Swalang machine-learning toolkit.

The package depends only on the Swalang standard library. It provides dense
matrices, numerical helpers, preprocessing, metrics, classic models, and small
synthetic datasets.
"""

__version__ = "1.0.0"

LN2 = 0.6931471805599453
EPSILON = 0.000000000001


def _is_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def _abs(value):
    return value if value >= 0 else -value


def _sqrt(value):
    if value < 0:
        raise ValueError("math domain error: sqrt of a negative value")
    if value == 0:
        return 0.0
    guess = float(value) if value >= 1 else 1.0
    for _ in range(60):
        nxt = 0.5 * (guess + float(value) / guess)
        if _abs(nxt - guess) < 0.000000000000001:
            return nxt
        guess = nxt
    return guess


def _exp(value):
    x = float(value)
    if x > 709.0:
        return float("inf")
    if x < -745.0:
        return 0.0
    if x >= 0:
        k = int(x / LN2 + 0.5)
    else:
        k = -int(-x / LN2 + 0.5)
    r = x - k * LN2
    term = 1.0
    total = 1.0
    for n in range(1, 26):
        term = term * r / n
        total = total + term
    scale = 1.0
    if k > 0:
        for _ in range(k):
            scale = scale * 2.0
    else:
        for _ in range(-k):
            scale = scale * 0.5
    return total * scale


def _log(value):
    x = float(value)
    if x <= 0:
        raise ValueError("math domain error: log of a non-positive value")
    k = 0
    while x > 2.0:
        x = x * 0.5
        k = k + 1
    while x < 0.5:
        x = x * 2.0
        k = k - 1
    z = (x - 1.0) / (x + 1.0)
    z2 = z * z
    term = z
    total = 0.0
    for n in range(40):
        total = total + term / (2 * n + 1)
        term = term * z2
    return 2.0 * total + k * LN2


def _pow(base, exponent):
    b = float(base)
    e = float(exponent)
    if e == 0.0:
        return 1.0
    if b == 0.0:
        if e < 0:
            raise ZeroDivisionError("0.0 cannot be raised to a negative power")
        return 0.0
    if b > 0:
        return _exp(e * _log(b))
    whole = int(e)
    if whole == e:
        result = 1.0
        count = whole if whole >= 0 else -whole
        for _ in range(count):
            result = result * b
        return result if whole >= 0 else 1.0 / result
    raise ValueError("math domain error: fractional power of a negative value")


def _floor(value):
    whole = int(value)
    if value < 0 and whole != value:
        return whole - 1
    return whole


def _mean(values):
    if len(values) == 0:
        return 0.0
    total = 0.0
    for value in values:
        total = total + value
    return total / len(values)


def _variance(values, ddof=0):
    n = len(values)
    if n - ddof <= 0:
        return 0.0
    mu = _mean(values)
    total = 0.0
    for value in values:
        diff = value - mu
        total = total + diff * diff
    return total / (n - ddof)


def _std(values, ddof=0):
    return _sqrt(_variance(values, ddof))


def _dot(a, b):
    total = 0.0
    for i in range(len(a)):
        total = total + a[i] * b[i]
    return total


def _argmax(values):
    best = 0
    for i in range(1, len(values)):
        if values[i] > values[best]:
            best = i
    return best


def _argmin(values):
    best = 0
    for i in range(1, len(values)):
        if values[i] < values[best]:
            best = i
    return best


def _sigmoid(value):
    z = float(value)
    if z >= 0:
        return 1.0 / (1.0 + _exp(-z))
    e = _exp(z)
    return e / (1.0 + e)


def _tanh(value):
    e = _exp(2.0 * value)
    return (e - 1.0) / (e + 1.0)


def _softmax(values):
    if len(values) == 0:
        return []
    largest = values[0]
    for value in values:
        if value > largest:
            largest = value
    exps = []
    total = 0.0
    for value in values:
        e = _exp(value - largest)
        exps.append(e)
        total = total + e
    if total == 0.0:
        return [1.0 / len(values) for _ in values]
    return [e / total for e in exps]


def _unique(values):
    result = []
    for value in values:
        if value not in result:
            result.append(value)
    result = sorted(result)
    return result


def _as_matrix(values):
    if isinstance(values, Matrix):
        return values
    if len(values) == 0:
        return Matrix([])
    first = values[0]
    if isinstance(first, (list, tuple)):
        return Matrix(values)
    return Matrix([[value] for value in values])


def _as_vector(values):
    if isinstance(values, Matrix):
        if values.cols == 1:
            return [values.get(i, 0) for i in range(values.rows)]
        if values.rows == 1:
            return values.row(0)
    result = []
    for value in values:
        result.append(float(value))
    return result


def _length(values):
    if isinstance(values, Matrix):
        return values.rows
    return len(values)


def _row(values, index):
    if isinstance(values, Matrix):
        return values.row(index)
    return values[index]


def _take_rows(values, indices):
    if isinstance(values, Matrix):
        return Matrix([values.row(index) for index in indices])
    return [values[index] for index in indices]


def _make_rng(random_state):
    if isinstance(random_state, Random):
        return random_state
    if random_state is None:
        return Random()
    return Random(random_state)


class Random:
    """Small deterministic linear-congruential random generator."""

    def __init__(self, seed=None):
        if seed is None:
            seed = 5489
        self._state = (int(seed) * 6364136223846793005 + 1442695040888963407) & 0xFFFFFFFFFFFFFFFF

    def random(self):
        self._state = (self._state * 6364136223846793005 + 1442695040888963407) & 0xFFFFFFFFFFFFFFFF
        return ((self._state >> 11) & 0x1FFFFFFFFFFFFF) / 9007199254740992.0

    def uniform(self, low=0.0, high=1.0):
        return low + (high - low) * self.random()

    def randint(self, low, high):
        if high < low:
            raise ValueError("high must be greater than or equal to low")
        return low + int(self.random() * (high - low + 1))

    def normal(self, mean=0.0, std=1.0):
        total = 0.0
        for _ in range(12):
            total = total + self.random()
        return mean + (total - 6.0) * std

    def choice(self, values):
        if len(values) == 0:
            raise IndexError("cannot choose from an empty sequence")
        return values[int(self.random() * len(values))]

    def shuffle(self, values):
        for i in range(len(values) - 1, 0, -1):
            j = int(self.random() * (i + 1))
            temporary = values[i]
            values[i] = values[j]
            values[j] = temporary
        return values


_GLOBAL_RANDOM = Random(5489)


def set_seed(seed):
    global _GLOBAL_RANDOM
    _GLOBAL_RANDOM = Random(seed)


def random():
    return _GLOBAL_RANDOM.random()


def randint(low, high):
    return _GLOBAL_RANDOM.randint(low, high)


def uniform(low=0.0, high=1.0):
    return _GLOBAL_RANDOM.uniform(low, high)


def normal(mean=0.0, std=1.0):
    return _GLOBAL_RANDOM.normal(mean, std)


def shuffle(values):
    return _GLOBAL_RANDOM.shuffle(values)


class Matrix:
    """A small dense matrix stored as a list of rows."""

    def __init__(self, data, rows=None, cols=None):
        self._data = []
        if rows is None:
            if len(data) == 0:
                self._rows = 0
                self._cols = 0
                return
            self._rows = len(data)
            self._cols = len(data[0])
            for row in data:
                if len(row) != self._cols:
                    raise ValueError("all matrix rows must have the same length")
                self._data.append(list(row))
        else:
            self._rows = int(rows)
            self._cols = int(cols)
            if len(data) != self._rows * self._cols:
                raise ValueError("flat data length does not match the matrix shape")
            for i in range(self._rows):
                self._data.append(list(data[i * self._cols:(i + 1) * self._cols]))

    @property
    def rows(self):
        return self._rows

    @property
    def cols(self):
        return self._cols

    @property
    def shape(self):
        return (self._rows, self._cols)

    @property
    def T(self):
        return self.transpose()

    def tolist(self):
        result = []
        for row in self._data:
            result.append(list(row))
        return result

    def copy(self):
        return Matrix(self.tolist())

    def row(self, index):
        return list(self._data[index])

    def col(self, index):
        return [self._data[i][index] for i in range(self._rows)]

    def get(self, i, j):
        return self._data[i][j]

    def set(self, i, j, value):
        self._data[i][j] = value

    def __len__(self):
        return self._rows

    def __getitem__(self, index):
        return self._data[index]

    def __setitem__(self, index, value):
        self._data[index] = list(value)

    def __str__(self):
        return "Matrix(" + str(self.tolist()) + ")"

    def __repr__(self):
        return self.__str__()

    def __eq__(self, other):
        if not isinstance(other, Matrix):
            return False
        if self._rows != other.rows or self._cols != other.cols:
            return False
        for i in range(self._rows):
            for j in range(self._cols):
                if _abs(self._data[i][j] - other.get(i, j)) > 0.000000001:
                    return False
        return True

    def __add__(self, other):
        if isinstance(other, Matrix):
            if self._rows != other.rows or self._cols != other.cols:
                raise ValueError("matrix shapes do not match for addition")
            return Matrix([[self._data[i][j] + other.get(i, j) for j in range(self._cols)] for i in range(self._rows)])
        return Matrix([[value + other for value in row] for row in self._data])

    def __radd__(self, other):
        return self.__add__(other)

    def __sub__(self, other):
        if isinstance(other, Matrix):
            if self._rows != other.rows or self._cols != other.cols:
                raise ValueError("matrix shapes do not match for subtraction")
            return Matrix([[self._data[i][j] - other.get(i, j) for j in range(self._cols)] for i in range(self._rows)])
        return Matrix([[value - other for value in row] for row in self._data])

    def __rsub__(self, other):
        return Matrix([[other - value for value in row] for row in self._data])

    def __mul__(self, other):
        if isinstance(other, Matrix):
            return self.hadamard(other)
        return Matrix([[value * other for value in row] for row in self._data])

    def __rmul__(self, other):
        return self.__mul__(other)

    def __truediv__(self, other):
        if isinstance(other, Matrix):
            if self._rows != other.rows or self._cols != other.cols:
                raise ValueError("matrix shapes do not match for element-wise division")
            return Matrix([[self._data[i][j] / other.get(i, j) for j in range(self._cols)] for i in range(self._rows)])
        return Matrix([[value / other for value in row] for row in self._data])

    def hadamard(self, other):
        if self._rows != other.rows or self._cols != other.cols:
            raise ValueError("matrix shapes do not match for element-wise multiplication")
        return Matrix([[self._data[i][j] * other.get(i, j) for j in range(self._cols)] for i in range(self._rows)])

    def dot(self, other):
        if isinstance(other, Matrix):
            if self._cols != other.rows:
                raise ValueError("matrix dimensions do not match for multiplication")
            result = []
            for i in range(self._rows):
                row = []
                for j in range(other.cols):
                    total = 0.0
                    for k in range(self._cols):
                        total = total + self._data[i][k] * other.get(k, j)
                    row.append(total)
                result.append(row)
            return Matrix(result)
        if isinstance(other, (list, tuple)) and len(other) > 0 and isinstance(other[0], (list, tuple)):
            return self.dot(Matrix(other))
        vector = _as_vector(other)
        if self._cols != len(vector):
            raise ValueError("matrix and vector dimensions do not match")
        result = []
        for i in range(self._rows):
            result.append(_dot(self._data[i], vector))
        return result

    def transpose(self):
        return Matrix([[self._data[i][j] for i in range(self._rows)] for j in range(self._cols)])

    def map(self, function):
        return Matrix([[function(value) for value in row] for row in self._data])

    def sum(self):
        total = 0.0
        for row in self._data:
            for value in row:
                total = total + value
        return total

    def mean(self):
        if self._rows == 0 or self._cols == 0:
            return 0.0
        return self.sum() / (self._rows * self._cols)


def zeros(rows, cols):
    return Matrix([[0.0 for _ in range(cols)] for _ in range(rows)])


def ones(rows, cols):
    return Matrix([[1.0 for _ in range(cols)] for _ in range(rows)])


def eye(size):
    result = zeros(size, size)
    for i in range(size):
        result.set(i, i, 1.0)
    return result


def matrix(values):
    return _as_matrix(values)


class StandardScaler:
    """Standardize features by removing the mean and scaling to unit variance."""

    def __init__(self, with_mean=True, with_std=True):
        self.with_mean = with_mean
        self.with_std = with_std
        self.mean_ = []
        self.scale_ = []
        self.n_features_ = 0

    def fit(self, X):
        data = _as_matrix(X)
        self.n_features_ = data.cols
        self.mean_ = []
        self.scale_ = []
        for j in range(data.cols):
            column = data.col(j)
            mu = _mean(column) if self.with_mean else 0.0
            sd = _std(column) if self.with_std else 1.0
            if sd <= EPSILON:
                sd = 1.0
            self.mean_.append(mu)
            self.scale_.append(sd)
        return self

    def transform(self, X):
        data = _as_matrix(X)
        if data.cols != self.n_features_:
            raise ValueError("X has a different number of features than the fitted data")
        result = []
        for i in range(data.rows):
            row = []
            for j in range(data.cols):
                row.append((data.get(i, j) - self.mean_[j]) / self.scale_[j])
            result.append(row)
        return Matrix(result)

    def fit_transform(self, X):
        self.fit(X)
        return self.transform(X)

    def inverse_transform(self, X):
        data = _as_matrix(X)
        result = []
        for i in range(data.rows):
            row = []
            for j in range(data.cols):
                row.append(data.get(i, j) * self.scale_[j] + self.mean_[j])
            result.append(row)
        return Matrix(result)


class MinMaxScaler:
    """Scale each feature to a given range, usually [0, 1]."""

    def __init__(self, feature_range=(0.0, 1.0)):
        self.feature_range = feature_range
        self.data_min_ = []
        self.data_max_ = []
        self.scale_ = []
        self.min_ = []
        self.n_features_ = 0

    def fit(self, X):
        data = _as_matrix(X)
        self.n_features_ = data.cols
        self.data_min_ = []
        self.data_max_ = []
        self.scale_ = []
        self.min_ = []
        low = self.feature_range[0]
        high = self.feature_range[1]
        for j in range(data.cols):
            column = data.col(j)
            smallest = min(column)
            largest = max(column)
            span = largest - smallest
            if span <= EPSILON:
                span = 1.0
            self.data_min_.append(smallest)
            self.data_max_.append(largest)
            self.scale_.append((high - low) / span)
            self.min_.append(low)
        return self

    def transform(self, X):
        data = _as_matrix(X)
        if data.cols != self.n_features_:
            raise ValueError("X has a different number of features than the fitted data")
        result = []
        for i in range(data.rows):
            row = []
            for j in range(data.cols):
                row.append((data.get(i, j) - self.data_min_[j]) * self.scale_[j] + self.min_[j])
            result.append(row)
        return Matrix(result)

    def fit_transform(self, X):
        self.fit(X)
        return self.transform(X)

    def inverse_transform(self, X):
        data = _as_matrix(X)
        result = []
        for i in range(data.rows):
            row = []
            for j in range(data.cols):
                row.append((data.get(i, j) - self.min_[j]) / self.scale_[j] + self.data_min_[j])
            result.append(row)
        return Matrix(result)


def normalize(X, norm="l2"):
    data = _as_matrix(X)
    result = []
    for i in range(data.rows):
        row = data.row(i)
        if norm == "l2":
            length = _sqrt(_dot(row, row))
        elif norm == "l1":
            length = 0.0
            for value in row:
                length = length + _abs(value)
        else:
            raise ValueError("norm must be 'l1' or 'l2'")
        if length <= EPSILON:
            length = 1.0
        result.append([value / length for value in row])
    return Matrix(result)


def one_hot(labels, n_classes=None):
    values = list(labels)
    classes = _unique(values)
    if n_classes is None:
        n_classes = len(classes)
    result = []
    for value in values:
        row = [0.0] * n_classes
        for i in range(len(classes)):
            if classes[i] == value:
                row[i] = 1.0
                break
        result.append(row)
    return Matrix(result)


def train_test_split(X, y, test_size=0.2, shuffle=True, random_state=None):
    n = _length(X)
    if n != _length(y):
        raise ValueError("X and y must contain the same number of samples")
    indices = list(range(n))
    if shuffle:
        _make_rng(random_state).shuffle(indices)
    n_test = int(n * test_size)
    if n_test < 1 and n > 1:
        n_test = 1
    if n_test >= n:
        n_test = n - 1
    test_indices = indices[:n_test]
    train_indices = indices[n_test:]
    return (
        _take_rows(X, train_indices),
        _take_rows(X, test_indices),
        _take_rows(y, train_indices),
        _take_rows(y, test_indices),
    )


def accuracy_score(y_true, y_pred):
    actual = list(y_true)
    predicted = list(y_pred)
    if len(actual) != len(predicted):
        raise ValueError("y_true and y_pred must have the same length")
    if len(actual) == 0:
        return 0.0
    correct = 0
    for i in range(len(actual)):
        if actual[i] == predicted[i]:
            correct = correct + 1
    return correct / len(actual)


def mean_squared_error(y_true, y_pred):
    actual = _as_vector(y_true)
    predicted = _as_vector(y_pred)
    if len(actual) != len(predicted):
        raise ValueError("y_true and y_pred must have the same length")
    if len(actual) == 0:
        return 0.0
    total = 0.0
    for i in range(len(actual)):
        diff = actual[i] - predicted[i]
        total = total + diff * diff
    return total / len(actual)


def mean_absolute_error(y_true, y_pred):
    actual = _as_vector(y_true)
    predicted = _as_vector(y_pred)
    if len(actual) != len(predicted):
        raise ValueError("y_true and y_pred must have the same length")
    if len(actual) == 0:
        return 0.0
    total = 0.0
    for i in range(len(actual)):
        total = total + _abs(actual[i] - predicted[i])
    return total / len(actual)


def r2_score(y_true, y_pred):
    actual = _as_vector(y_true)
    predicted = _as_vector(y_pred)
    if len(actual) != len(predicted):
        raise ValueError("y_true and y_pred must have the same length")
    if len(actual) == 0:
        return 0.0
    mu = _mean(actual)
    ss_res = 0.0
    ss_tot = 0.0
    for i in range(len(actual)):
        residual = actual[i] - predicted[i]
        deviation = actual[i] - mu
        ss_res = ss_res + residual * residual
        ss_tot = ss_tot + deviation * deviation
    if ss_tot <= EPSILON:
        return 1.0 if ss_res <= EPSILON else 0.0
    return 1.0 - ss_res / ss_tot


def precision_score(y_true, y_pred, pos_label=1):
    actual = list(y_true)
    predicted = list(y_pred)
    true_positive = 0
    false_positive = 0
    for i in range(len(actual)):
        if predicted[i] == pos_label:
            if actual[i] == pos_label:
                true_positive = true_positive + 1
            else:
                false_positive = false_positive + 1
    denominator = true_positive + false_positive
    return 0.0 if denominator == 0 else true_positive / denominator


def recall_score(y_true, y_pred, pos_label=1):
    actual = list(y_true)
    predicted = list(y_pred)
    true_positive = 0
    false_negative = 0
    for i in range(len(actual)):
        if actual[i] == pos_label:
            if predicted[i] == pos_label:
                true_positive = true_positive + 1
            else:
                false_negative = false_negative + 1
    denominator = true_positive + false_negative
    return 0.0 if denominator == 0 else true_positive / denominator


def f1_score(y_true, y_pred, pos_label=1):
    precision = precision_score(y_true, y_pred, pos_label)
    recall = recall_score(y_true, y_pred, pos_label)
    if precision + recall <= EPSILON:
        return 0.0
    return 2.0 * precision * recall / (precision + recall)


def confusion_matrix(y_true, y_pred, labels=None):
    actual = list(y_true)
    predicted = list(y_pred)
    if len(actual) != len(predicted):
        raise ValueError("y_true and y_pred must have the same length")
    if labels is None:
        labels = _unique(actual + predicted)
    result = []
    for _ in labels:
        result.append([0 for _ in labels])
    for i in range(len(actual)):
        row_index = labels.index(actual[i])
        col_index = labels.index(predicted[i])
        result[row_index][col_index] = result[row_index][col_index] + 1
    return result


def log_loss(y_true, y_prob, eps=0.000000000000001):
    actual = _as_vector(y_true)
    probabilities = _as_vector(y_prob)
    if len(actual) != len(probabilities):
        raise ValueError("y_true and y_prob must have the same length")
    if len(actual) == 0:
        return 0.0
    total = 0.0
    for i in range(len(actual)):
        p = probabilities[i]
        if p < eps:
            p = eps
        if p > 1.0 - eps:
            p = 1.0 - eps
        total = total - actual[i] * _log(p) - (1.0 - actual[i]) * _log(1.0 - p)
    return total / len(actual)


def _solve_linear_system(A, b):
    n = len(b)
    matrix_rows = []
    for i in range(n):
        matrix_rows.append(list(A[i]) + [b[i]])
    for col in range(n):
        pivot = col
        for r in range(col + 1, n):
            if _abs(matrix_rows[r][col]) > _abs(matrix_rows[pivot][col]):
                pivot = r
        if _abs(matrix_rows[pivot][col]) < EPSILON:
            return None
        if pivot != col:
            temporary = matrix_rows[col]
            matrix_rows[col] = matrix_rows[pivot]
            matrix_rows[pivot] = temporary
        divisor = matrix_rows[col][col]
        for j in range(col, n + 1):
            matrix_rows[col][j] = matrix_rows[col][j] / divisor
        for r in range(n):
            if r == col:
                continue
            factor = matrix_rows[r][col]
            if _abs(factor) <= EPSILON:
                continue
            for j in range(col, n + 1):
                matrix_rows[r][j] = matrix_rows[r][j] - factor * matrix_rows[col][j]
    return [matrix_rows[i][n] for i in range(n)]


class LinearRegression:
    """Ordinary least-squares linear regression."""

    def __init__(self, fit_intercept=True):
        self.fit_intercept = fit_intercept
        self.coef_ = []
        self.intercept_ = 0.0
        self.n_features_in_ = 0

    def _design(self, X):
        if self.fit_intercept:
            return Matrix([[1.0] + X.row(i) for i in range(X.rows)])
        return X

    def fit(self, X, y):
        data = _as_matrix(X)
        target = _as_vector(y)
        if data.rows != len(target):
            raise ValueError("X and y must contain the same number of samples")
        self.n_features_in_ = data.cols
        design = self._design(data)
        gram = design.T.dot(design).tolist()
        moment = design.T.dot(Matrix([[value] for value in target])).tolist()
        rhs = [row[0] for row in moment]
        coefficients = _solve_linear_system(gram, rhs)
        if coefficients is None:
            coefficients = _fit_linear_gradient(design, target, 0.01, 2000)
        if self.fit_intercept:
            self.intercept_ = coefficients[0]
            self.coef_ = coefficients[1:]
        else:
            self.intercept_ = 0.0
            self.coef_ = coefficients
        return self

    def predict(self, X):
        data = _as_matrix(X)
        if data.cols != self.n_features_in_:
            raise ValueError("X has a different number of features than the fitted data")
        result = []
        for i in range(data.rows):
            value = self.intercept_
            for j in range(data.cols):
                value = value + data.get(i, j) * self.coef_[j]
            result.append(value)
        return result

    def score(self, X, y):
        return r2_score(y, self.predict(X))


class Ridge(LinearRegression):
    """L2-regularized linear regression."""

    def __init__(self, alpha=1.0, fit_intercept=True):
        super().__init__(fit_intercept)
        self.alpha = alpha

    def fit(self, X, y):
        data = _as_matrix(X)
        target = _as_vector(y)
        if data.rows != len(target):
            raise ValueError("X and y must contain the same number of samples")
        self.n_features_in_ = data.cols
        design = self._design(data)
        gram = design.T.dot(design)
        for j in range(gram.rows):
            if self.fit_intercept and j == 0:
                continue
            gram.set(j, j, gram.get(j, j) + self.alpha)
        moment = design.T.dot(Matrix([[value] for value in target])).tolist()
        rhs = [row[0] for row in moment]
        coefficients = _solve_linear_system(gram.tolist(), rhs)
        if coefficients is None:
            coefficients = _fit_linear_gradient(design, target, 0.01, 2000)
        if self.fit_intercept:
            self.intercept_ = coefficients[0]
            self.coef_ = coefficients[1:]
        else:
            self.intercept_ = 0.0
            self.coef_ = coefficients
        return self


def _fit_linear_gradient(X, y, learning_rate, epochs):
    rows = X.rows
    cols = X.cols
    weights = [0.0] * cols
    for _ in range(epochs):
        gradients = [0.0] * cols
        for i in range(rows):
            prediction = 0.0
            for j in range(cols):
                prediction = prediction + weights[j] * X.get(i, j)
            error = prediction - y[i]
            for j in range(cols):
                gradients[j] = gradients[j] + error * X.get(i, j)
        scale = learning_rate / rows
        for j in range(cols):
            weights[j] = weights[j] - scale * gradients[j]
    return weights


def _fit_logistic_binary(X, labels, learning_rate, epochs, tol):
    rows = X.rows
    cols = X.cols
    weights = [0.0] * cols
    bias = 0.0
    for _ in range(epochs):
        gradients = [0.0] * cols
        gradient_bias = 0.0
        for i in range(rows):
            score = bias
            for j in range(cols):
                score = score + weights[j] * X.get(i, j)
            probability = _sigmoid(score)
            error = probability - labels[i]
            for j in range(cols):
                gradients[j] = gradients[j] + error * X.get(i, j)
            gradient_bias = gradient_bias + error
        scale = learning_rate / rows
        largest_change = 0.0
        for j in range(cols):
            change = scale * gradients[j]
            weights[j] = weights[j] - change
            if _abs(change) > largest_change:
                largest_change = _abs(change)
        bias = bias - scale * gradient_bias
        if largest_change < tol:
            break
    return weights, bias


class LogisticRegression:
    """Binary and one-vs-rest logistic regression."""

    def __init__(self, learning_rate=0.1, epochs=800, tol=0.0000001, fit_intercept=True):
        self.learning_rate = learning_rate
        self.epochs = epochs
        self.tol = tol
        self.fit_intercept = fit_intercept
        self.coef_ = []
        self.intercept_ = []
        self.classes_ = []
        self.n_features_in_ = 0

    def fit(self, X, y):
        data = _as_matrix(X)
        target = _as_vector(y)
        if data.rows != len(target):
            raise ValueError("X and y must contain the same number of samples")
        self.n_features_in_ = data.cols
        self.classes_ = _unique(target)
        if len(self.classes_) < 2:
            raise ValueError("logistic regression needs at least two classes")
        design = data
        if self.fit_intercept:
            design = Matrix([[1.0] + data.row(i) for i in range(data.rows)])
        self.coef_ = []
        self.intercept_ = []
        if len(self.classes_) == 2:
            labels = []
            for value in target:
                labels.append(1.0 if value == self.classes_[1] else 0.0)
            weights, bias = _fit_logistic_binary(design, labels, self.learning_rate, self.epochs, self.tol)
            self.intercept_.append(0.0)
            self.coef_.append([0.0] * data.cols)
            if self.fit_intercept:
                self.intercept_.append(weights[0])
                self.coef_.append(weights[1:])
            else:
                self.intercept_.append(0.0)
                self.coef_.append(weights)
        else:
            for class_value in self.classes_:
                labels = []
                for value in target:
                    labels.append(1.0 if value == class_value else 0.0)
                weights, bias = _fit_logistic_binary(design, labels, self.learning_rate, self.epochs, self.tol)
                if self.fit_intercept:
                    self.intercept_.append(weights[0])
                    self.coef_.append(weights[1:])
                else:
                    self.intercept_.append(0.0)
                    self.coef_.append(weights)
        return self

    def decision_function(self, X):
        data = _as_matrix(X)
        result = []
        for i in range(data.rows):
            row = []
            for c in range(len(self.classes_)):
                score = self.intercept_[c]
                for j in range(data.cols):
                    score = score + data.get(i, j) * self.coef_[c][j]
                row.append(score)
            result.append(row)
        return result

    def predict_proba(self, X):
        data = _as_matrix(X)
        scores = self.decision_function(data)
        result = []
        if len(self.classes_) == 2:
            for row in scores:
                probability = _sigmoid(row[1])
                result.append([1.0 - probability, probability])
        else:
            for row in scores:
                result.append(_softmax(row))
        return result

    def predict(self, X):
        probabilities = self.predict_proba(X)
        result = []
        for row in probabilities:
            result.append(self.classes_[_argmax(row)])
        return result

    def score(self, X, y):
        return accuracy_score(y, self.predict(X))


class KNeighborsClassifier:
    """K-nearest-neighbour classifier."""

    def __init__(self, n_neighbors=5, weights="uniform"):
        self.n_neighbors = n_neighbors
        self.weights = weights
        self._X = None
        self._y = []
        self.classes_ = []

    def fit(self, X, y):
        self._X = _as_matrix(X)
        self._y = list(y)
        if self._X.rows != len(self._y):
            raise ValueError("X and y must contain the same number of samples")
        self.classes_ = _unique(self._y)
        return self

    def _neighbor_indices(self, row):
        distances = []
        for i in range(self._X.rows):
            diff = []
            for j in range(self._X.cols):
                diff.append(self._X.get(i, j) - row[j])
            distances.append(_dot(diff, diff))
        order = sorted(range(len(distances)), key=lambda i: distances[i])
        return order[:self.n_neighbors], distances

    def predict_proba(self, X):
        data = _as_matrix(X)
        result = []
        for i in range(data.rows):
            row = data.row(i)
            neighbors, distances = self._neighbor_indices(row)
            votes = {}
            total = 0.0
            for index in neighbors:
                weight = 1.0
                if self.weights == "distance":
                    weight = 1.0 / (_sqrt(distances[index]) + 0.000000001)
                label = self._y[index]
                if label in votes:
                    votes[label] = votes[label] + weight
                else:
                    votes[label] = weight
                total = total + weight
            probabilities = []
            for label in self.classes_:
                if label in votes:
                    probabilities.append(votes[label] / total)
                else:
                    probabilities.append(0.0)
            result.append(probabilities)
        return result

    def predict(self, X):
        probabilities = self.predict_proba(X)
        result = []
        for row in probabilities:
            result.append(self.classes_[_argmax(row)])
        return result

    def score(self, X, y):
        return accuracy_score(y, self.predict(X))


class KNeighborsRegressor:
    """K-nearest-neighbour regressor."""

    def __init__(self, n_neighbors=5, weights="uniform"):
        self.n_neighbors = n_neighbors
        self.weights = weights
        self._X = None
        self._y = []

    def fit(self, X, y):
        self._X = _as_matrix(X)
        self._y = _as_vector(y)
        if self._X.rows != len(self._y):
            raise ValueError("X and y must contain the same number of samples")
        return self

    def predict(self, X):
        data = _as_matrix(X)
        result = []
        for i in range(data.rows):
            row = data.row(i)
            distances = []
            for k in range(self._X.rows):
                diff = []
                for j in range(self._X.cols):
                    diff.append(self._X.get(k, j) - row[j])
                distances.append(_dot(diff, diff))
            order = sorted(range(len(distances)), key=lambda k: distances[k])
            neighbors = order[:self.n_neighbors]
            total = 0.0
            weight_total = 0.0
            for index in neighbors:
                weight = 1.0
                if self.weights == "distance":
                    weight = 1.0 / (_sqrt(distances[index]) + 0.000000001)
                total = total + weight * self._y[index]
                weight_total = weight_total + weight
            result.append(total / weight_total)
        return result

    def score(self, X, y):
        return r2_score(y, self.predict(X))


class KMeans:
    """Lloyd's k-means clustering algorithm."""

    def __init__(self, n_clusters=3, max_iter=100, random_state=None):
        self.n_clusters = n_clusters
        self.max_iter = max_iter
        self.random_state = random_state
        self.cluster_centers_ = None
        self.labels_ = []
        self.inertia_ = 0.0

    def _assign(self, data, centers):
        labels = []
        inertia = 0.0
        for i in range(data.rows):
            row = data.row(i)
            best = 0
            best_distance = None
            for c in range(len(centers)):
                diff = []
                for j in range(data.cols):
                    diff.append(row[j] - centers[c][j])
                distance = _dot(diff, diff)
                if best_distance is None or distance < best_distance:
                    best_distance = distance
                    best = c
            labels.append(best)
            inertia = inertia + best_distance
        return labels, inertia

    def fit(self, X):
        data = _as_matrix(X)
        if data.rows < self.n_clusters:
            raise ValueError("n_clusters cannot exceed the number of samples")
        rng = _make_rng(self.random_state)
        centers = []
        used = []
        while len(centers) < self.n_clusters:
            index = rng.randint(0, data.rows - 1)
            if index not in used:
                used.append(index)
                centers.append(data.row(index))
        labels = []
        inertia = 0.0
        for _ in range(self.max_iter):
            new_labels, inertia = self._assign(data, centers)
            if new_labels == labels:
                labels = new_labels
                break
            labels = new_labels
            sums = []
            counts = []
            for c in range(self.n_clusters):
                sums.append([0.0] * data.cols)
                counts.append(0)
            for i in range(data.rows):
                cluster = labels[i]
                counts[cluster] = counts[cluster] + 1
                for j in range(data.cols):
                    sums[cluster][j] = sums[cluster][j] + data.get(i, j)
            for c in range(self.n_clusters):
                if counts[c] == 0:
                    centers[c] = data.row(rng.randint(0, data.rows - 1))
                else:
                    centers[c] = [value / counts[c] for value in sums[c]]
        self.cluster_centers_ = Matrix(centers)
        self.labels_ = labels
        self.inertia_ = inertia
        return self

    def predict(self, X):
        data = _as_matrix(X)
        labels, _ = self._assign(data, self.cluster_centers_.tolist())
        return labels

    def fit_predict(self, X):
        self.fit(X)
        return self.labels_


class GaussianNB:
    """Gaussian naive Bayes classifier."""

    def __init__(self):
        self.classes_ = []
        self.means_ = []
        self.vars_ = []
        self.priors_ = []
        self.n_features_ = 0

    def fit(self, X, y):
        data = _as_matrix(X)
        target = _as_vector(y)
        if data.rows != len(target):
            raise ValueError("X and y must contain the same number of samples")
        self.n_features_ = data.cols
        self.classes_ = _unique(target)
        self.means_ = []
        self.vars_ = []
        self.priors_ = []
        for class_value in self.classes_:
            rows = []
            for i in range(data.rows):
                if target[i] == class_value:
                    rows.append(data.row(i))
            self.priors_.append(len(rows) / data.rows)
            class_means = []
            class_vars = []
            for j in range(data.cols):
                column = [row[j] for row in rows]
                mu = _mean(column)
                variance = _variance(column)
                if variance <= EPSILON:
                    variance = 0.000000001
                class_means.append(mu)
                class_vars.append(variance)
            self.means_.append(class_means)
            self.vars_.append(class_vars)
        return self

    def _log_likelihood(self, row, class_index):
        total = _log(self.priors_[class_index])
        for j in range(self.n_features_):
            variance = self.vars_[class_index][j]
            difference = row[j] - self.means_[class_index][j]
            total = total - 0.5 * _log(2.0 * 3.141592653589793 * variance) - difference * difference / (2.0 * variance)
        return total

    def predict_proba(self, X):
        data = _as_matrix(X)
        result = []
        for i in range(data.rows):
            row = data.row(i)
            scores = []
            for c in range(len(self.classes_)):
                scores.append(self._log_likelihood(row, c))
            result.append(_softmax(scores))
        return result

    def predict(self, X):
        probabilities = self.predict_proba(X)
        result = []
        for row in probabilities:
            result.append(self.classes_[_argmax(row)])
        return result

    def score(self, X, y):
        return accuracy_score(y, self.predict(X))


def _activate(name, value):
    if name == "relu":
        return value if value > 0 else 0.0
    if name == "tanh":
        return _tanh(value)
    if name == "sigmoid":
        return _sigmoid(value)
    raise ValueError("activation must be 'relu', 'tanh', or 'sigmoid'")


def _activate_derivative(name, raw, activated):
    if name == "relu":
        return 1.0 if raw > 0 else 0.0
    if name == "tanh":
        return 1.0 - activated * activated
    if name == "sigmoid":
        return activated * (1.0 - activated)
    raise ValueError("activation must be 'relu', 'tanh', or 'sigmoid'")


class MLPClassifier:
    """A one-hidden-layer multilayer perceptron classifier."""

    def __init__(self, hidden_layer_sizes=(16,), activation="relu", learning_rate=0.05, epochs=500, random_state=None, tol=0.000001):
        self.hidden_layer_sizes = hidden_layer_sizes
        self.activation = activation
        self.learning_rate = learning_rate
        self.epochs = epochs
        self.random_state = random_state
        self.tol = tol
        self.classes_ = []
        self.n_features_in_ = 0
        self._W1 = []
        self._b1 = []
        self._W2 = []
        self._b2 = []

    def _hidden_size(self):
        if isinstance(self.hidden_layer_sizes, (list, tuple)):
            return int(self.hidden_layer_sizes[0])
        return int(self.hidden_layer_sizes)

    def _forward(self, row):
        hidden_raw = []
        hidden = []
        for a in range(len(self._b1)):
            value = self._b1[a] + _dot(self._W1[a], row)
            hidden_raw.append(value)
            hidden.append(_activate(self.activation, value))
        output_raw = []
        for o in range(len(self._b2)):
            output_raw.append(self._b2[o] + _dot(self._W2[o], hidden))
        if len(self._b2) == 1:
            probability = _sigmoid(output_raw[0])
            probabilities = [1.0 - probability, probability]
        else:
            probabilities = _softmax(output_raw)
        return hidden_raw, hidden, output_raw, probabilities

    def fit(self, X, y):
        data = _as_matrix(X)
        target = _as_vector(y)
        if data.rows != len(target):
            raise ValueError("X and y must contain the same number of samples")
        self.n_features_in_ = data.cols
        self.classes_ = _unique(target)
        if len(self.classes_) < 2:
            raise ValueError("MLPClassifier needs at least two classes")
        outputs = 1 if len(self.classes_) == 2 else len(self.classes_)
        hidden_size = self._hidden_size()
        rng = _make_rng(self.random_state)
        scale_hidden = _sqrt(2.0 / data.cols)
        scale_output = _sqrt(2.0 / hidden_size)
        self._W1 = []
        self._b1 = [0.0] * hidden_size
        for a in range(hidden_size):
            self._W1.append([rng.normal(0.0, scale_hidden) for _ in range(data.cols)])
        self._W2 = []
        self._b2 = [0.0] * outputs
        for o in range(outputs):
            self._W2.append([rng.normal(0.0, scale_output) for _ in range(hidden_size)])
        for _ in range(self.epochs):
            gW1 = [[0.0] * data.cols for _ in range(hidden_size)]
            gb1 = [0.0] * hidden_size
            gW2 = [[0.0] * hidden_size for _ in range(outputs)]
            gb2 = [0.0] * outputs
            for i in range(data.rows):
                row = data.row(i)
                hidden_raw, hidden, output_raw, probabilities = self._forward(row)
                delta_output = []
                if outputs == 1:
                    expected = 1.0 if target[i] == self.classes_[1] else 0.0
                    delta_output.append(probabilities[1] - expected)
                else:
                    for o in range(outputs):
                        expected = 1.0 if target[i] == self.classes_[o] else 0.0
                        delta_output.append(probabilities[o] - expected)
                for o in range(outputs):
                    gb2[o] = gb2[o] + delta_output[o]
                    for a in range(hidden_size):
                        gW2[o][a] = gW2[o][a] + delta_output[o] * hidden[a]
                delta_hidden = []
                for a in range(hidden_size):
                    total = 0.0
                    for o in range(outputs):
                        total = total + self._W2[o][a] * delta_output[o]
                    delta_hidden.append(total * _activate_derivative(self.activation, hidden_raw[a], hidden[a]))
                for a in range(hidden_size):
                    gb1[a] = gb1[a] + delta_hidden[a]
                    for j in range(data.cols):
                        gW1[a][j] = gW1[a][j] + delta_hidden[a] * row[j]
            scale = self.learning_rate / data.rows
            largest_change = 0.0
            for a in range(hidden_size):
                change = scale * gb1[a]
                self._b1[a] = self._b1[a] - change
                if _abs(change) > largest_change:
                    largest_change = _abs(change)
                for j in range(data.cols):
                    change = scale * gW1[a][j]
                    self._W1[a][j] = self._W1[a][j] - change
                    if _abs(change) > largest_change:
                        largest_change = _abs(change)
            for o in range(outputs):
                change = scale * gb2[o]
                self._b2[o] = self._b2[o] - change
                if _abs(change) > largest_change:
                    largest_change = _abs(change)
                for a in range(hidden_size):
                    change = scale * gW2[o][a]
                    self._W2[o][a] = self._W2[o][a] - change
                    if _abs(change) > largest_change:
                        largest_change = _abs(change)
            if largest_change < self.tol:
                break
        return self

    def predict_proba(self, X):
        data = _as_matrix(X)
        result = []
        for i in range(data.rows):
            _, _, _, probabilities = self._forward(data.row(i))
            result.append(probabilities)
        return result

    def predict(self, X):
        probabilities = self.predict_proba(X)
        result = []
        for row in probabilities:
            result.append(self.classes_[_argmax(row)])
        return result

    def score(self, X, y):
        return accuracy_score(y, self.predict(X))


class MLPRegressor:
    """A one-hidden-layer multilayer perceptron regressor."""

    def __init__(self, hidden_layer_sizes=(16,), activation="relu", learning_rate=0.02, epochs=600, random_state=None, tol=0.0000001):
        self.hidden_layer_sizes = hidden_layer_sizes
        self.activation = activation
        self.learning_rate = learning_rate
        self.epochs = epochs
        self.random_state = random_state
        self.tol = tol
        self.n_features_in_ = 0
        self._W1 = []
        self._b1 = []
        self._W2 = []
        self._b2 = []

    def _hidden_size(self):
        if isinstance(self.hidden_layer_sizes, (list, tuple)):
            return int(self.hidden_layer_sizes[0])
        return int(self.hidden_layer_sizes)

    def _forward(self, row):
        hidden_raw = []
        hidden = []
        for a in range(len(self._b1)):
            value = self._b1[a] + _dot(self._W1[a], row)
            hidden_raw.append(value)
            hidden.append(_activate(self.activation, value))
        prediction = self._b2[0] + _dot(self._W2[0], hidden)
        return hidden_raw, hidden, prediction

    def fit(self, X, y):
        data = _as_matrix(X)
        target = _as_vector(y)
        if data.rows != len(target):
            raise ValueError("X and y must contain the same number of samples")
        self.n_features_in_ = data.cols
        hidden_size = self._hidden_size()
        rng = _make_rng(self.random_state)
        scale_hidden = _sqrt(2.0 / data.cols)
        self._W1 = []
        self._b1 = [0.0] * hidden_size
        for a in range(hidden_size):
            self._W1.append([rng.normal(0.0, scale_hidden) for _ in range(data.cols)])
        self._W2 = [[rng.normal(0.0, 0.1) for _ in range(hidden_size)]]
        self._b2 = [0.0]
        for _ in range(self.epochs):
            gW1 = [[0.0] * data.cols for _ in range(hidden_size)]
            gb1 = [0.0] * hidden_size
            gW2 = [0.0] * hidden_size
            gb2 = 0.0
            for i in range(data.rows):
                row = data.row(i)
                hidden_raw, hidden, prediction = self._forward(row)
                error = prediction - target[i]
                gb2 = gb2 + error
                for a in range(hidden_size):
                    gW2[a] = gW2[a] + error * hidden[a]
                for a in range(hidden_size):
                    delta = error * self._W2[0][a] * _activate_derivative(self.activation, hidden_raw[a], hidden[a])
                    gb1[a] = gb1[a] + delta
                    for j in range(data.cols):
                        gW1[a][j] = gW1[a][j] + delta * row[j]
            scale = self.learning_rate / data.rows
            largest_change = 0.0
            for a in range(hidden_size):
                change = scale * gb1[a]
                self._b1[a] = self._b1[a] - change
                if _abs(change) > largest_change:
                    largest_change = _abs(change)
                for j in range(data.cols):
                    change = scale * gW1[a][j]
                    self._W1[a][j] = self._W1[a][j] - change
                    if _abs(change) > largest_change:
                        largest_change = _abs(change)
            change = scale * gb2
            self._b2[0] = self._b2[0] - change
            if _abs(change) > largest_change:
                largest_change = _abs(change)
            for a in range(hidden_size):
                change = scale * gW2[a]
                self._W2[0][a] = self._W2[0][a] - change
                if _abs(change) > largest_change:
                    largest_change = _abs(change)
            if largest_change < self.tol:
                break
        return self

    def predict(self, X):
        data = _as_matrix(X)
        result = []
        for i in range(data.rows):
            _, _, prediction = self._forward(data.row(i))
            result.append(prediction)
        return result

    def score(self, X, y):
        return r2_score(y, self.predict(X))


def make_regression(n_samples=100, n_features=1, noise=0.0, random_state=None):
    rng = _make_rng(random_state)
    coefficients = [rng.normal(0.0, 1.0) for _ in range(n_features)]
    bias = rng.normal(0.0, 1.0)
    X = []
    y = []
    for _ in range(n_samples):
        row = [rng.normal(0.0, 1.0) for _ in range(n_features)]
        target = bias + _dot(row, coefficients) + rng.normal(0.0, noise)
        X.append(row)
        y.append(target)
    return Matrix(X), y


def make_blobs(n_samples=100, n_features=2, centers=3, cluster_std=1.0, random_state=None):
    rng = _make_rng(random_state)
    center_points = []
    for _ in range(centers):
        center_points.append([rng.normal(0.0, 3.0) for _ in range(n_features)])
    X = []
    y = []
    for i in range(n_samples):
        label = i % centers
        row = []
        for j in range(n_features):
            row.append(center_points[label][j] + rng.normal(0.0, cluster_std))
        X.append(row)
        y.append(label)
    return Matrix(X), y


def make_classification(n_samples=100, n_features=2, n_classes=2, random_state=None):
    rng = _make_rng(random_state)
    center_points = []
    for _ in range(n_classes):
        center_points.append([rng.normal(0.0, 3.0) for _ in range(n_features)])
    X = []
    y = []
    for i in range(n_samples):
        label = i % n_classes
        row = []
        for j in range(n_features):
            row.append(center_points[label][j] + rng.normal(0.0, 0.8))
        X.append(row)
        y.append(label)
    return Matrix(X), y


class KFold:
    """K-fold cross-validation splitter."""

    def __init__(self, n_splits=5, shuffle=False, random_state=None):
        self.n_splits = n_splits
        self.shuffle = shuffle
        self.random_state = random_state

    def split(self, X):
        n = _length(X)
        if self.n_splits < 2:
            raise ValueError("n_splits must be at least 2")
        if n < self.n_splits:
            raise ValueError("n_splits cannot exceed the number of samples")
        indices = list(range(n))
        if self.shuffle:
            _make_rng(self.random_state).shuffle(indices)
        fold_size = n // self.n_splits
        splits = []
        for fold in range(self.n_splits):
            start = fold * fold_size
            if fold == self.n_splits - 1:
                end = n
            else:
                end = start + fold_size
            test_indices = indices[start:end]
            train_indices = indices[:start] + indices[end:]
            splits.append((train_indices, test_indices))
        return splits


def cross_val_score(estimator, X, y, cv=5, scoring=None):
    if isinstance(cv, KFold):
        splits = cv.split(X)
    else:
        splits = KFold(cv, shuffle=True, random_state=0).split(X)
    scores = []
    for train_indices, test_indices in splits:
        X_train = _take_rows(X, train_indices)
        X_test = _take_rows(X, test_indices)
        y_train = _take_rows(y, train_indices)
        y_test = _take_rows(y, test_indices)
        estimator.fit(X_train, y_train)
        predictions = estimator.predict(X_test)
        if scoring is None:
            if hasattr(estimator, "score"):
                scores.append(estimator.score(X_test, y_test))
            else:
                scores.append(accuracy_score(y_test, predictions))
        elif scoring == "accuracy":
            scores.append(accuracy_score(y_test, predictions))
        elif scoring == "r2":
            scores.append(r2_score(y_test, predictions))
        elif scoring == "mse":
            scores.append(mean_squared_error(y_test, predictions))
        else:
            raise ValueError("scoring must be 'accuracy', 'r2', 'mse', or None")
    return scores


class Pipeline:
    """Chain transformers and a final estimator."""

    def __init__(self, steps):
        self.steps = steps

    def fit(self, X, y):
        data = X
        for i in range(len(self.steps) - 1):
            transformer = self.steps[i][1]
            data = transformer.fit_transform(data)
        self.steps[len(self.steps) - 1][1].fit(data, y)
        return self

    def predict(self, X):
        data = X
        for i in range(len(self.steps) - 1):
            data = self.steps[i][1].transform(data)
        return self.steps[len(self.steps) - 1][1].predict(data)

    def score(self, X, y):
        data = X
        for i in range(len(self.steps) - 1):
            data = self.steps[i][1].transform(data)
        return self.steps[len(self.steps) - 1][1].score(data, y)


def load_iris(return_X_y=False):
    """Return the classic Fisher iris dataset."""
    data = [
        [5.1, 3.5, 1.4, 0.2],
        [4.9, 3.0, 1.4, 0.2],
        [4.7, 3.2, 1.3, 0.2],
        [4.6, 3.1, 1.5, 0.2],
        [5.0, 3.6, 1.4, 0.2],
        [5.4, 3.9, 1.7, 0.4],
        [4.6, 3.4, 1.4, 0.3],
        [5.0, 3.4, 1.5, 0.2],
        [4.4, 2.9, 1.4, 0.2],
        [4.9, 3.1, 1.5, 0.1],
        [5.4, 3.7, 1.5, 0.2],
        [4.8, 3.4, 1.6, 0.2],
        [4.8, 3.0, 1.4, 0.1],
        [4.3, 3.0, 1.1, 0.1],
        [5.8, 4.0, 1.2, 0.2],
        [5.7, 4.4, 1.5, 0.4],
        [5.4, 3.9, 1.3, 0.4],
        [5.1, 3.5, 1.4, 0.3],
        [5.7, 3.8, 1.7, 0.3],
        [5.1, 3.8, 1.5, 0.3],
        [5.4, 3.4, 1.7, 0.2],
        [5.1, 3.7, 1.5, 0.4],
        [4.6, 3.6, 1.0, 0.2],
        [5.1, 3.3, 1.7, 0.5],
        [4.8, 3.4, 1.9, 0.2],
        [5.0, 3.0, 1.6, 0.2],
        [5.0, 3.4, 1.6, 0.4],
        [5.2, 3.5, 1.5, 0.2],
        [5.2, 3.4, 1.4, 0.2],
        [4.7, 3.2, 1.6, 0.2],
        [4.8, 3.1, 1.6, 0.2],
        [5.4, 3.4, 1.5, 0.4],
        [5.2, 4.1, 1.5, 0.1],
        [5.5, 4.2, 1.4, 0.2],
        [4.9, 3.1, 1.5, 0.2],
        [5.0, 3.2, 1.2, 0.2],
        [5.5, 3.5, 1.3, 0.2],
        [4.9, 3.6, 1.4, 0.1],
        [4.4, 3.0, 1.3, 0.2],
        [5.1, 3.4, 1.5, 0.2],
        [5.0, 3.5, 1.3, 0.3],
        [4.5, 2.3, 1.3, 0.3],
        [4.4, 3.2, 1.3, 0.2],
        [5.0, 3.5, 1.6, 0.6],
        [5.1, 3.8, 1.9, 0.4],
        [4.8, 3.0, 1.4, 0.3],
        [5.1, 3.8, 1.6, 0.2],
        [4.6, 3.2, 1.4, 0.2],
        [5.3, 3.7, 1.5, 0.2],
        [5.0, 3.3, 1.4, 0.2],
        [7.0, 3.2, 4.7, 1.4],
        [6.4, 3.2, 4.5, 1.5],
        [6.9, 3.1, 4.9, 1.5],
        [5.5, 2.3, 4.0, 1.3],
        [6.5, 2.8, 4.6, 1.5],
        [5.7, 2.8, 4.5, 1.3],
        [6.3, 3.3, 4.7, 1.6],
        [4.9, 2.4, 3.3, 1.0],
        [6.6, 2.9, 4.6, 1.3],
        [5.2, 2.7, 3.9, 1.4],
        [5.0, 2.0, 3.5, 1.0],
        [5.9, 3.0, 4.2, 1.5],
        [6.0, 2.2, 4.0, 1.0],
        [6.1, 2.9, 4.7, 1.4],
        [5.6, 2.9, 3.6, 1.3],
        [6.7, 3.1, 4.4, 1.4],
        [5.6, 3.0, 4.5, 1.5],
        [5.8, 2.7, 4.1, 1.0],
        [6.2, 2.2, 4.5, 1.5],
        [5.6, 2.5, 3.9, 1.1],
        [5.9, 3.2, 4.8, 1.8],
        [6.1, 2.8, 4.0, 1.3],
        [6.3, 2.5, 4.9, 1.5],
        [6.1, 2.8, 4.7, 1.2],
        [6.4, 2.9, 4.3, 1.3],
        [6.6, 3.0, 4.4, 1.4],
        [6.8, 2.8, 4.8, 1.4],
        [6.7, 3.0, 5.0, 1.7],
        [6.0, 2.9, 4.5, 1.5],
        [5.7, 2.6, 3.5, 1.0],
        [5.5, 2.4, 3.8, 1.1],
        [5.5, 2.4, 3.7, 1.0],
        [5.8, 2.7, 3.9, 1.2],
        [6.0, 2.7, 5.1, 1.6],
        [5.4, 3.0, 4.5, 1.5],
        [6.0, 3.4, 4.5, 1.6],
        [6.7, 3.1, 4.7, 1.5],
        [6.3, 2.3, 4.4, 1.3],
        [5.6, 3.0, 4.1, 1.3],
        [5.5, 2.5, 4.0, 1.3],
        [5.5, 2.6, 4.4, 1.2],
        [6.1, 3.0, 4.6, 1.4],
        [5.8, 2.6, 4.0, 1.2],
        [5.0, 2.3, 3.3, 1.0],
        [5.6, 2.7, 4.2, 1.3],
        [5.7, 3.0, 4.2, 1.2],
        [5.7, 2.9, 4.2, 1.3],
        [6.2, 2.9, 4.3, 1.3],
        [5.1, 2.5, 3.0, 1.1],
        [5.7, 2.8, 4.1, 1.3],
        [6.3, 3.3, 6.0, 2.5],
        [5.8, 2.7, 5.1, 1.9],
        [7.1, 3.0, 5.9, 2.1],
        [6.3, 2.9, 5.6, 1.8],
        [6.5, 3.0, 5.8, 2.2],
        [7.6, 3.0, 6.6, 2.1],
        [4.9, 2.5, 4.5, 1.7],
        [7.3, 2.9, 6.3, 1.8],
        [6.7, 2.5, 5.8, 1.8],
        [7.2, 3.6, 6.1, 2.5],
        [6.5, 3.2, 5.1, 2.0],
        [6.4, 2.7, 5.3, 1.9],
        [6.8, 3.0, 5.5, 2.1],
        [5.7, 2.5, 5.0, 2.0],
        [5.8, 2.8, 5.1, 2.4],
        [6.4, 3.2, 5.3, 2.3],
        [6.5, 3.0, 5.5, 1.8],
        [7.7, 3.8, 6.7, 2.2],
        [7.7, 2.6, 6.9, 2.3],
        [6.0, 2.2, 5.0, 1.5],
        [6.9, 3.2, 5.7, 2.3],
        [5.6, 2.8, 4.9, 2.0],
        [7.7, 2.8, 6.7, 2.0],
        [6.3, 2.7, 4.9, 1.8],
        [6.7, 3.3, 5.7, 2.1],
        [7.2, 3.2, 6.0, 1.8],
        [6.2, 2.8, 4.8, 1.8],
        [6.1, 3.0, 4.9, 1.8],
        [6.4, 2.8, 5.6, 2.1],
        [7.2, 3.0, 5.8, 1.6],
        [7.4, 2.8, 6.1, 1.9],
        [7.9, 3.8, 6.4, 2.0],
        [6.4, 2.8, 5.6, 2.2],
        [6.3, 2.8, 5.1, 1.5],
        [6.1, 2.6, 5.6, 1.4],
        [7.7, 3.0, 6.1, 2.3],
        [6.3, 3.4, 5.6, 2.4],
        [6.4, 3.1, 5.5, 1.8],
        [6.0, 3.0, 4.8, 1.8],
        [6.9, 3.1, 5.4, 2.1],
        [6.7, 3.1, 5.6, 2.4],
        [6.9, 3.1, 5.1, 2.3],
        [5.8, 2.7, 5.1, 1.9],
        [6.8, 3.2, 5.9, 2.3],
        [6.7, 3.3, 5.7, 2.5],
        [6.7, 3.0, 5.2, 2.3],
        [6.3, 2.5, 5.0, 1.9],
        [6.5, 3.0, 5.2, 2.0],
        [6.2, 3.4, 5.4, 2.3],
        [5.9, 3.0, 5.1, 1.8],
    ]
    target = [
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
        1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
        1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,
        2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2,
        2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2, 2,
    ]
    feature_names = ["sepal length (cm)", "sepal width (cm)", "petal length (cm)", "petal width (cm)"]
    target_names = ["setosa", "versicolor", "virginica"]
    X = Matrix(data)
    if return_X_y:
        return X, target
    return X, target, feature_names, target_names
