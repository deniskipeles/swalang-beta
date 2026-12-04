"""
30 - Event Loop with libuv
==========================

Goal
----
Drive timers with the low-level ``uv`` module:

* create a ``uv.Loop``
* create repeating and one-shot ``uv.Timer`` handles
* start timers with callbacks
* run the loop until all active handles stop
* close handles and the loop to release native memory

Requirement
-----------
The libuv shared library must be available.

Run it with::

    ./bin/swalang examples/en/30_libuv_event_loop.py
"""

import uv
import time

print("--- creating the loop ---")
loop = uv.Loop()

counter = 0


def on_interval():
    global counter
    counter = counter + 1
    print(f"interval tick {counter} at {time.time():.3f}")


def on_timeout():
    print("timeout reached; stopping the interval")
    interval_timer.stop()


# A repeating timer fires every 200 ms after an initial 200 ms delay.
interval_timer = uv.Timer(loop)
interval_timer.start(on_interval, 200, 200)

# A one-shot timer fires once after 1000 ms. A repeat value of 0 means "once".
timeout_timer = uv.Timer(loop)
timeout_timer.start(on_timeout, 1000, 0)

print("running the event loop (about one second)")
loop.run()
print("event loop exited")

# Release native resources explicitly.
interval_timer.close()
timeout_timer.close()
loop.close()
print("closed timers and loop")
