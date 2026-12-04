"""
Support module for ``13_modules_and_imports.py``.

A module is simply a ``.py`` file. Any top-level assignment or function
definition becomes part of the module's public surface unless it starts with an
underscore.
"""

# A module-level constant. Import it with ``from import_helpers import VALUE``.
VALUE = 42


def double(number):
    # Modules can export functions just like any other object.
    return number * 2


def greet(name):
    return f"Hello, {name}!"


# This guard prevents the demo block from running when the module is imported.
if __name__ == "__main__":
    print("import_helpers.py was executed directly.")
else:
    print("import_helpers.py was imported by another module.")
