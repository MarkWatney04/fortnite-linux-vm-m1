# qmp.py '{"execute":...}' ... — send QMP commands to the fn-eac VM, print replies
import json, socket, sys, os
s = socket.socket(socket.AF_UNIX); s.connect(os.path.expanduser("~/VMs/fn-eac/vm/qmp.sock")); f = s.makefile("rw")
json.loads(f.readline())
def send(o):
    f.write(json.dumps(o) + "\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r: return r
send({"execute": "qmp_capabilities"})
for a in sys.argv[1:]: print(json.dumps(send(json.loads(a)))[:300])
