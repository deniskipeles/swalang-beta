"""
16 - File Input and Output
==========================

Goal
----
Read and write text files with the built-in ``open`` function:

* ``open(path, mode)`` with ``r``, ``w``, and ``a``
* ``write`` and ``close``
* ``read`` and ``readline``
* the ``with`` statement for automatic closing
* ``os.path`` helpers for checking and measuring files

Run it with::

    ./bin/swalang examples/en/16_file_io.py
"""

import os

path = ".swalang_file_io_demo.txt"

print("--- writing a file ---")

# Mode "w" creates the file or truncates it if it already exists.
handle = open(path, "w")
handle.write("first line\n")
handle.write("second line\n")
handle.close()
print(f"wrote two lines to {path}")

print("\n--- reading the whole file ---")

# Always close files. The ``with`` form in the next section is even safer.
handle = open(path, "r")
content = handle.read()
handle.close()
print(f"content:\n{content}")

print("--- appending to a file ---")

# Mode "a" adds to the end without truncating existing data.
handle = open(path, "a")
handle.write("third line\n")
handle.close()
print("appended a third line")

print("\n--- reading line by line ---")

with open(path, "r") as handle:
    # ``readline`` returns one line at a time, including the newline.
    print(f"first line:  {handle.readline().strip()!r}")
    print(f"second line: {handle.readline().strip()!r}")

print("\n--- path helpers ---")
print(f"exists: {os.path.exists(path)}")
print(f"is file: {os.path.isfile(path)}")
print(f"size: {os.path.getsize(path)} bytes")

# Clean up so the example leaves no files behind.
os.remove(path)
print("\nremoved the demo file")
