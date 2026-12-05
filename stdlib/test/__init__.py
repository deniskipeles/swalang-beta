"""
A small xUnit-style testing framework for Swalang.

Typical use::

    import test

    class MathTests(test.TestCase):
        def test_addition(self):
            self.assertEqual(1 + 1, 2)

        def test_failure_is_reported(self):
            self.assertIn("la", "Swalang")

    result = test.run_tests(globals())
    assert result.wasSuccessful()

The runner discovers ``TestCase`` subclasses and top-level functions whose
names start with ``test`` in the namespace you pass to ``run_tests``.

The module is also runnable from the command line::

    swalang -m test
    swalang -m test tests/test_math.py tests/test_strings.py
"""

import os
import sys

# ==============================================================================
#  Exceptions and result objects
# ==============================================================================

class SkipTest(Exception):
    """Raise to mark a test as skipped."""
    pass


class _ExpectedFailure(Exception):
    pass


class _UnexpectedSuccess:
    pass


class TestResult:
    """Collects the outcome of a test run."""

    def __init__(self):
        self.tests_run = 0
        self.failures = 0
        self.errors = 0
        self.skipped = 0
        self.expected_failures = 0
        self.unexpected_successes = 0
        self.failure_details = []
        self.error_details = []
        self.skipped_details = []
        self.unexpected_success_details = []

    def startTest(self, test):
        self.tests_run = self.tests_run + 1

    def addSuccess(self, test):
        return None

    def addFailure(self, test, error):
        self.failures = self.failures + 1
        self.failure_details.append((test, error))

    def addError(self, test, error):
        self.errors = self.errors + 1
        self.error_details.append((test, error))

    def addSkip(self, test, reason):
        self.skipped = self.skipped + 1
        self.skipped_details.append((test, reason))

    def addExpectedFailure(self, test, error):
        self.expected_failures = self.expected_failures + 1

    def addUnexpectedSuccess(self, test):
        self.unexpected_successes = self.unexpected_successes + 1
        self.unexpected_success_details.append(test)

    def wasSuccessful(self):
        return self.failures == 0 and self.errors == 0 and self.unexpected_successes == 0

    def summary(self):
        return format_str("ran {self.tests_run} test(s): {self.failures} failure(s), {self.errors} error(s), {self.skipped} skipped, {self.expected_failures} expected failure(s), {self.unexpected_successes} unexpected success(es)")


class _RaisesContext:
    """Context manager returned by ``assertRaises`` when no callable is given."""

    def __init__(self, test_case, exc_type):
        self.test_case = test_case
        self.exc_type = exc_type
        self.exception = None

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        if exc_type is None:
            self.test_case.fail(format_str("expected {self.exc_type.__name__} to be raised"))
        if isinstance(exc_value, self.exc_type):
            self.exception = exc_value
            return True
        return False


# ==============================================================================
#  TestCase
# ==============================================================================

class TestCase:
    """Base class for test cases."""

    def setUp(self):
        return None

    def tearDown(self):
        return None

    # ---- identity / ordering -------------------------------------------

    def _test_id(self):
        class_name = getattr(self, "_test_class_name", "TestCase")
        return format_str("{class_name}.{self._test_method}")

    def id(self):
        return self._test_id()

    def shortDescription(self):
        return None

    def fail(self, msg="test failed"):
        raise AssertionError(msg)

    def assertEqual(self, first, second, msg=""):
        if first != second:
            self.fail(msg if msg else format_str("{first} != {second}"))

    def assertNotEqual(self, first, second, msg=""):
        if first == second:
            self.fail(msg if msg else format_str("{first} == {second}"))

    def assertTrue(self, expr, msg=""):
        if not expr:
            self.fail(msg if msg else format_str("{expr} is not true"))

    def assertFalse(self, expr, msg=""):
        if expr:
            self.fail(msg if msg else format_str("{expr} is not false"))

    def assertIs(self, first, second, msg=""):
        if first is not second:
            self.fail(msg if msg else format_str("{first} is not {second}"))

    def assertIsNot(self, first, second, msg=""):
        if first is second:
            self.fail(msg if msg else format_str("{first} is {second}"))

    def assertIsNone(self, value, msg=""):
        if value is not None:
            self.fail(msg if msg else format_str("{value} is not None"))

    def assertIsNotNone(self, value, msg=""):
        if value is None:
            self.fail(msg if msg else "value is None")

    def assertIn(self, member, container, msg=""):
        if member not in container:
            self.fail(msg if msg else format_str("{member} not found in {container}"))

    def assertNotIn(self, member, container, msg=""):
        if member in container:
            self.fail(msg if msg else format_str("{member} unexpectedly found in {container}"))

    def assertIsInstance(self, value, cls, msg=""):
        if not isinstance(value, cls):
            self.fail(msg if msg else format_str("{value} is not an instance of {cls}"))

    def assertNotIsInstance(self, value, cls, msg=""):
        if isinstance(value, cls):
            self.fail(msg if msg else format_str("{value} is an instance of {cls}"))

    def assertGreater(self, first, second, msg=""):
        if not first > second:
            self.fail(msg if msg else format_str("{first} is not greater than {second}"))

    def assertGreaterEqual(self, first, second, msg=""):
        if not first >= second:
            self.fail(msg if msg else format_str("{first} is not greater than or equal to {second}"))

    def assertLess(self, first, second, msg=""):
        if not first < second:
            self.fail(msg if msg else format_str("{first} is not less than {second}"))

    def assertLessEqual(self, first, second, msg=""):
        if not first <= second:
            self.fail(msg if msg else format_str("{first} is not less than or equal to {second}"))

    def assertAlmostEqual(self, first, second, places=7, msg=""):
        if round(first - second, places) != 0:
            self.fail(msg if msg else format_str("{first} != {second} within {places} places"))

    def assertNotAlmostEqual(self, first, second, places=7, msg=""):
        if round(first - second, places) == 0:
            self.fail(msg if msg else format_str("{first} == {second} within {places} places"))

    def assertListEqual(self, first, second, msg=""):
        self.assertEqual(first, second, msg)

    def assertTupleEqual(self, first, second, msg=""):
        self.assertEqual(first, second, msg)

    def assertDictEqual(self, first, second, msg=""):
        self.assertEqual(first, second, msg)

    def assertSetEqual(self, first, second, msg=""):
        self.assertEqual(first, second, msg)

    def assertMultiLineEqual(self, first, second, msg=""):
        self.assertEqual(first, second, msg)

    def assertRaises(self, exc_type, func=None, *args, **kwargs):
        if func is None:
            return _RaisesContext(self, exc_type)
        try:
            func(*args, **kwargs)
        except exc_type:
            return None
        except Exception as error:
            self.fail(format_str("expected {exc_type.__name__}, got {type(error).__name__}: {error}"))
        self.fail(format_str("expected {exc_type.__name__} to be raised"))
        return None

    def assertRaisesRegex(self, exc_type, pattern, func=None, *args, **kwargs):
        if func is None:
            return _RaisesRegexContext(self, exc_type, pattern)
        try:
            func(*args, **kwargs)
        except exc_type as error:
            if pattern not in str(error):
                self.fail(format_str("'{pattern}' not found in '{error}'"))
            return None
        except Exception as error:
            self.fail(format_str("expected {exc_type.__name__}, got {type(error).__name__}: {error}"))
        self.fail(format_str("expected {exc_type.__name__} to be raised"))
        return None

    def assertRegex(self, text, pattern, msg=""):
        if pattern not in str(text):
            self.fail(msg if msg else format_str("'{pattern}' not found in '{text}'"))

    def assertNotRegex(self, text, pattern, msg=""):
        if pattern in str(text):
            self.fail(msg if msg else format_str("'{pattern}' unexpectedly found in '{text}'"))

    def assertCountEqual(self, first, second, msg=""):
        remaining = list(second)
        for item in first:
            found = False
            for index in range(len(remaining)):
                if remaining[index] == item:
                    remaining.pop(index)
                    found = True
                    break
            if not found:
                self.fail(msg if msg else format_str("{first} != {second}"))
        if len(remaining) != 0:
            self.fail(msg if msg else format_str("{first} != {second}"))

    # ---- execution ------------------------------------------------------

    def run(self, result=None):
        if result is None:
            result = TestResult()
        method_name = getattr(self, "_test_method", None)
        if method_name is None:
            for name in dir(self):
                if name.startswith("test"):
                    method_name = name
                    break
        if method_name is None:
            return result

        self._test_method = method_name
        result.startTest(self)
        method = getattr(self, method_name)
        outcome = None

        status = "success"
        setup_ok = False
        try:
            self.setUp()
            setup_ok = True
            outcome = method()
        except SkipTest as error:
            status = "skip"
            result.addSkip(self, str(error))
        except _ExpectedFailure as error:
            status = "expected"
            result.addExpectedFailure(self, error)
        except AssertionError as error:
            status = "failure"
            result.addFailure(self, error)
        except Exception as error:
            status = "error"
            result.addError(self, error)

        if setup_ok:
            try:
                self.tearDown()
            except Exception as error:
                status = "error"
                result.addError(self, error)

        if status == "success":
            if isinstance(outcome, _UnexpectedSuccess):
                result.addUnexpectedSuccess(self)
            else:
                result.addSuccess(self)

        return result


class _RaisesRegexContext:
    def __init__(self, test_case, exc_type, pattern):
        self.test_case = test_case
        self.exc_type = exc_type
        self.pattern = pattern
        self.exception = None

    def __enter__(self):
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        if exc_type is None:
            self.test_case.fail(format_str("expected {self.exc_type.__name__} to be raised"))
        if not isinstance(exc_value, self.exc_type):
            return False
        if self.pattern not in str(exc_value):
            self.test_case.fail(format_str("'{self.pattern}' not found in '{exc_value}'"))
        self.exception = exc_value
        return True


class FunctionTestCase(TestCase):
    """Wrap a plain ``test_*`` function as a test case."""

    def __init__(self, func, name=None):
        self.func = func
        self.name = name if name is not None else getattr(func, "__name__", "test_function")

    def _test_id(self):
        return self.name

    def run(self, result=None):
        if result is None:
            result = TestResult()
        result.startTest(self)
        status = "success"
        outcome = None
        try:
            outcome = self.func()
        except SkipTest as error:
            status = "skip"
            result.addSkip(self, str(error))
        except _ExpectedFailure as error:
            status = "expected"
            result.addExpectedFailure(self, error)
        except AssertionError as error:
            status = "failure"
            result.addFailure(self, error)
        except Exception as error:
            status = "error"
            result.addError(self, error)
        if status == "success":
            if isinstance(outcome, _UnexpectedSuccess):
                result.addUnexpectedSuccess(self)
            else:
                result.addSuccess(self)
        return result


# ==============================================================================
#  Suite / runner
# ==============================================================================

class TestSuite:
    def __init__(self, tests=None):
        self.tests = []
        if tests is not None:
            for test in tests:
                self.addTest(test)

    def addTest(self, test):
        self.tests.append(test)

    def addTests(self, tests):
        for test in tests:
            self.addTest(test)

    def countTestCases(self):
        return len(self.tests)

    def run(self, result=None):
        if result is None:
            result = TestResult()
        for test in self.tests:
            test.run(result)
        return result


class TestLoader:
    def loadTestsFromTestCase(self, test_case_class):
        suite = TestSuite()
        names = dir(test_case_class)
        for name in names:
            if name.startswith("test"):
                method = getattr(test_case_class, name)
                if callable(method):
                    instance = test_case_class()
                    instance._test_method = name
                    instance._test_class_name = test_case_class.__name__
                    suite.addTest(instance)
        return suite

    def loadTestsFromNamespace(self, namespace):
        suite = TestSuite()
        classes = []
        functions = []

        for name in namespace.keys():
            value = namespace[name]
            if isinstance(value, type) and issubclass(value, TestCase) and value is not TestCase and value is not FunctionTestCase:
                classes.append(value)
            elif name.startswith("test") and callable(value):
                functions.append((name, value))

        for test_class in classes:
            suite.addTests(self.loadTestsFromTestCase(test_class).tests)
        for pair in functions:
            suite.addTest(FunctionTestCase(pair[1], pair[0]))
        return suite

    def loadTestsFromModule(self, module):
        return self.loadTestsFromNamespace(vars(module))

    def loadTestsFromName(self, path):
        import swalang_importlib
        module = swalang_importlib.load_module_from_path(os.path.abspath(path))
        return self.loadTestsFromModule(module)

    def loadTestsFromNames(self, paths):
        suite = TestSuite()
        for path in paths:
            suite.addTests(self.loadTestsFromName(path).tests)
        return suite

    def discover(self, start_dir=".", pattern="test*.py"):
        import swalang_importlib
        suite = TestSuite()
        for entry in os.walk(start_dir):
            dirpath = entry[0]
            dirnames = entry[1]
            filenames = entry[2]

            index = len(dirnames) - 1
            while index >= 0:
                if dirnames[index] in [".git", "__pycache__", ".extensions", "node_modules", "bin"]:
                    dirnames.pop(index)
                index = index - 1

            for filename in filenames:
                if _matches_pattern(filename, pattern):
                    full_path = os.path.abspath(os.path.join(dirpath, filename))
                    try:
                        module = swalang_importlib.load_module_from_path(full_path)
                        suite.addTests(self.loadTestsFromModule(module).tests)
                    except Exception as error:
                        suite.addTest(_LoadFailure(full_path, error))
        return suite


class _LoadFailure(TestCase):
    def __init__(self, path, error):
        self.path = path
        self.error = error

    def id(self):
        return self.path

    def run(self, result=None):
        if result is None:
            result = TestResult()
        result.startTest(self)
        result.addError(self, self.error)
        return result


def _matches_pattern(filename, pattern):
    if "*" not in pattern:
        return filename == pattern
    parts = pattern.split("*")
    prefix = parts[0]
    suffix = parts[len(parts) - 1]
    if len(filename) < len(prefix) + len(suffix):
        return False
    return filename.startswith(prefix) and filename.endswith(suffix)


defaultTestLoader = TestLoader()


class TextTestRunner:
    def __init__(self, verbosity=1):
        self.verbosity = verbosity

    def run(self, suite):
        result = TestResult()
        suite.run(result)

        if self.verbosity > 0:
            for detail in result.failure_details:
                print(format_str("FAIL: {detail[0].id()}: {detail[1]}"))
            for detail in result.error_details:
                print(format_str("ERROR: {detail[0].id()}: {detail[1]}"))
            for detail in result.skipped_details:
                print(format_str("SKIP: {detail[0].id()}: {detail[1]}"))
            for test in result.unexpected_success_details:
                print(format_str("UNEXPECTED SUCCESS: {test.id()}"))
            print(result.summary())

        return result


def run_tests(namespace=None, verbosity=1):
    """Discover and run tests in ``namespace`` (usually ``globals()``)."""
    if namespace is None:
        namespace = globals()
    if not isinstance(namespace, dict):
        namespace = vars(namespace)
    suite = defaultTestLoader.loadTestsFromNamespace(namespace)
    return TextTestRunner(verbosity=verbosity).run(suite)


def run_module(module, verbosity=1):
    """Run every test found in an imported module."""
    return run_tests(vars(module), verbosity)


def main(namespace=None, verbosity=1):
    """Alias for :func:`run_tests`; returns the result object."""
    return run_tests(namespace, verbosity)


def _usage():
    print("usage: swalang -m test [-v|-q] [FILE|DIRECTORY ...]")
    print("")
    print("Runs tests discovered in the given files/directories.")
    print("With no arguments, test*.py files under the current directory are used.")


def _cli_main(args):
    verbosity = 1
    paths = []
    for arg in args:
        if arg in ["-v", "--verbose"]:
            verbosity = 2
        elif arg in ["-q", "--quiet"]:
            verbosity = 0
        elif arg in ["-h", "--help"]:
            _usage()
            return "help"
        elif arg.startswith("-"):
            print(format_str("test: unrecognized option '{arg}'"))
            _usage()
            return None
        else:
            paths.append(arg)

    suite = TestSuite()
    if len(paths) == 0:
        suite = defaultTestLoader.discover(".")
    else:
        for path in paths:
            if os.path.isdir(path):
                suite.addTests(defaultTestLoader.discover(path).tests)
            elif os.path.isfile(path):
                suite.addTests(defaultTestLoader.loadTestsFromName(path).tests)
            else:
                print(format_str("test: no such file or directory: {path}"))
                return None

    return TextTestRunner(verbosity=verbosity).run(suite)


def raises(exc_type):
    """Context-manager form: ``with test.raises(ValueError): ...``"""
    return _RaisesContext(_StandaloneFailure(), exc_type)


class _StandaloneFailure:
    def fail(self, msg):
        raise AssertionError(msg)


# ==============================================================================
#  Decorators
# ==============================================================================

def skip(reason="skipped"):
    def decorator(func):
        def wrapper(*args, **kwargs):
            raise SkipTest(reason)
        return wrapper
    return decorator


def skipIf(condition, reason="skipped"):
    def decorator(func):
        if condition:
            def wrapper(*args, **kwargs):
                raise SkipTest(reason)
            return wrapper
        return func
    return decorator


def expectedFailure(func):
    def wrapper(*args, **kwargs):
        try:
            func(*args, **kwargs)
        except SkipTest as error:
            raise error
        except Exception as error:
            raise _ExpectedFailure(str(error))
        return _UnexpectedSuccess()
    return wrapper


if __name__ == "__main__":
    _result = _cli_main(sys.argv[1:])
    if _result == "help":
        sys.exit(0)
    if _result is None:
        sys.exit(1)
    if _result.wasSuccessful():
        sys.exit(0)
    sys.exit(1)
