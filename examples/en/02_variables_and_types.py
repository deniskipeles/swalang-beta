"""
02 - Variables and Core Data Types
==================================

Goal
----
Tour every built-in value type that a Swalang program can create directly:

* integers, floats, booleans, and ``None``
* strings and bytes
* lists, tuples, dictionaries, and sets
* ``type()`` and ``len()``
* multiple assignment and swapping

Run it with::

    ./bin/swalang examples/en/02_variables_and_types.py
"""

# ---------------------------------------------------------------------------
# 1. Scalar values
# ---------------------------------------------------------------------------

# Integers are whole numbers with no decimal point.
age = 42

# Floats contain a decimal point and are used for fractional values.
price = 19.99

# Booleans are the two logical values ``True`` and ``False``.
is_open = True
is_closed = False

# ``None`` represents the absence of a value. It is similar to ``null``.
middle_name = None

print("--- Scalars ---")
print(f"age        = {age}        type={type(age)}")
print(f"price      = {price}      type={type(price)}")
print(f"is_open    = {is_open}    type={type(is_open)}")
print(f"is_closed  = {is_closed}  type={type(is_closed)}")
print(f"middle_name= {middle_name} type={type(middle_name)}")

# ---------------------------------------------------------------------------
# 2. Text and binary data
# ---------------------------------------------------------------------------

# Strings hold Unicode text. Single and double quotes are both accepted.
greeting = "habari"
single_quoted = 'dunia'

# A bytes literal starts with ``b``. It stores raw bytes, not text.
raw_bytes = b"abc"

print("\n--- Text and bytes ---")
print(f"greeting      = {greeting!r}")
print(f"single_quoted = {single_quoted!r}")
print(f"raw_bytes     = {raw_bytes}  length={len(raw_bytes)}")
print(f"decoded bytes = {raw_bytes.decode()}")

# ---------------------------------------------------------------------------
# 3. Collections
# ---------------------------------------------------------------------------

# A list is ordered and mutable. Use square brackets.
scores = [90, 85, 77]

# A tuple is ordered and immutable. Use parentheses.
point = (3, 4)

# A dictionary maps keys to values. Use curly braces with ``key: value`` pairs.
person = {"name": "Amani", "age": 30, "city": "Nairobi"}

# A set stores unique values and has no guaranteed order.
unique_numbers = {1, 2, 3, 3, 2}

print("\n--- Collections ---")
print(f"scores         = {scores}         type={type(scores)}")
print(f"point          = {point}          type={type(point)}")
print(f"person         = {person}         type={type(person)}")
print(f"unique_numbers = {unique_numbers} type={type(unique_numbers)}")
print(f"list length    = {len(scores)}")
print(f"tuple length   = {len(point)}")
print(f"dict length    = {len(person)}")
print(f"set length     = {len(unique_numbers)}")

# Indexing starts at zero. Negative indexes count from the end.
print(f"scores[0]  = {scores[0]}")
print(f"scores[-1] = {scores[-1]}")
print(f"point[1]   = {point[1]}")
print(f"person['name'] = {person['name']}")

# ---------------------------------------------------------------------------
# 4. Dynamic typing and assignment
# ---------------------------------------------------------------------------

# A variable can hold a different type later. The interpreter follows the value.
value = 10
print(f"\nvalue starts as {value} ({type(value)})")
value = "ten"
print(f"value is now {value!r} ({type(value)})")

# Multiple assignment creates several variables at once.
x, y = 1, 2
print(f"\nbefore swap: x={x}, y={y}")
x, y = y, x
print(f"after swap:  x={x}, y={y}")

# Unpacking works with lists and tuples too.
first, second, third = [10, 20, 30]
print(f"unpacked list: {first}, {second}, {third}")

left, right = (100, 200)
print(f"unpacked tuple: {left}, {right}")

# ``is`` checks identity; it is the clearest way to test for ``None``.
maybe_value = None
print(f"maybe_value is None: {maybe_value is None}")
