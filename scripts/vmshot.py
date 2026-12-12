# vmshot.py OUT.png — screenshot of the VM display through QEMU's QMP socket (screendump)
import json, socket, sys, os
out = os.path.abspath(sys.argv[1]); sock = os.path.expanduser("~/VMs/fn-eac/vm/qmp.sock")
s = socket.socket(socket.AF_UNIX); s.connect(sock); f = s.makefile("rw")
def cmd(c, **a):
    f.write(json.dumps({"execute": c, **({"arguments": a} if a else {})}) + "\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r: return r
json.loads(f.readline())  # greeting
cmd("qmp_capabilities")
print(cmd("screendump", filename=out, format="png"))
