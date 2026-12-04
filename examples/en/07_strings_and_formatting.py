"""
07 - Strings, Bytes, and Formatting
===================================

Goal
----
Explore Swalang's text and binary data support:

* normal, raw, and multiline string literals
* escaping special characters
* concatenation, repetition, indexing, slicing, and membership
* common string methods
* f-strings and format specifiers
* bytes literals and conversion between text and bytes

Run it with::

    ./bin/swalang examples/en/07_strings_and_formatting.py
"""

print("--- literals and escapes ---")

# Single and double quotes are interchangeable.
single = 'Swahili'
double = "Swahili"
print(f"single={single!r}, double={double!r}")

# Backslash escapes insert characters that would otherwise be hard to type.
print("line one\nline two")
print("tab\tseparated")
print("a quote: \"inside\" text")

# A raw string treats backslashes literally.
print(r"raw string: \n is not a newline")

# Triple quotes create multiline strings.
paragraph = """Swalang is a Python-like language.
It uses indentation for blocks.
It supports Swahili keywords in sw mode."""
print(paragraph)

print("\n--- basic operations ---")

greeting = "habari"
world = "dunia"

# ``+`` concatenates strings.
print(greeting + " " + world)

# ``*`` repeats a string.
print("=" * 20)

# Indexing and slicing work like lists.
print(f"greeting[0]   = {greeting[0]}")
print(f"greeting[-1]  = {greeting[-1]}")
print(f"greeting[1:4] = {greeting[1:4]}")
print(f"greeting[::-1]= {greeting[::-1]}")

# Membership checks for a substring.
print(f"'ari' in greeting: {'ari' in greeting}")

print("\n--- string methods ---")

text = "  Hello, Swalang!  "

# ``strip`` removes whitespace from both ends.
print(f"strip:    {text.strip()!r}")
# ``upper`` and ``lower`` change case.
print(f"upper:    {text.upper()!r}")
print(f"lower:    {text.lower()!r}")
# ``replace`` returns a new string.
print(f"replace:  {text.replace('Swalang', 'World')!r}")
# ``split`` returns a list of pieces.
print(f"split:    {text.strip().split(', ')}")
# ``join`` combines a list into one string.
print(f"join:     {'-'.join(['a', 'b', 'c'])}")
# ``startswith`` and ``endswith`` test prefixes and suffixes.
print(f"startswith: {text.strip().startswith('Hello')}")
print(f"endswith:   {text.strip().endswith('!')}")
# ``find`` returns the index of the first match, or -1.
print(f"find:       {text.find('Swalang')}")

print("\n--- f-strings and format specs ---")

name = "Amani"
score = 92
ratio = 0.875

print(f"name={name}, score={score}")
print(f"padded score: {score:04d}")
print(f"ratio as percent: {ratio * 100:.1f}%")
print(f"255 in hex: {255:x}")
print(f"expression inside braces: {score + 8}")

# A triple-quoted f-string can span multiple lines.
multi = f"""Hello, {name}.
Your score is {score}."""
print(multi)

print("\n--- bytes ---")

# A bytes literal stores raw bytes rather than text.
raw = b"hello"
print(f"raw bytes: {raw}")
print(f"length: {len(raw)}")
print(f"first byte: {raw[0]}")

# ``decode`` turns bytes into text; ``encode`` turns text into bytes.
print(f"decoded: {raw.decode()}")
print(f"encoded: {'hello'.encode()}")
