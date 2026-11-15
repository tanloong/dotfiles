import asyncio
import ctypes
import json
import os
import queue
import sys
import tempfile
import threading
import time

import edge_tts

sys.stdin.reconfigure(encoding="utf-8")
sys.stdout.reconfigure(encoding="utf-8")

winmm = ctypes.windll.winmm
winmm.mciSendStringW.argtypes = [ctypes.c_wchar_p, ctypes.c_wchar_p, ctypes.c_uint, ctypes.c_void_p]
winmm.mciSendStringW.restype = ctypes.c_int
ALIAS = "ocspk"

gen = 0
gen_lock = threading.Lock()
jobs = queue.Queue()


def emit(**kw):
    sys.stdout.write(json.dumps(kw, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def mci(cmd):
    return winmm.mciSendStringW(cmd, None, 0, None)


def mci_ret(cmd):
    buf = ctypes.create_unicode_buffer(256)
    winmm.mciSendStringW(cmd, buf, 256, None)
    return buf.value


def remove(path):
    try:
        os.remove(path)
    except OSError:
        pass


def player():
    while True:
        voice, rate, text, my_gen = jobs.get()
        emit(event="start")
        tmp = os.path.join(tempfile.gettempdir(), "oc_tts_%d_%d.mp3" % (os.getpid(), my_gen))
        try:
            asyncio.run(edge_tts.Communicate(text, voice, rate=rate).save(tmp))
        except Exception as e:
            emit(event="error", message=str(e))
            continue
        with gen_lock:
            stale = my_gen != gen
        if stale:
            remove(tmp)
            emit(event="done")
            continue
        mci("close " + ALIAS)
        if mci('open "%s" type mpegvideo alias %s' % (tmp, ALIAS)) != 0:
            if mci('open "%s" alias %s' % (tmp, ALIAS)) != 0:
                emit(event="error", message="mci open failed")
                remove(tmp)
                continue
        emit(event="playing")
        mci("play " + ALIAS)
        deadline = time.time() + 5
        seen = False
        while True:
            with gen_lock:
                if my_gen != gen:
                    break
            mode = mci_ret("status " + ALIAS + " mode")
            if mode in ("playing", "seeking"):
                seen = True
            elif seen:
                break
            elif time.time() > deadline:
                break
            time.sleep(0.05)
        mci("stop " + ALIAS)
        mci("close " + ALIAS)
        remove(tmp)
        emit(event="done")


def stop_all():
    global gen
    with gen_lock:
        gen += 1


threading.Thread(target=player, daemon=True).start()
emit(event="ready")

for line in sys.stdin:
    line = line.strip()
    if not line:
        continue
    try:
        req = json.loads(line)
    except ValueError:
        continue
    cmd = req.get("cmd")
    if cmd == "speak":
        with gen_lock:
            jobs.put((req.get("voice", ""), req.get("rate", "+0%"), req.get("text", ""), gen))
    elif cmd == "stop":
        stop_all()
    elif cmd == "quit":
        break
