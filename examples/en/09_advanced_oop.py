"""
09 - Advanced Object-Oriented Programming
=========================================

Goal
----
Show Swalang's Python-style object model beyond the basics:

* operator overloading with dunder methods
* ``__len__`` and ``__getitem__``
* callable instances with ``__call__``
* ``@staticmethod``, ``@classmethod``, and ``@property``
* multiple inheritance and the method resolution order (MRO)

Run it with::

    ./bin/swalang examples/en/09_advanced_oop.py
"""

print("--- operator overloading ---")


class Vector:
    def __init__(self, x, y):
        self.x = x
        self.y = y

    def __str__(self):
        return f"Vector({self.x}, {self.y})"

    def __add__(self, other):
        # ``a + b`` calls ``a.__add__(b)``.
        return Vector(self.x + other.x, self.y + other.y)

    def __eq__(self, other):
        # ``a == b`` calls ``a.__eq__(b)``.
        return self.x == other.x and self.y == other.y

    def __len__(self):
        # ``len(vector)`` calls ``vector.__len__()``.
        return 2

    def __getitem__(self, index):
        # ``vector[0]`` and ``vector[1]`` call ``__getitem__``.
        if index == 0:
            return self.x
        if index == 1:
            return self.y
        raise IndexError("Vector only has indexes 0 and 1")

    def __call__(self, scale):
        # ``vector(3)`` calls ``vector.__call__(3)``.
        return Vector(self.x * scale, self.y * scale)


a = Vector(1, 2)
b = Vector(3, 4)

print(f"a = {a}")
print(f"b = {b}")
print(f"a + b = {a + b}")
print(f"a == Vector(1, 2): {a == Vector(1, 2)}")
print(f"len(a) = {len(a)}")
print(f"a[0] = {a[0]}, a[1] = {a[1]}")
print(f"a(10) = {a(10)}")

print("\n--- static, class, and property methods ---")


class Temperature:
    # ``unit`` is a class variable. It is read through ``cls`` below.
    unit = "Celsius"

    def __init__(self, degrees):
        self._degrees = degrees

    @staticmethod
    def freezing_point():
        # A static method does not receive ``self`` or ``cls``.
        return 0

    @classmethod
    def from_fahrenheit(cls, degrees_f):
        # A class method receives the class itself as ``cls``.
        celsius = (degrees_f - 32) * 5 / 9
        return cls(celsius)

    @property
    def degrees(self):
        # A property is read like an attribute, without parentheses.
        return self._degrees

    def __str__(self):
        return f"{self._degrees:.1f} degrees {Temperature.unit}"


print(f"freezing point: {Temperature.freezing_point()}")
boiling = Temperature.from_fahrenheit(212)
print(f"212 F -> {boiling}")
print(f"boiling.degrees = {boiling.degrees:.1f}")

print("\n--- multiple inheritance and MRO ---")


class A:
    def who(self):
        return "A"


class B(A):
    def who(self):
        return "B" + super().who()


class C(A):
    def who(self):
        return "C" + super().who()


class D(B, C):
    def who(self):
        # The MRO is D -> B -> C -> A, so this produces "DBCA".
        return "D" + super().who()


print(f"D().who() = {D().who()}")
print("The MRO lets each class cooperate through super().")
