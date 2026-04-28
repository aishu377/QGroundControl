"""
seed_flight_logs.py
-------------------
Run this once to create a sample cropxplore_flight_logs.json
in the correct AppData location so you can see the UI without a real drone.
 
Windows path: C:/Users/<you>/AppData/Local/QGroundControl.org/QGroundControl/cropxplore_flight_logs.json
(adjust org/app name to match your QGC build's QCoreApplication::setOrganizationName / setApplicationName)
"""
 
import json, os, pathlib, datetime
 
# ---- Adjust this path to match your actual QGC AppData location ----
# Windows: os.path.expandvars(r"%LOCALAPPDATA%\QGroundControl.org\QGroundControl")
# Linux:   os.path.expanduser("~/.local/share/QGroundControl.org/QGroundControl")
BASE = os.path.expandvars(r"%LOCALAPPDATA%\QGroundControl.org\QGroundControl")
pathlib.Path(BASE).mkdir(parents=True, exist_ok=True)
 
LOG_FILE = os.path.join(BASE, "cropxplore_flight_logs.json")
 
now = datetime.datetime.now()
events = [
    ("Vehicle Connected",    "1", "ArduCopter"),
    ("Armed",                "1", "Mode: GUIDED"),
    ("Takeoff",              "1", "Alt: 10m"),
    ("Waypoint Reached",     "1", "WP-1"),
    ("Waypoint Reached",     "1", "WP-2"),
    ("Return To Launch",     "1", "Battery: 62%"),
    ("Landed",               "1", "Alt: 0m"),
    ("Disarmed",             "1", "Flight time: 4m 22s"),
    ("Vehicle Disconnected", "1", ""),
    ("Vehicle Connected",    "2", "ArduPlane"),
]
 
logs = []
for i, (ev, vid, det) in enumerate(events):
    ts = now - datetime.timedelta(minutes=len(events) - i)
    logs.append({
        "id":        f"LOG-{i+1:04d}",
        "timestamp": ts.strftime("%Y-%m-%d %H:%M:%S"),
        "event":     ev,
        "vehicleId": vid,
        "details":   det,
    })
 
with open(LOG_FILE, "w") as f:
    json.dump(logs, f, indent=2)
 
print(f"Written {len(logs)} sample logs to:\n  {LOG_FILE}")