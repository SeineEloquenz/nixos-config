"""Adds or updates a non-Steam shortcut in every Steam user's shortcuts.vdf.

Usage: shortcut.py <steam dir> <name> <exe> <start dir> <launch options>
"""

import binascii
import os
import shutil
import struct
import sys

MAP, STR, INT, END = 0, 1, 2, 8
FIXED = {3: 4, 4: 4, 6: 4, 7: 8}


def cstr(data, i):
    j = data.index(b"\0", i)
    return data[i:j].decode("utf-8", "surrogateescape"), j + 1


def parse(data, i=0):
    node = []
    while True:
        kind = data[i]
        i += 1
        if kind == END:
            return node, i
        key, i = cstr(data, i)
        if kind == MAP:
            value, i = parse(data, i)
        elif kind == STR:
            value, i = cstr(data, i)
        elif kind == INT:
            value = struct.unpack_from("<i", data, i)[0]
            i += 4
        elif kind in FIXED:
            value = data[i:i + FIXED[kind]]
            i += FIXED[kind]
        else:
            raise ValueError(f"unknown field type {kind} at byte {i - 1}")
        node.append((kind, key, value))


def enc(s):
    return s.encode("utf-8", "surrogateescape") + b"\0"


def dump(node):
    out = b""
    for kind, key, value in node:
        out += bytes([kind]) + enc(key)
        if kind == MAP:
            out += dump(value)
        elif kind == STR:
            out += enc(value)
        elif kind == INT:
            out += struct.pack("<i", value)
        else:
            out += value
    return out + bytes([END])


def field(entry, key):
    for kind, k, value in entry:
        if k.lower() == key.lower():
            return value
    return None


def put(entry, kind, key, value):
    for n, (_, k, _) in enumerate(entry):
        if k.lower() == key.lower():
            entry[n] = (kind, k, value)
            return
    entry.append((kind, key, value))


def main():
    steam, name, exe, start, options = sys.argv[1:6]
    exe, start = f'"{exe}"', f'"{start}"'
    # Steam's own id for a shortcut, which also names its artwork files.
    appid = binascii.crc32((exe + name).encode()) | 0x80000000
    appid = struct.unpack("<i", struct.pack("<I", appid))[0]
    users = os.path.join(steam, "userdata")
    done = 0
    for user in sorted(os.listdir(users)) if os.path.isdir(users) else []:
        config = os.path.join(users, user, "config")
        if not user.isdigit() or user == "0" or not os.path.isdir(config):
            continue
        path = os.path.join(config, "shortcuts.vdf")
        root = [(MAP, "shortcuts", [])]
        if os.path.exists(path):
            with open(path, "rb") as f:
                data = f.read()
            if data:
                root, _ = parse(data)
                shutil.copy2(path, path + ".bak-larp")
        shortcuts = field(root, "shortcuts")
        entry = next((v for _, _, v in shortcuts if field(v, "Exe") == exe), None)
        if entry is None:
            entry = []
            shortcuts.append((MAP, str(len(shortcuts)), entry))
            for key, value in (("icon", ""), ("ShortcutPath", ""), ("IsHidden", 0),
                               ("AllowDesktopConfig", 1), ("AllowOverlay", 1), ("OpenVR", 0),
                               ("Devkit", 0), ("DevkitGameID", ""), ("DevkitOverrideAppID", 0),
                               ("LastPlayTime", 0), ("FlatpakAppID", "")):
                put(entry, INT if isinstance(value, int) else STR, key, value)
            put(entry, MAP, "tags", [])
        put(entry, INT, "appid", appid)
        put(entry, STR, "AppName", name)
        put(entry, STR, "Exe", exe)
        put(entry, STR, "StartDir", start)
        put(entry, STR, "LaunchOptions", options)
        with open(path + ".tmp", "wb") as f:
            f.write(dump(root))
        os.replace(path + ".tmp", path)
        done += 1
    if not done:
        sys.exit(f"no Steam user found in {users}, start Steam and log in once")
    print(f"added {name} to Steam for {done} user(s)")


main()
