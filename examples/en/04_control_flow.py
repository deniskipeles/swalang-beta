"""
04 - Control Flow
=================

Goal
----
Demonstrate how Swalang chooses between paths and repeats work:

* ``if`` / ``elif`` / ``else``
* ``while`` with ``break`` and ``continue``
* ``for`` over ranges, lists, dictionaries, ``enumerate()``, and ``zip()``
* nested loops

Run it with::

    ./bin/swalang examples/en/04_control_flow.py
"""

print("--- if / elif / else ---")

temperature = 27

# Only the first matching branch runs.
if temperature < 10:
    print("It is cold.")
elif temperature < 25:
    print("It is mild.")
else:
    print("It is warm.")

# Conditions can combine comparisons with boolean operators.
is_weekend = True
if temperature > 20 and is_weekend:
    print("Good weather for a walk.")

print("\n--- while loop ---")

# ``while`` repeats as long as its condition is true.
count = 0
while count < 5:
    print(f"count = {count}")
    count = count + 1

print("\n--- break and continue ---")

number = 0
while number < 10:
    number = number + 1

    # Skip the rest of this iteration when the number is even.
    if number % 2 == 0:
        continue

    # Stop the loop entirely when the number reaches 7.
    if number == 7:
        break

    print(f"odd number before break: {number}")

print("\n--- for over a range ---")

# ``range(stop)`` produces 0, 1, ..., stop-1.
for i in range(4):
    print(f"range(4): {i}")

# ``range(start, stop)`` and ``range(start, stop, step)`` are also supported.
for i in range(2, 10, 2):
    print(f"range(2, 10, 2): {i}")

print("\n--- for over a list ---")

languages = ["Swahili", "English", "Python"]
for language in languages:
    print(f"language: {language}")

print("\n--- for over a dictionary ---")

person = {"name": "Amani", "role": "developer", "city": "Nairobi"}

# Iterating a dictionary yields its keys.
for key in person:
    print(f"{key} -> {person[key]}")

# ``items()`` yields key/value pairs that can be unpacked directly.
for key, value in person.items():
    print(f"item: {key} = {value}")

print("\n--- enumerate and zip ---")

# ``enumerate()`` adds a counter to each item.
for index, language in enumerate(languages, start=1):
    print(f"{index}. {language}")

# ``zip()`` walks two sequences in parallel and stops at the shorter one.
scores = [90, 85, 77]
for language, score in zip(languages, scores):
    print(f"{language}: {score}")

print("\n--- nested loops ---")

# The outer loop runs three times; the inner loop runs twice per outer step.
for row in range(1, 4):
    line = ""
    for column in range(1, 3):
        line = line + f"[{row},{column}]"
    print(line)

print("\nDone with control flow.")
