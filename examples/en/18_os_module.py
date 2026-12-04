"""
18 - The os Module
==================

Goal
----
Use the pure-Swalang ``os`` module for common filesystem tasks:

* environment variables and the current working directory
* path joining, splitting, and absolute paths
* creating and removing a directory and a file
* listing directory contents and walking a tree

The example creates a temporary directory under the current working directory
and removes it before exiting.

Run it with::

    ./bin/swalang examples/en/18_os_module.py
"""

import os

print("--- environment ---")
print(f"current directory: {os.getcwd()}")
print(f"HOME: {os.getenv('HOME', '(not set)')}")

print("\n--- path helpers ---")
joined = os.path.join(os.getcwd(), "demo_dir", "note.txt")
print(f"join:      {joined}")
print(f"dirname:   {os.path.dirname(joined)}")
print(f"basename:  {os.path.basename(joined)}")
print(f"splitext:  {os.path.splitext(joined)}")
print(f"abspath:   {os.path.abspath('note.txt')}")

print("\n--- creating a directory and file ---")

demo_dir = ".swalang_os_demo"

# Avoid failing if a previous run left the directory behind.
if os.path.exists(demo_dir):
    os.remove(os.path.join(demo_dir, "note.txt"))
    os.rmdir(demo_dir)

os.mkdir(demo_dir)
print(f"created: {demo_dir}")

note_path = os.path.join(demo_dir, "note.txt")
handle = open(note_path, "w")
handle.write("Swalang can manage files and directories.\n")
handle.close()
print(f"created: {note_path}")

print("\n--- inspecting the result ---")
print(f"dir exists:  {os.path.exists(demo_dir)}")
print(f"dir is dir:  {os.path.isdir(demo_dir)}")
print(f"file is file:{os.path.isfile(note_path)}")
print(f"file size:   {os.path.getsize(note_path)} bytes")
print(f"listdir:     {os.listdir(demo_dir)}")

print("\n--- walking the directory ---")
for root, dirs, files in os.walk(demo_dir):
    print(f"root:  {root}")
    print(f"dirs:  {dirs}")
    print(f"files: {files}")

print("\n--- cleanup ---")
os.remove(note_path)
os.rmdir(demo_dir)
print("removed the demo directory and file")
