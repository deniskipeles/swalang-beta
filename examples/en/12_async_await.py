"""
12 - Async / Await
==================

Goal
----
Show cooperative concurrency with Swalang's asyncio-compatible runtime:

* ``async def`` declares a coroutine
* ``await`` pauses until another coroutine finishes
* ``asyncio.sleep()`` yields control instead of blocking the thread
* ``asyncio.gather()`` runs several coroutines concurrently
* ``asyncio.run()`` starts the event loop

Requirement
-----------
This example needs the libuv shared library used by the asyncio runtime.

Run it with::

    ./bin/swalang examples/en/12_async_await.py
"""

import asyncio as aio
import time

print("--- starting async demo ---")


async def work(name, delay):
    # ``async def`` creates a coroutine function.
    print(f"{name}: starting (will sleep {delay}s)")
    await aio.sleep(delay)
    print(f"{name}: finished")
    return f"{name}-result"


async def main_program():
    start = time.time()

    # ``gather`` starts all coroutines together and waits for all of them.
    # The total time is close to the longest delay, not the sum of delays.
    results = await aio.gather(
        work("A", 0.20),
        work("B", 0.10),
        work("C", 0.15),
    )

    elapsed = time.time() - start
    print(f"results: {results}")
    print(f"elapsed: {elapsed:.2f}s")


# ``run`` drives the event loop until ``main_program`` completes.
aio.run(main_program())

print("--- async demo complete ---")
