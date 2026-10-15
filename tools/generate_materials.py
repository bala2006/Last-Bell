"""Deterministic, original tileable PBR textures for Last Bell. No source photos."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

SIZE, PAD, COLS, ROWS = 64, 8, 8, 4
DEST = Path(__file__).resolve().parents[1] / 'assets' / 'materials'
PALETTE = ['718340', '746347', '806348', '999a92', '91958e', 'b4aa99',
           '997448', '765233', 'bc925b', '4c7733', 'd4bd91', '9c978c',
           'b65f40', 'c0def0', 'aa392f', 'c89b75', '5b3425', 'd1a03e',
           'ac9d82', 'bac1bd', '2473a4', 'ded7c6', 'ee8a37', 'e7e4d9',
           '34343b', 'd94845', '456abc', 'efc64e', '92ae47', '9b62b2',
           'eea1ba', '5c5a56']


def noise(rng, frequency=3):
    small = rng.random((frequency, frequency))
    grid = np.pad(small, 1, mode='wrap')
    image = Image.fromarray(np.uint8(grid * 255)).resize(
        (SIZE + SIZE * 2 // frequency, SIZE + SIZE * 2 // frequency), Image.Resampling.BICUBIC)
    edge = SIZE // frequency
    return np.asarray(image.crop((edge, edge, edge + SIZE, edge + SIZE)), dtype=float) / 255


def make_tile(index):
    rng = np.random.default_rng(7000 + index * 7919)
    yy, xx = np.mgrid[:SIZE, :SIZE]
    fine = rng.random((SIZE, SIZE)) - .5
    mottling = noise(rng, 6) - .5
    grain = noise(rng, 16) - .5
    base = np.array([int(PALETTE[index][i:i + 2], 16) for i in (0, 2, 4)], dtype=float)
    rgb = np.broadcast_to(base, (SIZE, SIZE, 3)).copy()
    variation = fine * 8 + mottling * 28 + grain * 9
    height = mottling * .04 + grain * .035 + fine * .018
    roughness, metal = .88, 0.0
    mortar = np.zeros((SIZE, SIZE), bool)
    if index in (5, 12):
        row = yy // (32 if index == 5 else 16)
        width = 32
        local_x = (xx + (row % 2) * 16) % width
        local_y = yy % (32 if index == 5 else 16)
        mortar = (local_x < 1.5) | (local_y < 1.5)
        variation += np.sin((xx // 16 + yy // 16) * 2.3) * 8
        height += np.minimum(np.minimum(local_x, width - local_x), np.minimum(local_y, 16 - local_y)).clip(0, 3) * .022
    elif index in (4, 11, 18):
        nearest = np.full((SIZE, SIZE), np.inf)
        second = nearest.copy()
        cell_color = np.zeros((SIZE, SIZE))
        for cy in range(4):
            for cx in range(4):
                px, py = (cx + rng.uniform(.15, .85)) * 16, (cy + rng.uniform(.15, .85)) * 16
                dx = np.minimum(abs(xx - px), SIZE - abs(xx - px))
                dy = np.minimum(abs(yy - py), SIZE - abs(yy - py))
                distance = dx * dx + dy * dy
                closer = distance < nearest
                second = np.where(closer, nearest, np.minimum(second, distance))
                cell_color = np.where(closer, rng.uniform(-14, 14), cell_color)
                nearest = np.minimum(nearest, distance)
        edge = np.sqrt(second) - np.sqrt(nearest)
        mortar = edge < .9
        variation += cell_color
        height += edge.clip(0, 3) * .028
    elif index in (6, 7):
        long_grain = np.sin(xx * .5 + np.sin(yy * .06) * 1.5 + grain * 3)
        variation += long_grain * 15
        height += long_grain * .04
        mortar = (xx % 16 < 1) if index == 6 else np.zeros_like(mortar)
        roughness = .72
    elif index == 8:
        rings = np.sin(np.hypot(xx - 32, yy - 32) * 1.2 + mottling * 4)
        variation += rings * 16
        height += rings * .035
        roughness = .75
    elif index in (0, 1, 2, 9, 10):
        variation += grain * 18
        height += grain * .025
        if index == 1:
            grass = yy < 17 + np.sin(xx * .3) * 3
            rgb[grass] = np.array([113, 131, 64])
    elif index in (17, 19):
        variation *= .45
        roughness, metal = (.28, .78) if index == 17 else (.4, .65)
        height *= .15
    elif index in (20, 21):
        variation *= .55
        height *= .45
        roughness = .24 if index == 20 else .8
    elif index >= 22:
        variation *= .35
        variation += (np.sin(xx * np.pi) + np.sin(yy * np.pi)) * 2
        height *= .2
        roughness = .54
    rgb += variation[..., None]
    rgb[mortar] = np.array([110, 105, 92]) + fine[mortar, None] * 12
    height[mortar] -= .07
    # Minute chips and weathering remain visible at close range.
    chips = rng.random((SIZE, SIZE)) < .018
    rgb[chips] *= .78
    height[chips] -= .025
    alpha = np.full((SIZE, SIZE), 255, dtype=np.uint8)
    if index == 13:
        alpha[:] = 70
        roughness = .12
    albedo = Image.fromarray(np.dstack((np.uint8(rgb.clip(0, 255)), alpha)))
    if index == 14:
        painter = ImageDraw.Draw(albedo)
        painter.rectangle((0, 23, 63, 42), fill='#e7dbc2')
        painter.text((23, 26), 'TNT', fill='#443f36')
    dx, dy = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 5, (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 5
    normals = np.dstack((-dx, dy, np.ones_like(dx)))
    normals /= np.linalg.norm(normals, axis=2)[..., None]
    normal = Image.fromarray(np.uint8((normals * .5 + .5).clip(0, 1) * 255))
    orm = np.dstack((np.ones_like(height), (roughness + mottling * .12).clip(.1, 1), np.full_like(height, metal)))
    return albedo, normal, Image.fromarray(np.uint8(orm * 255))


def main():
    DEST.mkdir(parents=True, exist_ok=True)
    cell = SIZE + PAD * 2
    atlases = [Image.new('RGBA' if i == 0 else 'RGB', (cell * COLS, cell * ROWS)) for i in range(3)]
    for tile in range(COLS * ROWS):
        for i, image in enumerate(make_tile(tile)):
            wrapped = np.pad(np.asarray(image), ((PAD, PAD), (PAD, PAD), (0, 0)), mode='wrap')
            atlases[i].paste(Image.fromarray(wrapped), ((tile % COLS) * cell, (tile // COLS) * cell))
    for image, name in zip(atlases, ('terrain_albedo', 'terrain_normal', 'terrain_orm')):
        image.save(DEST / (name + '.png'), optimize=True)
    rng = np.random.default_rng(81)
    yy, xx = np.mgrid[:64, :64]
    cloth = (233 + rng.normal(0, 2, (64, 64)) + np.cos(xx * np.pi) * 2 + np.cos(yy * np.pi) * 2).clip(0, 255).astype('uint8')
    Image.fromarray(np.dstack((cloth, cloth, cloth))).save(DEST / 'cloth.png')
    print('Generated 32 original material tiles with albedo, normal and ORM maps.')


if __name__ == '__main__':
    main()
