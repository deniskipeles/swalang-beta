"""
13 - Modules and Imports
========================

Goal
----
Learn how to split a program across files and reuse standard modules:

* ``import module``
* ``from module import name``
* aliasing with ``as``
* the ``if __name__ == "__main__"`` guard
* importing a pure-Swalang standard module such as ``os``

The support module ``import_helpers.py`` lives next to this file. The interpreter
adds the running script's directory to the module search path.

Run it with::

    ./bin/swalang examples/en/13_modules_and_imports.py
"""

# Import the whole module. Access members with ``module.member``.
import import_helpers

# Import specific names. ``as`` gives them local aliases.
from import_helpers import double, VALUE
from import_helpers import greet as welcome

# Standard-library modules use the same syntax.
import os

print("--- module members ---")
print(f"import_helpers.VALUE = {import_helpers.VALUE}")
print(f"import_helpers.double(21) = {import_helpers.double(21)}")
print(f"import_helpers.greet('Amani') = {import_helpers.greet('Amani')}")

print("\n--- imported names ---")
print(f"VALUE = {VALUE}")
print(f"double(21) = {double(21)}")
print(f"welcome('Neema') = {welcome('Neema')}")

print("\n--- standard module ---")
print(f"os.getcwd() = {os.getcwd()}")
print(f"os.path.basename('/tmp/example.txt') = {os.path.basename('/tmp/example.txt')}")

# This block runs only when this file is the program entry point.
if __name__ == "__main__":
    print("\n__name__ is '__main__': this file was executed directly.")
else:
    print("\nThis file was imported by another module.")
