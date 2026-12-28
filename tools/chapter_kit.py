# -*- coding: utf-8 -*-
"""Helpers for writing chapter and dialogue JSON."""
import copy
import json
import os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
A = "res://assets/art/"
AU = "res://assets/audio/"
CALM, TENSE, END = AU + "music/music_calm.ogg", AU + "music/music_tense.ogg", AU + "music/music_ending.ogg"


def amb(n):
    return AU + "ambience/%s.ogg" % n


def frames(n):
    return A + "frames/%s.tres" % n


def eq(n):
    return A + "equipment/%s.png" % n


def part(n):
    return A + "equipment/parts/%s.png" % n


def icon(n):
    return A + "ui/icons/%s.png" % n


def marker(n):
    return A + "maps/markers/%s.png" % n


def char(cid, x, z=-0.5, sprite=None, anim="idle", pixel=0.07, flip=False):
    d = {"id": cid, "frames": frames("characters_sprites_" + (sprite or cid)), "pos": [x, 0, z], "anim": anim, "pixel": pixel}
    if flip:
        d["flip"] = True
    return d


def prop(pid, name, x, z=0.8, anim=None, **kw):
    d = {"id": pid, "pos": [x, kw.pop("y", 0), z]}
    if anim:
        d["frames"] = frames("equipment_" + name)
        d["anim"] = anim
    else:
        d["texture"] = eq(name)
    d.update(kw)
    return d


def radio(name, x=-1.4, z=0.9, body="#a87a48", depth=0.6, anim="off", **kw):
    return prop("radio", name, x, z, anim, depth=depth, body=body, **kw)


def block(size, pos, tex="wood", rot=0):
    d = {"size": size, "pos": pos, "texture": tex}
    if rot:
        d["rot"] = rot
    return d


SHOTS = {
    "wide": {"pos": [0.4, 2.6, 6.2], "look": [-0.3, 1.4, 0.0]},
    "work": {"pos": [0.8, 2.6, 5.4], "look": [0.9, 1.3, 0.4]},
    "radio": {"pos": [0.4, 2.4, 4.6], "look": [0.3, 1.3, 0.6]},
    "key": {"pos": [0.9, 2.3, 4.6], "look": [0.8, 1.2, 0.8]},
}


def stage(bg, chars, props, **kw):
    d = {"background": A + "scenes/%s.png" % bg, "fov": 45, "desk": {"x": -0.6, "z": 0.6, "width": 5.6},
         "blocks": [], "characters": chars, "props": props, "shots": copy.deepcopy(SHOTS)}
    d.update(kw)
    return d


def vista(bg, chars=(), props=(), **kw):
    d = {"kind": "vista", "background": A + "scenes/%s.png" % bg, "fov": 50, "width": 22, "crop": 270, "base": -4.7, "floor_depth": 10, "floor_z": 3.5,
         "blocks": [], "characters": list(chars), "props": list(props),
         "shots": {"wide": {"pos": [0, 1.5, 6.5], "look": [0, 1.5, 0.0]}}}
    d.update(kw)
    return d


def memorial(person):
    return vista("memorial", [char(person, -1.8, -0.5, pixel=0.06)], [],
                 sky="#16141a", ambient_energy=0.4, sun=0.2, base=-3.2,
                 shots={"wide": {"pos": [0, 1.5, 6.5], "look": [0, 1.5, 0.0]}})


class Dialogue(object):
    def __init__(self, courier="courier", **people):
        self.speakers = {"narrator": {"name": "旁白", "portrait": ""},
                         "courier": {"name": "通信员", "portrait": A + "characters/portraits/%s.png" % courier}}
        for pid, name in people.items():
            self.speakers[pid] = {"name": name, "portrait": A + "characters/portraits/%s.png" % pid, "narrated": True}
        self.scenes = {}

    def scene(self, name, *lines):
        self.scenes[name] = list(lines)


def N(card, text, who="narrator"):
    return {"speaker": who, "card": card, "text": text}


def C(text):
    return {"speaker": "courier", "text": text}


def D(scene, **kw):
    d = {"type": "dialogue", "scene": scene}
    d.update(kw)
    return d


def tuning(title, goal, callsign, target, start, decoys=(), width=7, limit=60, **kw):
    d = {"type": "tuning", "title": title, "goal": goal, "callsign": callsign, "target": target, "start": start,
         "lock_width": width, "hear_range": 18, "turn_speed": 22, "time_limit": limit, "max_mistakes": 3,
         "decoys": [{"frequency": f, "callsign": c} for f, c in decoys]}
    d.update(kw)
    return d


# Receive difficulty ladder, one rung per receive step in chapter order.
# unit: seconds per dot; hold: seconds the waveform stays after playback (0 = lamp only);
# replays: manual replays per burst; burst: digits played together.
RECEIVE_LEVELS = [
    (0.20, 1.5, 3, 1),
    (0.185, 1.1, 3, 1),
    (0.17, 0.8, 2, 1),
    (0.155, 0.5, 2, 1),
    (0.145, 0.35, 2, 2),
    (0.13, 0.15, 1, 2),
    (0.12, 0.0, 1, 2),
]


def morse(title, goal, receive=(), send=(), level=0, **kw):
    n = sum(len(g) for g in list(receive) + list(send))
    d = {"type": "morse", "title": title, "goal": goal, "receive": list(receive), "send": list(send),
         "max_mistakes": max(4, n // 2 + 2), "receive_unit": 0.25 if n <= 5 else 0.2}
    if level:
        unit, hold, replays, burst = RECEIVE_LEVELS[level - 1]
        d["max_mistakes"] = min(d["max_mistakes"], 5 if send else 4)
        d.update({"receive_level": level, "receive_unit": unit, "trace_hold": hold,
                  "replays": replays, "receive_burst": burst, "check_whole": True})
    d.update(kw)
    return d


def cipher(title, goal, text, extra, shift=0, clue="", **kw):
    codes = ["12", "23", "34", "45", "56", "61", "31", "52", "14", "26"]
    book, groups = {}, []
    for i, ch in enumerate(list(text) + list(extra)):
        code = codes[i]
        book[code] = ch
        if i < len(text):
            groups.append("".join(str((int(c) + shift) % 10) for c in code))
    d = {"type": "cipher", "title": title, "goal": goal, "shift": shift, "clue": clue, "max_mistakes": 3,
         "groups": groups, "codebook": book}
    d.update(kw)
    return d


def opt(oid, label, ic=None):
    d = {"id": oid, "label": label}
    if ic:
        d["icon"] = ic
    return d


def rnd(prompt, options, answers, done="正确", wrong="不对，再看一看"):
    return {"prompt": prompt, "options": options, "answers": answers if isinstance(answers, list) else [answers],
            "done": done, "wrong": wrong}


def choice(title, goal, rounds, **kw):
    d = {"type": "choice", "title": title, "goal": goal, "rounds": rounds, "max_mistakes": 3}
    d.update(kw)
    return d


def place(pid, name, x, y, ic=None):
    d = {"id": pid, "name": name, "x": x, "y": y}
    if ic:
        d["icon"] = marker(ic)
    return d


def mapstep(title, image, places, targets, mk="ally", **kw):
    d = {"type": "map", "title": title, "image": A + "maps/%s.png" % image, "marker": marker(mk), "max_mistakes": 3,
         "places": places, "targets": [{"place": p, "prompt": t} for p, t in targets]}
    d.update(kw)
    return d


TABLES = {
    "a": {"1": ".-", "2": "..-", "3": "-.", "4": "-..", "5": ".-.", "6": "-.-"},
    "b": {"1": "..", "2": ".-", "3": "-.", "4": "--", "5": ".-.", "6": "..-"},
    "c": {"1": "-.", "2": "..", "3": ".-.", "4": "-..", "5": ".-", "6": "--"},
    "d": {"1": ".-.", "2": "-.", "3": "..-", "4": ".-", "5": "-..", "6": "-.-"},
}


def write(path, data):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write("\n")


def link_codes(steps, table):
    """Makes the telegram next to a cipher carry the cipher's own codes."""
    for i, s in enumerate(steps):
        if s["type"] != "cipher":
            continue
        if s.get("mode") == "encode":
            book = {}
            for p in s["pages"]:
                book.update({v: k for k, v in p["entries"].items()})
            codes, j, field = [book[c] for c in s["groups"]], i + 1, "send"
        else:
            codes, j, field = list(s["groups"]), i - 1, "receive"
            while j >= 0 and steps[j]["type"] == "dialogue":
                j -= 1
        if not 0 <= j < len(steps) or steps[j]["type"] != "morse" or not steps[j][field]:
            continue
        m = steps[j]
        n = sum(len(g) for g in m[field])
        digits = "".join(codes)
        if any(c not in table for c in digits[:n]) or len(digits) < n:
            continue
        width = len(codes[0])
        part = digits[:n]
        m[field] = [part[k:k + width] for k in range(0, n, width)]
    return steps


def chapter(cid, title, period, location, st, steps, dlg, music=CALM, ambience="", table="a", **kw):
    d = {"id": cid, "title": title, "period": period, "location": location,
         "dialogue": "res://data/dialogue/%s.json" % cid, "music": music, "ambience": ambience,
         "stage": st, "code_table": TABLES[table], "key_frames": frames("equipment_telegraph_key")}
    d.update(kw)
    d["steps"] = link_codes(steps, d["code_table"])
    write("data/chapters/%s.json" % cid, d)
    write("data/dialogue/%s.json" % cid, {"speakers": dlg.speakers, "scenes": dlg.scenes})
