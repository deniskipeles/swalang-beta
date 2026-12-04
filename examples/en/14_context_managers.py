"""
14 - Context Managers
=====================

Goal
----
Use ``with`` to guarantee cleanup:

* ``with open(...)`` closes files automatically
* a custom class can implement ``__enter__`` and ``__exit__``
* ``__enter__`` returns the value bound by ``as``
* ``__exit__`` receives exception details and decides whether to suppress them

Run it with::

    ./bin/swalang examples/en/14_context_managers.py
"""

import os

path = ".swalang_context_demo.txt"

print("--- using with for file cleanup ---")

# The file is closed automatically when the block exits, even if an error occurs.
with open(path, "w") as handle:
    handle.write("Context managers make cleanup predictable.\n")

with open(path, "r") as handle:
    # ``handle`` is only in scope inside the block, so print here.
    print(f"file contents: {handle.read().strip()!r}")

print("\n--- a custom context manager ---")


class ManagedResource:
    def __init__(self, name):
        self.name = name
        self.closed = False

    def __enter__(self):
        # Whatever this returns is assigned by ``as``.
        print(f"opening {self.name}")
        return self

    def __exit__(self, exc_type, exc_value, traceback):
        # ``__exit__`` is called on normal exit and on exceptions.
        self.closed = True
        print(f"closing {self.name}")

        # Returning False lets exceptions propagate. Returning True would
        # suppress them, which is rarely what you want for cleanup code.
        return False


# Create the object first so it remains accessible after the block.
resource = ManagedResource("database connection")

with resource as active:
    print(f"using {active.name}")
    print(f"closed inside block: {resource.closed}")

print(f"closed after block: {resource.closed}")

# Remove the demo file so the example leaves no artifacts behind.
os.remove(path)
print("\ncleaned up the demo file")
