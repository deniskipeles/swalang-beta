leta uv

ainisha Future:
    fafanua __anza__(nafsi):
        nafsi.done = Uongo
        nafsi.result = Tupu
        nafsi.error = Tupu
        nafsi._callbacks = []

    fafanua set_result(nafsi, result):
        ikiwa nafsi.done:
            rudisha Tupu
        nafsi.result = result
        nafsi.done = Kweli
        kwa cb katika nafsi._callbacks:
            cb(nafsi)

    fafanua set_exception(nafsi, error):
        ikiwa nafsi.done:
            rudisha Tupu
        nafsi.error = error
        nafsi.done = Kweli
        kwa cb katika nafsi._callbacks:
            cb(nafsi)

    fafanua add_done_callback(nafsi, cb):
        ikiwa nafsi.done:
            cb(nafsi)
        ingine:
            nafsi._callbacks.append(cb)

    fafanua __subiri__(nafsi):
        # A future yields itself to the task manager, pausing the coroutine
        zalisha nafsi
        ikiwa nafsi.error ni sio Tupu:
            ibua nafsi.error
        rudisha nafsi.result

ainisha Task(Future):
    fafanua __anza__(nafsi, coro, loop):
        nafsi.done = Uongo
        nafsi.result = Tupu
        nafsi.error = Tupu
        nafsi._callbacks = []
        
        nafsi.coro = coro
        nafsi.loop = loop
        # Start executing the coroutine immediately
        nafsi._step(Tupu)

    fafanua _step(nafsi, value):
        jaribu:
            result = nafsi.coro.send(value)
            
            # If it yielded a Future, wait for it
            ikiwa ina_sifa(result, "add_done_callback"):
                result.add_done_callback(nafsi._wakeup)
            # If it yielded another Coroutine, wrap it in a Task and wait
            ikiwaingine ina_sifa(result, "send"):
                t = Task(result, nafsi.loop)
                t.add_done_callback(nafsi._wakeup)
            ingine:
                # If it yielded a plain value, just re-step immediately
                nafsi._step(result)
                
        isipokuwa StopIteration kama e:
            # FIX: In Swalang, the return value of a generator 
            # is stored in the 'value' attribute of the StopIteration error instance.
            val = Tupu
            jaribu:
                val = e.value
            isipokuwa Exception:
                pita
            nafsi.set_result(val)
        isipokuwa Exception kama e:
            nafsi.set_exception(e)

    fafanua _wakeup(nafsi, future):
        # When the awaited future finishes, wake up the coroutine with the result
        ikiwa future.error ni sio Tupu:
            nafsi._step(future.error)
        ingine:
            nafsi._step(future.result)


_loop = Tupu

fafanua get_event_loop():
    kote _loop
    ikiwa _loop ni Tupu:
        _loop = uv.Loop()
    rudisha _loop

fafanua sleep(delay):
    fut = Future()
    loop = get_event_loop()
    timer = uv.Timer(loop)
    
    fafanua on_timeout():
        timer.stop()
        timer.close()
        fut.set_result(Tupu)
        
    # Start the native libuv timer
    timer.start(on_timeout, nambakamili(delay * 1000), 0)
    rudisha fut

fafanua create_task(coro):
    loop = get_event_loop()
    rudisha Task(coro, loop)

fafanua gather(*coros):
    fut = Future()
    loop = get_event_loop()
    
    results = []
    kwa i katika pengo(urefu(coros)):
        results.append(Tupu)
        
    state = [urefu(coros)] # Mutable list trick to keep state in closures

    ikiwa state[0] == 0:
        fut.set_result(results)
        rudisha fut

    fafanua make_done_callback(i):
        fafanua cb(task):
            ikiwa task.error ni sio Tupu:
                fut.set_exception(task.error)
            ingine:
                results[i] = task.result
                state[0] = state[0] - 1
                ikiwa state[0] == 0:
                    fut.set_result(results)
        rudisha cb

    kwa i katika pengo(urefu(coros)):
        item = coros[i]
        ikiwa ina_sifa(item, "add_done_callback"):
            item.add_done_callback(make_done_callback(i))
        ingine:
            t = Task(item, loop)
            t.add_done_callback(make_done_callback(i))

    rudisha fut

fafanua run(coro):
    loop = get_event_loop()
    task = Task(coro, loop)
    
    # Start the libuv event loop. It blocks until all tasks/timers finish!
    loop.run()
    
    kote _loop
    _loop.close()
    _loop = Tupu
    
    ikiwa task.error ni sio Tupu:
        ibua task.error
    rudisha task.result
