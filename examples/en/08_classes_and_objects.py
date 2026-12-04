"""
08 - Classes and Objects
========================

Goal
----
Introduce object-oriented programming in Swalang:

* defining a class with ``class``
* constructors with ``__init__``
* instance attributes and methods
* inheritance and ``super()``
* overriding methods
* ``__str__`` for readable printing
* class variables and ``isinstance()``

Run it with::

    ./bin/swalang examples/en/08_classes_and_objects.py
"""

print("--- a basic class ---")


class Animal:
    # A class variable is shared by the class and its instances.
    kingdom = "Animalia"

    def __init__(self, name):
        # ``self`` is the instance. Attributes are created by assignment.
        self.name = name

    def speak(self):
        return "..."

    def describe(self):
        # Methods can call other methods through ``self``.
        return f"{self.name}: {self.speak()}"

    def __str__(self):
        # ``__str__`` controls what ``print(instance)`` shows.
        return f"Animal({self.name})"


animal = Animal("Generic")
print(animal)
print(animal.describe())
print(f"kingdom: {animal.kingdom}")

print("\n--- inheritance ---")


class Dog(Animal):
    def __init__(self, name, breed):
        # ``super().__init__`` runs the parent constructor.
        super().__init__(name)
        self.breed = breed

    def speak(self):
        # This overrides ``Animal.speak``.
        return "Woof!"

    def describe(self):
        # ``super().describe()`` reuses the parent method.
        return super().describe() + f" ({self.breed})"


class LoudDog(Dog):
    def speak(self):
        # ``super().speak()`` calls the immediate parent implementation.
        return super().speak().upper()


dog = Dog("Rex", "Labrador")
loud = LoudDog("Bolt", "Husky")

print(dog)
print(dog.describe())
print(loud.describe())
print(f"dog is Animal: {isinstance(dog, Animal)}")
print(f"dog is Dog:    {isinstance(dog, Dog)}")
print(f"animal is Dog: {isinstance(animal, Dog)}")

print("\n--- instances keep independent state ---")

first = Animal("First")
second = Animal("Second")
first.name = "Renamed First"
print(f"first.name  = {first.name}")
print(f"second.name = {second.name}")
