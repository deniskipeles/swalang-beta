"""
01 - Hello, World!
==================

Goal
----
Show the smallest useful Swalang program. This example introduces:

* ``print()`` for writing text to standard output.
* Variables and dynamic typing.
* f-strings for interpolating values into text.
* A basic ``if`` / ``else`` decision.

Run it with::

    ./bin/swalang examples/en/01_hello_world.py

Expected output
---------------
Hello, World!
Hello, Swalang!
...
"""

# The simplest possible statement: write a line of text and move to the next line.
print("Hello, World!")

# Variables do not need type declarations. Swalang infers the type from the value.
name = "Swalang"
version = 1
pi = 3.14159
is_ready = True

# An f-string starts with ``f`` and evaluates the expressions inside ``{...}``.
print(f"Hello, {name}!")
print(f"Version: {version}")
print(f"Pi rounded to two decimals: {pi:.2f}")
print(f"Ready to run? {is_ready}")

# Arithmetic works as expected, and the result can be stored in another variable.
width = 8
height = 5
area = width * height
print(f"A {width} x {height} rectangle has an area of {area}.")

# ``if`` blocks are defined by indentation. No braces or ``then`` keyword are needed.
if area > 30:
    print("That is a large rectangle.")
else:
    print("That is a small rectangle.")

# This line proves that the program reached the end normally.
print("Done: the interpreter executed every statement in this example.")
