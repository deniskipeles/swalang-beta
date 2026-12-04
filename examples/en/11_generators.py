"""
11 - Generators
===============

Goal
----
Understand lazy iteration with ``yield``:

* a generator function returns a generator object
* execution starts only when the first value is requested
* ``next()`` advances to the next ``yield``
* ``send()`` passes a value back into the generator
* generators work directly in ``for`` loops
* ``list()`` can collect every remaining value

Run it with::

    ./bin/swalang examples/en/11_generators.py
"""

print("--- a simple generator ---")


def countdown(start):
    # A function that contains ``yield`` becomes a generator function.
    current = start
    while current > 0:
        # ``yield`` pauses here and hands ``current`` to the caller.
        received = yield current

        # ``send()`` can replace the next value.
        if received:
            current = received

        current = current - 1


generator = countdown(3)
print(f"next(generator) = {next(generator)}")
print(f"generator.send(5) = {generator.send(5)}")
print(f"next(generator) = {next(generator)}")

print("\n--- iterating a generator with for ---")

for value in countdown(3):
    print(f"countdown value: {value}")

print("\n--- collecting generator output ---")


def squares(limit):
    for number in range(limit):
        yield number * number


print(f"list(squares(5)) = {list(squares(5))}")

print("\n--- an infinite generator with a break ---")


def natural_numbers():
    number = 1
    while True:
        yield number
        number = number + 1


first_five = []
for number in natural_numbers():
    first_five.append(number)
    if len(first_five) == 5:
        break

print(f"first five natural numbers = {first_five}")

print("\n--- a generator with state ---")


def running_total(values):
    total = 0
    for value in values:
        total = total + value
        yield total


print(f"running totals = {list(running_total([10, 20, 30]))}")
