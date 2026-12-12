# vmclick.py X Y [W H] — left-click at screen pixel (X,Y) in the VM via QMP (usb-tablet absolute axes)
import json, socket, sys, time, os
x, y = int(sys.argv[1]), int(sys.argv[2])
W, H = (int(sys.argv[3]), int(sys.argv[4])) if len(sys.argv) > 4 else (1600, 900)
s = socket.socket(socket.AF_UNIX); s.connect(os.path.expanduser('~/VMs/fn-eac/vm/qmp.sock')); f = s.makefile('rw')
f.readline()
def cmd(c):
    f.write(json.dumps(c) + '\n'); f.flush()
    while True:
        r = json.loads(f.readline())
        if 'return' in r or 'error' in r: return r
cmd({'execute': 'qmp_capabilities'})
ax = lambda v, m: round(v * 32767 / (m - 1))
ev = lambda *e: cmd({'execute': 'input-send-event', 'arguments': {'events': list(e)}})
ev({'type': 'abs', 'data': {'axis': 'x', 'value': ax(x, W)}}, {'type': 'abs', 'data': {'axis': 'y', 'value': ax(y, H)}})
time.sleep(0.05); ev({'type': 'btn', 'data': {'down': True, 'button': 'left'}})
time.sleep(0.08); print(ev({'type': 'btn', 'data': {'down': False, 'button': 'left'}}))
