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
    swalang -m test tests/test_math.sw tests/test_strings.sw
"""

leta os
leta sys

# ==============================================================================
#  Exceptions and result objects
# ==============================================================================

ainisha SkipTest(Isipokuwa):
    """Raise to mark a test as skipped."""
    pita


ainisha _ExpectedFailure(Isipokuwa):
    pita


ainisha _UnexpectedSuccess:
    pita


ainisha TestResult:
    """Collects the outcome of a test run."""

    fafanua __anza__(nafsi):
        nafsi.tests_run = 0
        nafsi.failures = 0
        nafsi.errors = 0
        nafsi.skipped = 0
        nafsi.expected_failures = 0
        nafsi.unexpected_successes = 0
        nafsi.failure_details = []
        nafsi.error_details = []
        nafsi.skipped_details = []
        nafsi.unexpected_success_details = []

    fafanua startTest(nafsi, test):
        nafsi.tests_run = nafsi.tests_run + 1

    fafanua addSuccess(nafsi, test):
        rudisha Tupu

    fafanua addFailure(nafsi, test, error):
        nafsi.failures = nafsi.failures + 1
        nafsi.failure_details.append((test, error))

    fafanua addError(nafsi, test, error):
        nafsi.errors = nafsi.errors + 1
        nafsi.error_details.append((test, error))

    fafanua addSkip(nafsi, test, reason):
        nafsi.skipped = nafsi.skipped + 1
        nafsi.skipped_details.append((test, reason))

    fafanua addExpectedFailure(nafsi, test, error):
        nafsi.expected_failures = nafsi.expected_failures + 1

    fafanua addUnexpectedSuccess(nafsi, test):
        nafsi.unexpected_successes = nafsi.unexpected_successes + 1
        nafsi.unexpected_success_details.append(test)

    fafanua wasSuccessful(nafsi):
        rudisha nafsi.failures == 0 na nafsi.errors == 0 na nafsi.unexpected_successes == 0

    fafanua summary(nafsi):
        rudisha umbiza_maneno("ran {nafsi.tests_run} test(s): {nafsi.failures} failure(s), {nafsi.errors} error(s), {nafsi.skipped} skipped, {nafsi.expected_failures} expected failure(s), {nafsi.unexpected_successes} unexpected success(es)")


ainisha _RaisesContext:
    """Context manager returned by ``assertRaises`` when no callable is given."""

    fafanua __anza__(nafsi, test_case, exc_type):
        nafsi.test_case = test_case
        nafsi.exc_type = exc_type
        nafsi.exception = Tupu

    fafanua __ingia__(nafsi):
        rudisha nafsi

    fafanua __toka__(nafsi, exc_type, exc_value, traceback):
        ikiwa exc_type ni Tupu:
            nafsi.test_case.fail(umbiza_maneno("expected {nafsi.exc_type.__name__} to be raised"))
        ikiwa ni_sampuli(exc_value, nafsi.exc_type):
            nafsi.exception = exc_value
            rudisha Kweli
        rudisha Uongo


# ==============================================================================
#  TestCase
# ==============================================================================

ainisha TestCase:
    """Base class for test cases."""

    fafanua setUp(nafsi):
        rudisha Tupu

    fafanua tearDown(nafsi):
        rudisha Tupu

    # ---- identity / ordering -------------------------------------------

    fafanua _test_id(nafsi):
        class_name = pata_sifa(nafsi, "_test_class_name", "TestCase")
        rudisha umbiza_maneno("{class_name}.{nafsi._test_method}")

    fafanua id(nafsi):
        rudisha nafsi._test_id()

    fafanua shortDescription(nafsi):
        rudisha Tupu

    fafanua fail(nafsi, msg="test failed"):
        ibua KosaLaKudai(msg)

    fafanua assertEqual(nafsi, first, second, msg=""):
        ikiwa first != second:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} != {second}"))

    fafanua assertNotEqual(nafsi, first, second, msg=""):
        ikiwa first == second:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} == {second}"))

    fafanua assertTrue(nafsi, expr, msg=""):
        ikiwa sio expr:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{expr} is not true"))

    fafanua assertFalse(nafsi, expr, msg=""):
        ikiwa expr:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{expr} is not false"))

    fafanua assertIs(nafsi, first, second, msg=""):
        ikiwa first ni sio second:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} is not {second}"))

    fafanua assertIsNot(nafsi, first, second, msg=""):
        ikiwa first ni second:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} is {second}"))

    fafanua assertIsNone(nafsi, value, msg=""):
        ikiwa value ni sio Tupu:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{value} is not None"))

    fafanua assertIsNotNone(nafsi, value, msg=""):
        ikiwa value ni Tupu:
            nafsi.fail(msg ikiwa msg ingine "value is None")

    fafanua assertIn(nafsi, member, container, msg=""):
        ikiwa member sio katika container:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{member} not found in {container}"))

    fafanua assertNotIn(nafsi, member, container, msg=""):
        ikiwa member katika container:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{member} unexpectedly found in {container}"))

    fafanua assertIsInstance(nafsi, value, cls, msg=""):
        ikiwa sio ni_sampuli(value, cls):
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{value} is not an instance of {cls}"))

    fafanua assertNotIsInstance(nafsi, value, cls, msg=""):
        ikiwa ni_sampuli(value, cls):
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{value} is an instance of {cls}"))

    fafanua assertGreater(nafsi, first, second, msg=""):
        ikiwa sio first > second:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} is not greater than {second}"))

    fafanua assertGreaterEqual(nafsi, first, second, msg=""):
        ikiwa sio first >= second:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} is not greater than or equal to {second}"))

    fafanua assertLess(nafsi, first, second, msg=""):
        ikiwa sio first < second:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} is not less than {second}"))

    fafanua assertLessEqual(nafsi, first, second, msg=""):
        ikiwa sio first <= second:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} is not less than or equal to {second}"))

    fafanua assertAlmostEqual(nafsi, first, second, places=7, msg=""):
        ikiwa viringisha(first - second, places) != 0:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} != {second} within {places} places"))

    fafanua assertNotAlmostEqual(nafsi, first, second, places=7, msg=""):
        ikiwa viringisha(first - second, places) == 0:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} == {second} within {places} places"))

    fafanua assertListEqual(nafsi, first, second, msg=""):
        nafsi.assertEqual(first, second, msg)

    fafanua assertTupleEqual(nafsi, first, second, msg=""):
        nafsi.assertEqual(first, second, msg)

    fafanua assertDictEqual(nafsi, first, second, msg=""):
        nafsi.assertEqual(first, second, msg)

    fafanua assertSetEqual(nafsi, first, second, msg=""):
        nafsi.assertEqual(first, second, msg)

    fafanua assertMultiLineEqual(nafsi, first, second, msg=""):
        nafsi.assertEqual(first, second, msg)

    fafanua assertRaises(nafsi, exc_type, func=Tupu, *args, **kwargs):
        ikiwa func ni Tupu:
            rudisha _RaisesContext(nafsi, exc_type)
        jaribu:
            func(*args, **kwargs)
        isipokuwa exc_type:
            rudisha Tupu
        isipokuwa Isipokuwa kama error:
            nafsi.fail(umbiza_maneno("expected {exc_type.__name__}, got {aina(error).__name__}: {error}"))
        nafsi.fail(umbiza_maneno("expected {exc_type.__name__} to be raised"))
        rudisha Tupu

    fafanua assertRaisesRegex(nafsi, exc_type, pattern, func=Tupu, *args, **kwargs):
        ikiwa func ni Tupu:
            rudisha _RaisesRegexContext(nafsi, exc_type, pattern)
        jaribu:
            func(*args, **kwargs)
        isipokuwa exc_type kama error:
            ikiwa pattern sio katika maneno(error):
                nafsi.fail(umbiza_maneno("'{pattern}' not found in '{error}'"))
            rudisha Tupu
        isipokuwa Isipokuwa kama error:
            nafsi.fail(umbiza_maneno("expected {exc_type.__name__}, got {aina(error).__name__}: {error}"))
        nafsi.fail(umbiza_maneno("expected {exc_type.__name__} to be raised"))
        rudisha Tupu

    fafanua assertRegex(nafsi, text, pattern, msg=""):
        ikiwa pattern sio katika maneno(text):
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("'{pattern}' not found in '{text}'"))

    fafanua assertNotRegex(nafsi, text, pattern, msg=""):
        ikiwa pattern katika maneno(text):
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("'{pattern}' unexpectedly found in '{text}'"))

    fafanua assertCountEqual(nafsi, first, second, msg=""):
        remaining = orodha(second)
        kwa item katika first:
            found = Uongo
            kwa index katika pengo(urefu(remaining)):
                ikiwa remaining[index] == item:
                    remaining.pop(index)
                    found = Kweli
                    vunja
            ikiwa sio found:
                nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} != {second}"))
        ikiwa urefu(remaining) != 0:
            nafsi.fail(msg ikiwa msg ingine umbiza_maneno("{first} != {second}"))

    # ---- execution ------------------------------------------------------

    fafanua run(nafsi, result=Tupu):
        ikiwa result ni Tupu:
            result = TestResult()
        method_name = pata_sifa(nafsi, "_test_method", Tupu)
        ikiwa method_name ni Tupu:
            kwa name katika orodha_sifa(nafsi):
                ikiwa name.startswith("test"):
                    method_name = name
                    vunja
        ikiwa method_name ni Tupu:
            rudisha result

        nafsi._test_method = method_name
        result.startTest(nafsi)
        method = pata_sifa(nafsi, method_name)
        outcome = Tupu

        status = "success"
        setup_ok = Uongo
        jaribu:
            nafsi.setUp()
            setup_ok = Kweli
            outcome = method()
        isipokuwa SkipTest kama error:
            status = "skip"
            result.addSkip(nafsi, maneno(error))
        isipokuwa _ExpectedFailure kama error:
            status = "expected"
            result.addExpectedFailure(nafsi, error)
        isipokuwa KosaLaKudai kama error:
            status = "failure"
            result.addFailure(nafsi, error)
        isipokuwa Isipokuwa kama error:
            status = "error"
            result.addError(nafsi, error)

        ikiwa setup_ok:
            jaribu:
                nafsi.tearDown()
            isipokuwa Isipokuwa kama error:
                status = "error"
                result.addError(nafsi, error)

        ikiwa status == "success":
            ikiwa ni_sampuli(outcome, _UnexpectedSuccess):
                result.addUnexpectedSuccess(nafsi)
            ingine:
                result.addSuccess(nafsi)

        rudisha result


ainisha _RaisesRegexContext:
    fafanua __anza__(nafsi, test_case, exc_type, pattern):
        nafsi.test_case = test_case
        nafsi.exc_type = exc_type
        nafsi.pattern = pattern
        nafsi.exception = Tupu

    fafanua __ingia__(nafsi):
        rudisha nafsi

    fafanua __toka__(nafsi, exc_type, exc_value, traceback):
        ikiwa exc_type ni Tupu:
            nafsi.test_case.fail(umbiza_maneno("expected {nafsi.exc_type.__name__} to be raised"))
        ikiwa sio ni_sampuli(exc_value, nafsi.exc_type):
            rudisha Uongo
        ikiwa nafsi.pattern sio katika maneno(exc_value):
            nafsi.test_case.fail(umbiza_maneno("'{nafsi.pattern}' not found in '{exc_value}'"))
        nafsi.exception = exc_value
        rudisha Kweli


ainisha FunctionTestCase(TestCase):
    """Wrap a plain ``test_*`` function as a test case."""

    fafanua __anza__(nafsi, func, name=Tupu):
        nafsi.func = func
        nafsi.name = name ikiwa name ni sio Tupu ingine pata_sifa(func, "__name__", "test_function")

    fafanua _test_id(nafsi):
        rudisha nafsi.name

    fafanua run(nafsi, result=Tupu):
        ikiwa result ni Tupu:
            result = TestResult()
        result.startTest(nafsi)
        status = "success"
        outcome = Tupu
        jaribu:
            outcome = nafsi.func()
        isipokuwa SkipTest kama error:
            status = "skip"
            result.addSkip(nafsi, maneno(error))
        isipokuwa _ExpectedFailure kama error:
            status = "expected"
            result.addExpectedFailure(nafsi, error)
        isipokuwa KosaLaKudai kama error:
            status = "failure"
            result.addFailure(nafsi, error)
        isipokuwa Isipokuwa kama error:
            status = "error"
            result.addError(nafsi, error)
        ikiwa status == "success":
            ikiwa ni_sampuli(outcome, _UnexpectedSuccess):
                result.addUnexpectedSuccess(nafsi)
            ingine:
                result.addSuccess(nafsi)
        rudisha result


# ==============================================================================
#  Suite / runner
# ==============================================================================

ainisha TestSuite:
    fafanua __anza__(nafsi, tests=Tupu):
        nafsi.tests = []
        ikiwa tests ni sio Tupu:
            kwa test katika tests:
                nafsi.addTest(test)

    fafanua addTest(nafsi, test):
        nafsi.tests.append(test)

    fafanua addTests(nafsi, tests):
        kwa test katika tests:
            nafsi.addTest(test)

    fafanua countTestCases(nafsi):
        rudisha urefu(nafsi.tests)

    fafanua run(nafsi, result=Tupu):
        ikiwa result ni Tupu:
            result = TestResult()
        kwa test katika nafsi.tests:
            test.run(result)
        rudisha result


ainisha TestLoader:
    fafanua loadTestsFromTestCase(nafsi, test_case_class):
        suite = TestSuite()
        names = orodha_sifa(test_case_class)
        kwa name katika names:
            ikiwa name.startswith("test"):
                method = pata_sifa(test_case_class, name)
                ikiwa inayoitika(method):
                    instance = test_case_class()
                    instance._test_method = name
                    instance._test_class_name = test_case_class.__name__
                    suite.addTest(instance)
        rudisha suite

    fafanua loadTestsFromNamespace(nafsi, namespace):
        suite = TestSuite()
        classes = []
        functions = []

        kwa name katika namespace.keys():
            value = namespace[name]
            ikiwa ni_sampuli(value, aina) na ni_aina_dogo(value, TestCase) na value ni sio TestCase na value ni sio FunctionTestCase:
                classes.append(value)
            ikiwaingine name.startswith("test") na inayoitika(value):
                functions.append((name, value))

        kwa test_class katika classes:
            suite.addTests(nafsi.loadTestsFromTestCase(test_class).tests)
        kwa pair katika functions:
            suite.addTest(FunctionTestCase(pair[1], pair[0]))
        rudisha suite

    fafanua loadTestsFromModule(nafsi, module):
        rudisha nafsi.loadTestsFromNamespace(vigezo(module))

    fafanua loadTestsFromName(nafsi, path):
        leta swalang_importlib
        module = swalang_importlib.load_module_from_path(os.path.abspath(path))
        rudisha nafsi.loadTestsFromModule(module)

    fafanua loadTestsFromNames(nafsi, paths):
        suite = TestSuite()
        kwa path katika paths:
            suite.addTests(nafsi.loadTestsFromName(path).tests)
        rudisha suite

    fafanua discover(nafsi, start_dir=".", pattern="test*.sw"):
        leta swalang_importlib
        suite = TestSuite()
        kwa entry katika os.walk(start_dir):
            dirpath = entry[0]
            dirnames = entry[1]
            filenames = entry[2]

            index = urefu(dirnames) - 1
            wakati index >= 0:
                ikiwa dirnames[index] katika [".git", "__pycache__", ".extensions", "node_modules", "bin"]:
                    dirnames.pop(index)
                index = index - 1

            kwa filename katika filenames:
                ikiwa _matches_pattern(filename, pattern):
                    full_path = os.path.abspath(os.path.join(dirpath, filename))
                    jaribu:
                        module = swalang_importlib.load_module_from_path(full_path)
                        suite.addTests(nafsi.loadTestsFromModule(module).tests)
                    isipokuwa Isipokuwa kama error:
                        suite.addTest(_LoadFailure(full_path, error))
        rudisha suite


ainisha _LoadFailure(TestCase):
    fafanua __anza__(nafsi, path, error):
        nafsi.path = path
        nafsi.error = error

    fafanua id(nafsi):
        rudisha nafsi.path

    fafanua run(nafsi, result=Tupu):
        ikiwa result ni Tupu:
            result = TestResult()
        result.startTest(nafsi)
        result.addError(nafsi, nafsi.error)
        rudisha result


fafanua _matches_pattern(filename, pattern):
    ikiwa "*" sio katika pattern:
        rudisha filename == pattern
    parts = pattern.gawa("*")
    prefix = parts[0]
    suffix = parts[urefu(parts) - 1]
    ikiwa urefu(filename) < urefu(prefix) + urefu(suffix):
        rudisha Uongo
    rudisha filename.startswith(prefix) na filename.endswith(suffix)


defaultTestLoader = TestLoader()


ainisha TextTestRunner:
    fafanua __anza__(nafsi, verbosity=1):
        nafsi.verbosity = verbosity

    fafanua run(nafsi, suite):
        result = TestResult()
        suite.run(result)

        ikiwa nafsi.verbosity > 0:
            kwa detail katika result.failure_details:
                andika(umbiza_maneno("FAIL: {detail[0].id()}: {detail[1]}"))
            kwa detail katika result.error_details:
                andika(umbiza_maneno("ERROR: {detail[0].id()}: {detail[1]}"))
            kwa detail katika result.skipped_details:
                andika(umbiza_maneno("SKIP: {detail[0].id()}: {detail[1]}"))
            kwa test katika result.unexpected_success_details:
                andika(umbiza_maneno("UNEXPECTED SUCCESS: {test.id()}"))
            andika(result.summary())

        rudisha result


fafanua run_tests(namespace=Tupu, verbosity=1):
    """Discover and run tests in ``namespace`` (usually ``globals()``)."""
    ikiwa namespace ni Tupu:
        namespace = vigezo_vya_jumla()
    ikiwa sio ni_sampuli(namespace, kamusi):
        namespace = vigezo(namespace)
    suite = defaultTestLoader.loadTestsFromNamespace(namespace)
    rudisha TextTestRunner(verbosity=verbosity).run(suite)


fafanua run_module(module, verbosity=1):
    """Run every test found in an imported module."""
    rudisha run_tests(vigezo(module), verbosity)


fafanua main(namespace=Tupu, verbosity=1):
    """Alias for :func:`run_tests`; returns the result object."""
    rudisha run_tests(namespace, verbosity)


fafanua _usage():
    andika("usage: swalang -m test [-v|-q] [FILE|DIRECTORY ...]")
    andika("")
    andika("Runs tests discovered in the given files/directories.")
    andika("With no arguments, test*.sw files under the current directory are used.")


fafanua _cli_main(args):
    verbosity = 1
    paths = []
    kwa arg katika args:
        ikiwa arg katika ["-v", "--verbose"]:
            verbosity = 2
        ikiwaingine arg katika ["-q", "--quiet"]:
            verbosity = 0
        ikiwaingine arg katika ["-h", "--help"]:
            _usage()
            rudisha "help"
        ikiwaingine arg.startswith("-"):
            andika(umbiza_maneno("test: unrecognized option '{arg}'"))
            _usage()
            rudisha Tupu
        ingine:
            paths.append(arg)

    suite = TestSuite()
    ikiwa urefu(paths) == 0:
        suite = defaultTestLoader.discover(".")
    ingine:
        kwa path katika paths:
            ikiwa os.path.isdir(path):
                suite.addTests(defaultTestLoader.discover(path).tests)
            ikiwaingine os.path.isfile(path):
                suite.addTests(defaultTestLoader.loadTestsFromName(path).tests)
            ingine:
                andika(umbiza_maneno("test: no such file or directory: {path}"))
                rudisha Tupu

    rudisha TextTestRunner(verbosity=verbosity).run(suite)


fafanua raises(exc_type):
    """Context-manager form: ``with test.raises(ValueError): ...``"""
    rudisha _RaisesContext(_StandaloneFailure(), exc_type)


ainisha _StandaloneFailure:
    fafanua fail(nafsi, msg):
        ibua KosaLaKudai(msg)


# ==============================================================================
#  Decorators
# ==============================================================================

fafanua skip(reason="skipped"):
    fafanua decorator(func):
        fafanua wrapper(*args, **kwargs):
            ibua SkipTest(reason)
        rudisha wrapper
    rudisha decorator


fafanua skipIf(condition, reason="skipped"):
    fafanua decorator(func):
        ikiwa condition:
            fafanua wrapper(*args, **kwargs):
                ibua SkipTest(reason)
            rudisha wrapper
        rudisha func
    rudisha decorator


fafanua expectedFailure(func):
    fafanua wrapper(*args, **kwargs):
        jaribu:
            func(*args, **kwargs)
        isipokuwa SkipTest kama error:
            ibua error
        isipokuwa Isipokuwa kama error:
            ibua _ExpectedFailure(maneno(error))
        rudisha _UnexpectedSuccess()
    rudisha wrapper


ikiwa __name__ == "__main__":
    _result = _cli_main(sys.argv[1:])
    ikiwa _result == "help":
        sys.exit(0)
    ikiwa _result ni Tupu:
        sys.exit(1)
    ikiwa _result.wasSuccessful():
        sys.exit(0)
    sys.exit(1)
