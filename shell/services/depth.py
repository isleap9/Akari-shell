# Cuts out the person or character a picture is about: depth.py <model> <picture> <out>. Run by depth.sh.
# Writes <out>.png, which is see-through everywhere else, and <out>.json: { file, grid } with how full each part of the picture
# is, from 0 to 9. Or just null, when nothing stands out.
import json
import os
import sys

import numpy as np
import onnxruntime as ort
from PIL import Image, ImageOps

model, picture, out = sys.argv[1:4]
SIDE, MOST = 1024, 2560      # what the model looks at, and the longest side of the cut-out


def done(result):
    with open(out + ".part", "w") as f:
        json.dump(result, f)
    os.replace(out + ".part", out + ".json")
    sys.exit()


def mean(a, r):
    """The average of the square around each point, r to each side."""
    for axis in (0, 1):
        n = a.shape[axis]
        total = np.concatenate([np.zeros_like(a.take([0], axis)), np.cumsum(a, axis, dtype=np.float64)], axis)
        low, high = np.clip(np.arange(n) - r, 0, n), np.clip(np.arange(n) + r + 1, 0, n)
        a = (total.take(high, axis) - total.take(low, axis)) / (high - low).reshape((-1, 1) if axis == 0 else (1, -1))
    return a


img = Image.open(picture)
img.draft("RGB", (MOST, MOST))
img = ImageOps.exif_transpose(img).convert("RGB")
small = np.asarray(img.resize((SIDE, SIDE), Image.LANCZOS), np.float32)
small = small / max(small.max(), 1) - 0.5
opts = ort.SessionOptions()
opts.intra_op_num_threads = max(1, (os.cpu_count() or 2) // 2)
net = ort.InferenceSession(model, opts, providers=["CPUExecutionProvider"])
seen = np.clip(net.run(None, {net.get_inputs()[0].name: small.transpose(2, 0, 1)[None]})[0][0, 0], 0, 1)
share = float((seen > 0.5).mean())
if share < 0.01 or share > 0.85:
    done(None)

# The model's edges are soft. Let them follow the picture's own (a guided filter).
img.thumbnail((MOST, MOST), Image.LANCZOS)
guide = np.asarray(img.convert("L"), np.float64) / 255
alpha = np.asarray(Image.fromarray(seen.astype(np.float32)).resize(img.size, Image.BILINEAR), np.float64)
r = max(2, max(img.size) // 320)
mg, ma = mean(guide, r), mean(alpha, r)
a = (mean(guide * alpha, r) - mg * ma) / (mean(guide * guide, r) - mg * mg + 1e-4)
alpha = np.clip(mean(a, r) * guide + mean(ma - a * mg, r), 0, 1)
# Only what surely belongs to them, or a rim of the background comes along.
alpha = np.clip((alpha - 0.45) / 0.35, 0, 1)

shape = Image.fromarray((alpha * 255).astype(np.uint8))
Image.merge("LA", (Image.new("L", shape.size, 255), shape)).save(out + ".png", compress_level=3)
grid = np.asarray(shape.resize((64, 36), Image.BOX), np.float32)
done({"file": out + ".png", "grid": ["".join(str(int(round(v / 255 * 9))) for v in row) for row in grid]})
