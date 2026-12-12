# mk-keyring.py — runs INSIDE the VM session: creates an unencrypted (empty password) "Login" keyring in
# gnome-keyring without any UI prompt and makes it the default Secret Service collection (test VM only).
import gi
gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib
bus = Gio.bus_get_sync(Gio.BusType.SESSION)
SVC, PATH = "org.freedesktop.secrets", "/org/freedesktop/secrets"
def call(iface, method, args, sig):
    return bus.call_sync(SVC, PATH, iface, method, GLib.Variant(sig, args), None, 0, -1, None).unpack()
aliases = {}
for a in ("default", "login"):
    aliases[a] = call("org.freedesktop.Secret.Service", "ReadAlias", (a,), "(s)")[0]
print("aliases before:", aliases)
if aliases["default"] == "/":
    session = call("org.freedesktop.Secret.Service", "OpenSession", ("plain", GLib.Variant("s", "")), "(sv)")[1]
    props = {"org.freedesktop.Secret.Collection.Label": GLib.Variant("s", "Login")}
    coll = call("org.gnome.keyring.InternalUnsupportedGuiltRiddenInterface", "CreateWithMasterPassword",
                (props, (session, b"", b"", "text/plain")), "(a{sv}(oayays))")[0]
    call("org.freedesktop.Secret.Service", "SetAlias", ("default", coll), "(so)")
    call("org.freedesktop.Secret.Service", "SetAlias", ("login", coll), "(so)")
    print("created:", coll)
print("default ->", call("org.freedesktop.Secret.Service", "ReadAlias", ("default",), "(s)")[0])
