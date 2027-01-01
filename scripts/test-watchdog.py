#!/usr/bin/env python3
"""Test the exact embedded watchdog against a mock pmset; never changes macOS."""
import os, pathlib, shlex, subprocess, tempfile, time
source = pathlib.Path("Sources/main.swift").read_text()
script = source.split('static let watchdog = #"""', 1)[1].split('"""#', 1)[0]
pid = os.getpid()
with tempfile.TemporaryDirectory() as tmp:
    root = pathlib.Path(tmp)
    mock = root / "pmset"
    state = root / "state"
    battery = root / "battery"
    marker = root / "marker"
    mock.write_text("#!/bin/bash\ncase \"$*\" in\n'-g') printf 'SleepDisabled %s\\n' \"$(cat " + shlex.quote(str(state)) + ")\";;\n'-g batt') cat " + shlex.quote(str(battery)) + ";;\n'-a disablesleep 1') echo 1 > " + shlex.quote(str(state)) + ";;\n'-a disablesleep 0') echo 0 > " + shlex.quote(str(state)) + ";;\n*) exit 3;;\nesac\n")
    mock.chmod(0o700)
    script = script.replace("/usr/bin/pmset", shlex.quote(str(mock))).replace("/bin/kill -0", "kill -0")
    def wait_for(value):
        limit = time.monotonic() + 4
        while time.monotonic() < limit:
            if state.read_text().strip() == value: return
            time.sleep(.05)
        raise AssertionError(f"Expected {value}, got {state.read_text()}")
    def start(deadline=0, ac_only=0, initial="0", power="AC Power", percent=89):
        state.write_text(initial)
        battery.write_text(f"Now drawing from '{power}'\n -InternalBattery-0 {percent}%; discharging;\n")
        marker.write_text(f"{deadline} {ac_only} {int(time.time())}\n")
        return subprocess.Popen(["/bin/bash","-c",script,"mac-awake",str(marker),str(pid)])
    p=start(); wait_for("1"); marker.unlink(); p.wait(timeout=5); wait_for("0")
    p=start(deadline=int(time.time())+2); wait_for("1"); p.wait(timeout=6); wait_for("0")
    p=start(power="Battery Power",percent=14); p.wait(timeout=5); wait_for("0")
    p=start(power="Battery Power",ac_only=1); p.wait(timeout=5); wait_for("0")
    p=start(initial="1"); assert p.wait(timeout=5)==21; wait_for("1")
    p=start(power="Battery Power",percent=90); wait_for("1"); battery.write_text("Now drawing from 'Battery Power'\n -InternalBattery-0 15%; discharging;\n"); p.wait(timeout=5); wait_for("0")
    print("PASS: watchdog enable, stop, timer, power policy, battery cutoff, existing setting preserved")
