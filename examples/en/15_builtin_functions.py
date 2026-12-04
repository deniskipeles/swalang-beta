"""
15 - Built-in Functions Tour
============================

Goal
----
Get a quick reference for the built-ins used most often in everyday Swalang
code:

* conversions: ``int``, ``float``, ``str``, ``bool``
* inspection: ``type``, ``isinstance``, ``hasattr``, ``getattr``, ``setattr``
* numbers: ``abs``, ``round``, ``min``, ``max``, ``sum``, ``pow``, ``divmod``
* sequences: ``len``, ``range``, ``sorted``, ``reversed``, ``enumerate``, ``zip``
* functional helpers: ``map``, ``filter``, ``all``, ``any``
* character and base helpers: ``chr``, ``ord``, ``bin``, ``hex``, ``oct``

Run it with::

    ./bin/swalang examples/en/15_builtin_functions.py
"""

print("--- conversions ---")
print(f"int('42')   = {int('42')}")
print(f"float('2.5')= {float('2.5')}")
print(f"str(123)    = {str(123)!r}")
print(f"bool(0)     = {bool(0)}")
print(f"bool(1)     = {bool(1)}")

print("\n--- inspection ---")


class Sample:
    answer = 42


sample = Sample()
print(f"type(sample) = {type(sample)}")
print(f"isinstance(sample, Sample) = {isinstance(sample, Sample)}")
print(f"hasattr(sample, 'answer') = {hasattr(sample, 'answer')}")
print(f"getattr(sample, 'answer') = {getattr(sample, 'answer')}")
setattr(sample, "extra", "added")
print(f"sample.extra = {sample.extra!r}")

print("\n--- numeric helpers ---")
print(f"abs(-17)      = {abs(-17)}")
print(f"round(3.567, 2) = {round(3.567, 2)}")
print(f"min([3, 1, 4]) = {min([3, 1, 4])}")
print(f"max([3, 1, 4]) = {max([3, 1, 4])}")
print(f"sum([3, 1, 4]) = {sum([3, 1, 4])}")
print(f"pow(2, 5)     = {pow(2, 5)}")
print(f"divmod(17, 5) = {divmod(17, 5)}")

print("\n--- sequence helpers ---")
print(f"len([1, 2, 3]) = {len([1, 2, 3])}")
print(f"range(4)       = {list(range(4))}")
print(f"sorted([3,1,2])= {sorted([3, 1, 2])}")
print(f"reversed       = {list(reversed([1, 2, 3]))}")
print(f"enumerate      = {list(enumerate(['a', 'b'], start=1))}")
print(f"zip            = {list(zip([1, 2], ['x', 'y']))}")

print("\n--- functional helpers ---")


def square(number):
    return number * number


def is_odd(number):
    return number % 2 == 1


print(f"map(square, ...)   = {list(map(square, [1, 2, 3]))}")
print(f"filter(is_odd, ...)= {list(filter(is_odd, [1, 2, 3, 4]))}")
print(f"all([True, True])  = {all([True, True])}")
print(f"any([False, True]) = {any([False, True])}")

print("\n--- character and base helpers ---")
print(f"chr(65)   = {chr(65)!r}")
print(f"ord('A')  = {ord('A')}")
print(f"bin(10)   = {bin(10)}")
print(f"hex(255)  = {hex(255)}")
print(f"oct(8)    = {oct(8)}")
print(f"repr('x') = {repr('x')}")
