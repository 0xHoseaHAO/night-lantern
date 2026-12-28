# -*- coding: utf-8 -*-
"""Applies the cipher and telegram pacing to the hand-written ch2."""
import json
import os
from chapter_kit import ROOT, link_codes, morse, write
from cipher_kit import build

path = os.path.join(ROOT, "data/chapters/ch2.json")
with open(path, encoding="utf-8") as f:
    level = json.load(f)

steps = []
for s in level["steps"]:
    t = s.get("title")
    if t == "抄收新闻":
        s = morse(t, s["goal"], ["1", "3", "2", "4"], level=2)
    elif t == "训练班练习":
        s = morse(t, s["goal"], send=["1", "3", "5", "2"])
    elif t == "抄收明码":
        s = morse(t, "抄下敌军明码", ["46", "25"], level=3)
    elif s["type"] == "cipher":
        s = build("page", "译出明码", "按页码翻阅密本，译出电文", "明晨出发", pages=3, per=4, seed=2, book_title="电码本（游戏用）")
    steps.append(s)
level["steps"] = link_codes(steps, level["code_table"])
write("data/chapters/ch2.json", level)
