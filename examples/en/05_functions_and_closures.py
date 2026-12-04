"""
05 - Functions, Closures, and Lambdas
=====================================

Goal
----
Show how to package reusable behavior:

* ``def`` with positional, default, keyword, ``*args``, and ``**kwargs`` parameters
* recursion
* nested functions and closures
* lambdas
* functions as values passed to ``map()`` and ``filter()``

Run it with::

    ./bin/swalang examples/en/05_functions_and_closures.py
"""

print("--- basic functions ---")


def add(a, b):
    """Return the sum of two values."""
    return a + b


print(f"add(2, 3) = {add(2, 3)}")


# A default parameter is used when the caller omits that argument.
def greet(name, greeting="Hello"):
    return f"{greeting}, {name}!"


print(greet("Amani"))
print(greet("Amani", "Habari"))
print(greet(name="Neema", greeting="Jambo"))

print("\n--- varargs ---")


# ``*args`` collects extra positional arguments into a tuple.
def total(*numbers):
    result = 0
    for number in numbers:
        result = result + number
    return result


print(f"total(1, 2, 3, 4) = {total(1, 2, 3, 4)}")


# ``**kwargs`` collects extra keyword arguments into a dictionary.
def describe(**details):
    for key, value in details.items():
        print(f"{key} = {value}")


describe(name="Amani", role="developer", city="Nairobi")

print("\n--- recursion ---")


def factorial(n):
    # Base case: stop recursing when n reaches zero.
    if n == 0:
        return 1
    # Recursive case: n! = n * (n - 1)!
    return n * factorial(n - 1)


print(f"factorial(5) = {factorial(5)}")
print(f"factorial(10) = {factorial(10)}")

print("\n--- closures ---")


def make_multiplier(factor):
    # ``factor`` is captured by the inner function. This is a closure.
    def multiply(value):
        return value * factor

    return multiply


triple = make_multiplier(3)
ten_times = make_multiplier(10)
print(f"triple(7) = {triple(7)}")
print(f"ten_times(7) = {ten_times(7)}")

print("\n--- lambdas ---")

# A lambda is a small anonymous function. It can be stored in a variable.
square = lambda n: n * n
print(f"square(6) = {square(6)}")

# Lambdas can also be returned or passed around like any other function.
def apply_twice(function, value):
    return function(function(value))


print(f"apply_twice(square, 3) = {apply_twice(square, 3)}")

print("\n--- functions as arguments ---")


def is_even(number):
    return number % 2 == 0


numbers = [1, 2, 3, 4, 5, 6]

# ``map()`` applies a function to every item.
squares = list(map(square, numbers))
print(f"squares = {squares}")

# ``filter()`` keeps only the items for which the function returns true.
evens = list(filter(is_even, numbers))
print(f"evens = {evens}")
