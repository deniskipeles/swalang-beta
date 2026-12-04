"""
10 - Exception Handling
=======================

Goal
----
Learn how Swalang reports and recovers from errors:

* ``try`` / ``except`` / ``finally``
* catching specific exception types
* catching several types with a tuple
* raising built-in and custom exceptions
* nested ``try`` blocks
* multiple ``except`` clauses

Run it with::

    ./bin/swalang examples/en/10_exception_handling.py
"""

print("--- catching a specific exception ---")

try:
    # Raise an exception explicitly to demonstrate the handler.
    raise TypeError("cannot combine text and a number")
except TypeError as error:
    print(f"caught TypeError: {error}")

print("\n--- finally always runs ---")

try:
    print("inside try")
    raise ValueError("something went wrong")
except ValueError as error:
    print(f"caught ValueError: {error}")
finally:
    print("finally block runs whether or not an error occurred")

print("\n--- multiple except clauses ---")


def classify_error(kind):
    try:
        if kind == "key":
            raise KeyError("missing key")
        elif kind == "index":
            raise IndexError("index out of range")
        else:
            raise RuntimeError("unknown kind")
    except KeyError as error:
        print(f"key error: {error}")
    except IndexError as error:
        print(f"index error: {error}")
    except RuntimeError as error:
        print(f"runtime error: {error}")


classify_error("key")
classify_error("index")
classify_error("other")

print("\n--- tuple of exception types ---")

try:
    # Either ValueError or TypeError is acceptable here.
    raise ValueError("not a number")
except (ValueError, TypeError) as error:
    print(f"caught one of (ValueError, TypeError): {error}")

print("\n--- custom exceptions ---")


class ValidationError(Exception):
    def __init__(self, field, message):
        # Custom exceptions can carry structured data.
        self.field = field
        self.message = message
        super().__init__(f"{field}: {message}")


def validate_age(age):
    if age < 0:
        raise ValidationError("age", "cannot be negative")
    return age


try:
    validate_age(-5)
except ValidationError as error:
    print(f"caught ValidationError: {error}")
    print(f"field={error.field}, message={error.message}")

print("\n--- nested try blocks ---")

try:
    print("outer try starts")
    try:
        print("inner try starts")
        raise ValueError("error from the inner block")
    except TypeError:
        print("inner except does not match")
    print("this line is skipped")
except ValueError as error:
    print(f"outer except caught: {error}")

print("\nDone with exception handling.")
