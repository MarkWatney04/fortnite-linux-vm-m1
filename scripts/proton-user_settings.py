# fn-eac diagnostics: verbose Proton/Wine log for the Fortnite EAC test (delete this file to turn it off).
# The launcher scrubs PROTON_LOG* from the game's environment, so Proton's own user_settings.py hook is used instead.
import os
os.environ.setdefault("SteamGameId", "fneac")  # Proton only writes $PROTON_LOG_DIR/steam-<SteamGameId>.log when this is set
user_settings = {
    # Go programs (FortniteLauncher.exe) under Wine+FEX: no async preemption via Suspend/SetThreadContext
    "GODEBUG": "asyncpreemptoff=1",
    "PROTON_LOG": "1",
    "PROTON_LOG_DIR": "/home/gamer/logs",
    "WINEDEBUG": "+timestamp,+pid,+tid,+seh,+unwind,+threadname,+debugstr,+loaddll,+process,+exec,+wintrust,+crypt,+service",
}
