"""
06 - Collections in Practice
============================

Goal
----
Work with the four core collection types:

* lists: ordered, mutable sequences
* tuples: ordered, immutable sequences
* dictionaries: key/value mappings
* sets: unique, unordered values

The example also covers slicing, unpacking, comprehensions, and the most useful
collection built-ins (``len``, ``sum``, ``min``, ``max``, ``sorted``, ``reversed``).

Run it with::

    ./bin/swalang examples/en/06_collections.py
"""

print("--- empty collections ---")

# Empty literals are useful starting points. ``set()`` is the only way to write
# an empty set, because ``{}`` is an empty dictionary.
empty_list = []
empty_tuple = ()
empty_dict = {}
empty_set = set()

print(f"empty list:  {empty_list}  type={type(empty_list)}")
print(f"empty tuple: {empty_tuple} type={type(empty_tuple)}")
print(f"empty dict:  {empty_dict}  type={type(empty_dict)}")
print(f"empty set:   {empty_set}   type={type(empty_set)}")

print("--- lists ---")

fruits = ["apple", "banana", "cherry"]
print(f"start: {fruits}")

# ``append`` adds one item to the end.
fruits.append("date")
print(f"after append: {fruits}")

# ``extend`` adds every item from another iterable.
fruits.extend(["elderberry", "fig"])
print(f"after extend: {fruits}")

# ``insert`` puts an item at a specific index.
fruits.insert(0, "avocado")
print(f"after insert: {fruits}")

# ``pop`` removes and returns the last item.
last = fruits.pop()
print(f"popped: {last}; remaining: {fruits}")

# ``remove`` deletes the first matching value.
fruits.remove("banana")
print(f"after remove: {fruits}")

# ``index`` finds a position and ``count`` counts occurrences.
print(f"index of cherry: {fruits.index('cherry')}")
print(f"count of apple: {fruits.count('apple')}")

# Slicing copies part of the list. The end index is exclusive.
numbers = [0, 1, 2, 3, 4, 5]
print(f"numbers[1:4]  = {numbers[1:4]}")
print(f"numbers[:3]   = {numbers[:3]}")
print(f"numbers[3:]   = {numbers[3:]}")
print(f"numbers[::2]  = {numbers[::2]}")
print(f"numbers[::-1] = {numbers[::-1]}")

print("\n--- tuples ---")

# A tuple groups values that should not change.
point = (3, 4)
print(f"point = {point}")

# Tuple unpacking assigns each element to its own variable.
x, y = point
print(f"x={x}, y={y}")

# Slicing returns a new tuple.
print(f"point[0:2] = {point[0:2]}")

print("\n--- dictionaries ---")

person = {"name": "Amani", "role": "developer", "city": "Nairobi"}
print(f"person = {person}")

# ``get`` returns a default instead of raising when a key is missing.
print(f"name: {person.get('name')}")
print(f"age:  {person.get('age', 'not provided')}")

# ``keys``, ``values``, and ``items`` expose the contents.
print(f"keys:   {list(person.keys())}")
print(f"values: {list(person.values())}")
print(f"items:  {list(person.items())}")

# ``update`` merges another dictionary into this one.
person.update({"age": 30, "country": "Kenya"})
print(f"after update: {person}")

# Membership tests check keys, not values.
print(f"'name' in person: {'name' in person}")
print(f"'salary' in person: {'salary' in person}")

print("\n--- sets ---")

# Sets automatically remove duplicates.
letters = {"a", "b", "a", "c"}
print(f"letters = {letters}")

letters.add("d")
letters.discard("b")
print(f"after add/discard: {letters}")

other = {"c", "d", "e"}
print(f"union:        {letters.union(other)}")
print(f"intersection: {letters.intersection(other)}")
print(f"difference:   {letters.difference(other)}")

print("\n--- comprehensions ---")

# A list comprehension builds a list from a loop in one expression.
squares = [n * n for n in range(6)]
print(f"squares = {squares}")

# A set comprehension builds a set and removes duplicates automatically.
remainders = {n % 3 for n in range(10)}
print(f"remainders = {remainders}")

print("\n--- collection built-ins ---")

values = [7, 2, 9, 4]
print(f"len     = {len(values)}")
print(f"sum     = {sum(values)}")
print(f"min     = {min(values)}")
print(f"max     = {max(values)}")
print(f"sorted  = {sorted(values)}")
print(f"reversed= {list(reversed(values))}")
print(f"enumerate = {list(enumerate(['a', 'b']))}")
print(f"zip       = {list(zip([1, 2], ['x', 'y']))}")
