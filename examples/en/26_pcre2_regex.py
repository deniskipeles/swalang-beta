"""
26 - Regular Expressions with PCRE2
===================================

Goal
----
Use the PCRE2-backed ``pcre2`` module:

* ``search`` to find a pattern anywhere in a string
* ``match`` to require a match at the start
* ``findall`` to collect every match
* ``sub`` to replace matches
* ``split`` to split on a pattern
* flags such as ``pcre2.I`` for case-insensitive matching

Requirement
-----------
The PCRE2 shared library must be available.

Run it with::

    ./bin/swalang examples/en/26_pcre2_regex.py
"""

import pcre2

text = "The quick brown fox jumps over 123 lazy dogs at 4:56 PM."

print("--- search ---")
match = pcre2.search("brown (\\w+)", text)
print(f"match: {match}")
print(f"group 0: {match.group(0)}")
print(f"group 1: {match.group(1)}")
print(f"span:    {match.span()}")

print("\n--- match at the start ---")
start_match = pcre2.match("The quick", text)
print(f"match('The quick'): {start_match}")

no_start_match = pcre2.match("brown", text)
print(f"match('brown'): {no_start_match}")

print("\n--- findall ---")
numbers = pcre2.findall("(\\d+)", text)
print(f"numbers: {numbers}")

print("\n--- substitution ---")
redacted = pcre2.sub("\\d+", "[NUMBER]", text)
print(f"redacted: {redacted}")

print("\n--- split ---")
sentence = "apple,  banana; cherry | dates"
fruits = pcre2.split("[,;|]\\s*", sentence)
print(f"fruits: {fruits}")

print("\n--- flags ---")
case_insensitive = pcre2.search("world", "hello WORLD", pcre2.I)
print(f"case-insensitive search: {case_insensitive}")

print("\npcre2 example complete.")
