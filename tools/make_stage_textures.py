"""Generate tileable pixel textures for the 3D stage from the project palette."""
import os
import random
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "art", "stage3d")
P = {
    "ink": "#16141a", "night": "#222a3a", "slate_d": "#34405a", "slate": "#4d5d78",
    "slate_l": "#7a8aa0", "wood_d": "#3a261c", "wood": "#5c3b26", "wood_m": "#83563a",
    "earth": "#a87a48", "ochre": "#c99a58", "sand": "#e2c48a", "paper": "#f2e6c4",
    "green_d": "#1f3329", "green": "#2f4a36", "green_m": "#4a6a45", "green_l": "#7d9158",
}


def new(c, n=32):
    im = Image.new("RGB", (n, n), P[c])
    return im, ImageDraw.Draw(im)


def speckle(d, rng, c, count, n=32):
    for _ in range(count):
        x, y = rng.randrange(n), rng.randrange(n)
        d.point((x, y), P[c])


def planks(base, dark, light, seed):
    rng = random.Random(seed)
    im, d = new(base)
    for row in range(4):
        y = row * 8
        d.line([(0, y), (31, y)], P[dark])
        d.line([(0, y + 1), (31, y + 1)], P[light])
        off = (row * 11) % 32
        d.line([(off, y), (off, y + 7)], P[dark])
        for _ in range(4):
            x = rng.randrange(28)
            yy = y + rng.randrange(3, 7)
            d.line([(x, yy), (x + 3, yy)], P[dark])
    return im


def bricks():
    rng = random.Random(3)
    im, d = new("slate")
    for row in range(4):
        y = row * 8
        d.line([(0, y), (31, y)], P["slate_d"])
        for i in range(2):
            x = (i * 16 + (row % 2) * 8) % 32
            d.line([(x, y), (x, y + 7)], P["slate_d"])
    speckle(d, rng, "slate_l", 20)
    return im


def plaster():
    rng = random.Random(5)
    im, d = new("sand")
    speckle(d, rng, "ochre", 40)
    speckle(d, rng, "paper", 12)
    return im


def floor():
    rng = random.Random(7)
    im, d = new("slate_d")
    for i in (0, 16):
        d.line([(i, 0), (i, 31)], P["night"])
        d.line([(0, i), (31, i)], P["night"])
    speckle(d, rng, "slate", 30)
    return im


def noise(base, a, b, seed):
    rng = random.Random(seed)
    im, d = new(base)
    speckle(d, rng, a, 90)
    speckle(d, rng, b, 40)
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    textures = {
        "wood": planks("wood_m", "wood", "earth", 1),
        "wood_dark": planks("wood", "wood_d", "wood_m", 2),
        "brick": bricks(),
        "plaster": plaster(),
        "floor": floor(),
        "grass": noise("green", "green_m", "green_d", 8),
        "grass_dark": noise("green_d", "green", "night", 9),
        "earth": noise("earth", "ochre", "wood_m", 10),
        "stone": noise("slate", "slate_l", "slate_d", 11),
        "night": noise("night", "slate_d", "ink", 12),
        "canvas": noise("green", "green_d", "green_m", 13),
        "blue_wall": noise("slate_d", "slate", "night", 14),
        "ochre": noise("ochre", "earth", "sand", 15),
        "clay": noise("wood_m", "earth", "wood", 16),
    }
    for name, im in textures.items():
        im.save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    main()
