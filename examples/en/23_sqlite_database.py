"""
23 - SQLite Database
====================

Goal
----
Use the DB-API 2.0 compatible ``sqlite`` module:

* open a database with ``sqlite.connect(path)``
* create a table with ``cursor.execute``
* insert rows with parameter binding (``?`` placeholders)
* query with ``fetchone`` and ``fetchall``
* read ``lastrowid``
* close the connection and clean up the file

Parameter binding is important: it keeps values separate from SQL text and
prevents SQL injection.

Requirement
-----------
The SQLite shared library must be available.

Run it with::

    ./bin/swalang examples/en/23_sqlite_database.py
"""

import sqlite
import os

db_path = ".swalang_sqlite_demo.db"

# Start from a clean database so the example is repeatable.
if os.path.exists(db_path):
    os.remove(db_path)

print("--- connecting ---")
connection = sqlite.connect(db_path)
cursor = connection.cursor()
print(f"opened {db_path}")

print("\n--- creating a table ---")
cursor.execute(
    "CREATE TABLE users (id INTEGER PRIMARY KEY, name TEXT NOT NULL, score INTEGER NOT NULL)"
)
connection.commit()
print("created table users")

print("\n--- inserting rows ---")
cursor.execute(
    "INSERT INTO users (name, score) VALUES (?, ?)",
    ("Amani", 95),
)
cursor.execute(
    "INSERT INTO users (name, score) VALUES (?, ?)",
    ("Neema", 88),
)
cursor.execute(
    "INSERT INTO users (name, score) VALUES (?, ?)",
    ("Zawadi", 91),
)
connection.commit()
print(f"inserted three rows; last row id = {cursor.lastrowid}")

print("\n--- querying ---")
cursor.execute("SELECT id, name, score FROM users ORDER BY score DESC")

first = cursor.fetchone()
print(f"top scorer: {first}")

remaining = cursor.fetchall()
print(f"remaining:  {remaining}")

print("\n--- parameterized filter ---")
cursor.execute(
    "SELECT name FROM users WHERE score >= ?",
    (90,),
)
high_scorers = cursor.fetchall()
print(f"score >= 90: {high_scorers}")

print("\n--- cleanup ---")
connection.close()
os.remove(db_path)
print("closed the connection and removed the database file")
