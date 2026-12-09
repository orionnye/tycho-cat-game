"""Extract hand-drawn sketches from grid-paper photos into transparent sticker sprites.

Usage: python extract_sprites.py <assets_dir> <out_dir> <preview_dir>
Crops are in fractions of the EXIF-corrected (portrait) photo.
"""
import sys, os
import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage as ndi

SRC, OUT, PREV = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUT, exist_ok=True)
os.makedirs(PREV, exist_ok=True)

# name: (source, (x0, y0, x1, y1) as fraction of 750x1000 preview)
SPRITES = {
    "jymani":      ("Jymani.jpg",          (3, 340, 720, 890)),
    "bad_dog":     ("BadDog.jpg",          (40, 35, 680, 840)),
    "hairball":    ("Hairball.jpg",        (225, 240, 610, 670)),
    "laser":       ("LaserAndGrenade.jpg", (10, 275, 745, 587)),
    "grenade":     ("LaserAndGrenade.jpg", (335, 585, 560, 805)),
    "item_dome":   ("MultipleItem.jpg",    (280, 85, 480, 330), True),
    "item_spiky":  ("MultipleItem.jpg",    (45, 330, 245, 595)),
    "item_face":   ("MultipleItem.jpg",    (265, 655, 440, 900)),
}
FINAL_LONG_SIDE = 512
_cache = {}


def load(name):
    if name not in _cache:
        im = ImageOps.exif_transpose(Image.open(os.path.join(SRC, name))).convert("RGB")
        im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)  # 1500x2000 working res
        rgb = np.asarray(im).astype(np.float32) / 255.0
        # Paper brightness estimate: max filter at low res, blurred, upsampled.
        small = np.asarray(im.resize((im.width // 15, im.height // 15), Image.BOX)).astype(np.float32) / 255.0
        bg = np.stack([ndi.gaussian_filter(ndi.maximum_filter(small[..., c], size=41), 6) for c in range(3)], -1)
        bg_img = Image.fromarray((np.clip(bg, 0, 1) * 255).astype(np.uint8)).resize(im.size, Image.BILINEAR)
        bg = np.asarray(bg_img).astype(np.float32) / 255.0
        _cache[name] = np.clip(rgb / np.maximum(bg, 0.05), 0, 1)  # white-balanced, paper ~= 1
    return _cache[name]


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def extract(name, src, crop, keep_loose=False):
    img = load(src)
    H, W = img.shape[:2]
    sx, sy = W / 750.0, H / 1000.0
    x0, y0, x1, y1 = int(crop[0] * sx), int(crop[1] * sy), int(crop[2] * sx), int(crop[3] * sy)
    rgb = img[y0:y1, x0:x1]

    lum = rgb @ np.array([0.299, 0.587, 0.114], np.float32)
    dark = 1.0 - lum
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    reddish = (r - np.maximum(g, b)) > 0.10          # red marker frames/labels
    greenish = (g - np.maximum(r, b)) > 0.06         # green marker frames
    strength = smoothstep(0.28, 0.55, dark) * ~(reddish | greenish)
    ink = strength > 0.5

    # Components: drop anything touching the crop edge (neighbouring drawings) and dust.
    ink_d = ndi.binary_dilation(ink, iterations=2)
    lab, n = ndi.label(ink_d)
    edge = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    sizes = ndi.sum(ink_d, lab, range(1, n + 1))
    keep_ids = [i + 1 for i, s in enumerate(sizes) if (i + 1) not in edge and s >= 0.002 * sizes.max()]
    long_side = max(rgb.shape[:2])
    close_r = max(3, long_side // 120)
    if not keep_loose:
        # Small pieces survive only if they sit inside a big piece (eyes, buttons...).
        big_ids = [i for i in keep_ids if sizes[i - 1] >= 0.05 * sizes.max()]
        core = ndi.binary_closing(np.isin(lab, big_ids), structure=np.ones((3, 3)), iterations=close_r)
        core = ndi.binary_dilation(ndi.binary_fill_holes(core), iterations=close_r)
        keep_ids = [i for i in keep_ids if i in big_ids or core[lab == i].mean() > 0.9]
    keep = np.isin(lab, keep_ids)
    strength = strength * keep

    # Silhouette: close gaps, fill enclosed areas, add a sticker border.
    sil = ndi.binary_closing(keep, structure=np.ones((3, 3)), iterations=close_r, border_value=0)
    sil = ndi.binary_fill_holes(sil) | keep
    border = max(4, long_side // 55)
    sticker = ndi.binary_dilation(sil, iterations=border)

    # Colour: ink keeps its (white-balanced, deepened) hue; everything else inside is white.
    ink_col = np.clip(rgb * 0.6, 0, 1)
    out = np.ones_like(rgb) * (1 - strength[..., None]) + ink_col * strength[..., None]
    alpha = ndi.gaussian_filter(sticker.astype(np.float32), 1.2)

    # Trim to content.
    ys, xs = np.where(alpha > 0.01)
    pad = 4
    ya, yb = max(ys.min() - pad, 0), min(ys.max() + pad + 1, alpha.shape[0])
    xa, xb = max(xs.min() - pad, 0), min(xs.max() + pad + 1, alpha.shape[1])
    rgba = np.dstack([out[ya:yb, xa:xb], alpha[ya:yb, xa:xb]])
    im = Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")
    scale = FINAL_LONG_SIDE / max(im.size)
    if scale < 1:
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
    im.save(os.path.join(OUT, name + ".png"), optimize=True)
    return im


previews = []
for name, spec in SPRITES.items():
    im = extract(name, *spec)
    print(f"{name:12s} {im.size[0]}x{im.size[1]}")
    previews.append((name, im))

# Contact sheet on the game's floor colour for review.
cell = 300
sheet = Image.new("RGBA", (cell * 4, cell * 2), (35, 39, 46, 255))
for i, (name, im) in enumerate(previews):
    t = im.copy()
    t.thumbnail((cell - 20, cell - 20))
    sheet.alpha_composite(t, ((i % 4) * cell + (cell - t.width) // 2, (i // 4) * cell + (cell - t.height) // 2))
sheet.save(os.path.join(PREV, "contact_sheet.png"))
