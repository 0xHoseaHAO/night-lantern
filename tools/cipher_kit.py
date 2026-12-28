# -*- coding: utf-8 -*-
"""Builds the game ciphers. Every rule here is invented for the game."""
import random

FILLER = "天地日月星云风雨雪雷山川河海林田石火土金木水春夏秋冬东南西北中上下左右前后高低远近大小多少新旧明暗"


def _pool(text, n, seed):
    rng = random.Random(seed)
    rest = [c for c in FILLER if c not in text]
    rng.shuffle(rest)
    chars = list(text) + rest[:n - len(text)]
    rng.shuffle(chars)
    return chars


def _pages(chars, count, per, digits=2):
    pages, codes = [], {}
    for p in range(count):
        entries = {}
        for j in range(per):
            ch = chars[p * per + j]
            code = "%d%d" % (p + 1, j + 1) if digits == 2 else "%d%d%d" % (p + 1, j // 3 + 1, j % 3 + 1)
            entries[code] = ch
            codes[ch] = code
        pages.append({"title": "第%d页" % (p + 1), "entries": entries})
    return pages, codes


def _shift(code, s):
    return "".join(str((int(c) + s) % 10) for c in code)


def build(mode, title, goal, text, pages=2, per=6, seed=1, **kw):
    chars = _pool(text, pages * per, seed)
    d = {"type": "cipher", "mode": mode, "title": title, "goal": goal, "max_mistakes": 3,
         "book_title": kw.pop("book_title", "密本（游戏用）")}
    book, codes = _pages(chars, pages, per, 3 if mode == "grid" else 2)
    groups = [codes[c] for c in text]
    if mode == "lookup":
        clue = "直接查密本：翻到写有这组电码的一页，找出对应的字。"
    elif mode == "page":
        clue = "页码索引：电码第一位是页码，第二位是该页的条目。"
        for p in book:
            p["title"] = "页码 " + p["title"][1]
    elif mode == "shift":
        s = kw.pop("shift", 1)
        d["shift"] = s
        groups = [_shift(g, s) for g in groups]
        clue = "固定偏移：每位数字先减%d，再查密本。" % s
    elif mode == "reverse":
        groups = [g[::-1] for g in groups]
        clue = "倒序读码：把每组电码倒过来读，再查密本。例如 21 读作 12。"
    elif mode == "grid":
        offsets = kw.pop("offsets", [1, 2, 1])
        rows = per // 3
        for i, p in enumerate(book):
            p["rows"] = rows
            p["offset"] = offsets[i]
            p["title"] = "第%d页 行号减%d" % (i + 1, offsets[i])
        out = []
        for g in groups:
            p, r, c = int(g[0]), int(g[1]), g[2]
            out.append("%d%d%s" % (p, (r - 1 + offsets[p - 1]) % rows + 1, c))
        groups = out
        d["columns"] = 3
        clue = "坐标密本：三位依次是页、行、列。行号减去该页标出的数，小于1时从末行接着数。"
    elif mode == "encode":
        groups = list(text)
        clue = "编码发报：在密本里找到每个字，填入它对应的电码。"
    elif mode == "keyed":
        key = kw.pop("key", [1, 2, 3])
        d["key"] = key
        groups = [_shift(g, key[i % len(key)]) for i, g in enumerate(groups)]
        clue = "逐位密钥：密钥 %s 循环使用。第几组就用第几个密钥数，每位数字减去它再查密本。" % " ".join(map(str, key))
    d.update({"clue": clue, "groups": groups, "pages": book})
    d.update(kw)
    return d
