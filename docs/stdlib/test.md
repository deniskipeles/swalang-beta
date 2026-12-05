# `test` — xUnit-style testing

The `test` module is a pure Swalang test framework modelled on Python's
`unittest`. Tests are methods whose names start with `test` on a `TestCase`
subclass, or top-level functions whose names start with `test`.

```python
import test

class MathTests(test.TestCase):
    def setUp(self):
        self.values = [1, 2, 3]

    def test_sum(self):
        self.assertEqual(sum(self.values), 6)

    def test_error(self):
        with test.raises(ValueError):
            int("not a number")

def test_top_level():
    assert "la" in "Swalang"

result = test.run_tests(globals())
assert result.wasSuccessful()
```

## Running tests from the command line

```sh
swalang -m test
swalang -m test tests/test_math.py tests/test_strings.py
swalang -m test -v tests/
```

With no paths, the runner discovers `test*.py` files under the current
directory. It exits with status `0` only when every test passes.

## TestCase assertions

`assertEqual`, `assertNotEqual`, `assertTrue`, `assertFalse`, `assertIs`,
`assertIsNot`, `assertIsNone`, `assertIsNotNone`, `assertIn`, `assertNotIn`,
`assertIsInstance`, `assertNotIsInstance`, `assertGreater`, `assertGreaterEqual`,
`assertLess`, `assertLessEqual`, `assertAlmostEqual`, `assertNotAlmostEqual`,
`assertListEqual`, `assertTupleEqual`, `assertDictEqual`, `assertSetEqual`,
`assertMultiLineEqual`, `assertRaises`, `assertRaisesRegex`, `assertRegex`,
`assertNotRegex`, `assertCountEqual`, and `fail`.

`assertRaises` and `assertRaisesRegex` can be used as context managers:

```python
with test.raises(ValueError) as caught:
    raise ValueError("bad input")
assert "bad" in str(caught.exception)
```

## Decorators

- `@test.skip(reason)` always skips a test.
- `@test.skipIf(condition, reason)` skips when the condition is true.
- `@test.expectedFailure` marks a test that is expected to fail.

## Result objects

`run_tests()` returns a `TestResult` with `tests_run`, `failures`, `errors`,
`skipped`, `expected_failures`, `unexpected_successes`, `wasSuccessful()`, and
`summary()`.
