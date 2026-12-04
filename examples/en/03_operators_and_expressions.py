"""
03 - Operators and Expressions
==============================

Goal
----
Show the operator families that Swalang supports:

* arithmetic and precedence
* true division, floor division, modulo, and exponentiation
* comparisons and boolean logic
* bitwise operations
* the conditional expression (``a if condition else b``)
* membership and identity tests
* repetition of strings and lists

Run it with::

    ./bin/swalang examples/en/03_operators_and_expressions.py
"""

print("--- Arithmetic ---")

a = 17
b = 5

# ``+``, ``-``, ``*`` and ``/`` behave like ordinary arithmetic.
# ``/`` always produces a float, even when the result is whole.
print(f"a + b  = {a + b}")
print(f"a - b  = {a - b}")
print(f"a * b  = {a * b}")
print(f"a / b  = {a / b}")

# ``//`` is floor division: it discards the fractional part.
print(f"a // b = {a // b}")

# ``%`` is the remainder after floor division.
print(f"a % b  = {a % b}")

# ``**`` raises the left operand to the power of the right operand.
print(f"a ** 2 = {a ** 2}")

# Parentheses override the usual precedence: multiplication before addition.
print(f"2 + 3 * 4   = {2 + 3 * 4}")
print(f"(2 + 3) * 4 = {(2 + 3) * 4}")

print("\n--- augmented assignment ---")

# ``+=`` and ``-=`` update a variable in place. The same syntax works for
# strings and lists.
counter = 10
counter += 5
print(f"after += 5: {counter}")

counter -= 3
print(f"after -= 3: {counter}")

text = "habari"
text += " dunia"
print(f"after += text: {text}")

items = [1, 2]
items += [3]
print(f"after += list: {items}")

print("\n--- Comparisons ---")

# Comparisons produce a boolean value.
print(f"a > b   : {a > b}")
print(f"a < b   : {a < b}")
print(f"a >= 17 : {a >= 17}")
print(f"a <= 17 : {a <= 17}")
print(f"a == 17 : {a == 17}")
print(f"a != 17 : {a != 17}")

print("\n--- Boolean logic ---")

# ``and`` requires both sides to be true; ``or`` requires at least one.
# ``not`` flips the truth value.
print(f"True and False : {True and False}")
print(f"True or False  : {True or False}")
print(f"not True       : {not True}")
print(f"not False      : {not False}")

print("\n--- Bitwise operations ---")

# These work on the binary representation of integers.
print(f"1 << 3 = {1 << 3}")   # shift left
print(f"8 >> 1 = {8 >> 1}")   # shift right
print(f"5 & 3  = {5 & 3}")    # bitwise AND
print(f"5 | 2  = {5 | 2}")    # bitwise OR
print(f"5 ^ 1  = {5 ^ 1}")    # bitwise XOR
print(f"~5     = {~5}")       # bitwise NOT

print("\n--- Conditional expression ---")

score = 82

# This is a one-line if/else. It evaluates to one of two values.
result = "pass" if score >= 60 else "fail"
print(f"score={score} -> {result}")

# The expression can be used directly inside another expression.
print(f"bonus = {10 if score > 80 else 0}")

print("\n--- Membership and identity ---")

numbers = [1, 2, 3, 4]
name = "Swalang"

print(f"3 in numbers      : {3 in numbers}")
print(f"9 not in numbers  : {9 not in numbers}")
print(f"'lang' in name    : {'lang' in name}")
print(f"'java' in name    : {'java' in name}")

empty = None
print(f"empty is None     : {empty is None}")
print(f"empty is not None : {empty is not None}")

print("\n--- Repetition ---")

# ``*`` repeats a string or list a given number of times.
print("ha" * 3)
print([0] * 4)
