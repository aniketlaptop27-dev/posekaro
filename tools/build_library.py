#!/usr/bin/env python3
"""
PoseKaro - pose library builder (everything is bundled inside the app, offline).

  python tools/build_library.py prompts
      Writes tools/PROMPTS.md: one ready-to-paste Gemini prompt per pose,
      with the exact file name to save each image as.

  python tools/build_library.py process
      Takes your images from tools/raw/<id>.(png|jpg|jpeg|webp), crops to 3:4,
      writes app-ready WebP files to assets/pose_library/images/ and the
      manifest the app reads. Then build the APK.

Requires: pip install pillow
"""
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from poses_data import CATEGORIES, FEMALE, MALE, PERSON, TEMPLATE  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "tools" / "raw"
ASSETS = ROOT / "assets" / "pose_library"
IMAGES = ASSETS / "images"
FULL = (960, 1280)
THUMB = (300, 400)


def all_poses():
    for gender, table, prefix in (("male", MALE, "m"), ("female", FEMALE, "f")):
        for cat_id, _ in CATEGORIES:
            for i, (title, pose, outfit, setting, shot) in enumerate(table[cat_id]):
                pid = f"{prefix}_{cat_id}_{i + 1:02d}"
                words = re.findall(r"[a-z]+", f"{title} {outfit} {setting}".lower())
                tags = sorted({w for w in words if len(w) > 3})[:12]
                yield {
                    "id": pid, "title": title, "category": cat_id, "gender": gender, "tags": tags,
                    "prompt": TEMPLATE.format(person=PERSON[gender], outfit=outfit, pose=pose,
                                              setting=setting, shot=shot),
                }


def write_manifest(poses):
    data = {
        "categories": [{"id": c, "name": n} for c, n in CATEGORIES],
        "poses": [{
            "id": p["id"], "title": p["title"], "category": p["category"], "gender": p["gender"],
            "tags": p["tags"], "image": f"images/{p['id']}.webp", "thumb": f"images/{p['id']}_t.webp",
        } for p in poses],
    }
    ASSETS.mkdir(parents=True, exist_ok=True)
    (ASSETS / "manifest.json").write_text(json.dumps(data, indent=1), encoding="utf-8")


def cmd_prompts():
    poses = list(all_poses())
    names = dict(CATEGORIES)
    out = ["# PoseKaro - Gemini prompts", "",
           f"{len(poses)} poses ({sum(p['gender'] == 'male' for p in poses)} men, "
           f"{sum(p['gender'] == 'female' for p in poses)} women).", "",
           "**How to use:** open gemini.google.com, paste one prompt, download the image and save it in "
           "`tools/raw/` with the exact file name shown (e.g. `m_old_money_01.png`).",
           "Regenerate if hands look wrong, feet are cut off, or there is text in the image.", ""]
    for gender, label in (("male", "MEN"), ("female", "WOMEN")):
        out += [f"# {label}", ""]
        for cat_id, cat_name in CATEGORIES:
            out += [f"## {label.title()} · {names[cat_id]}", ""]
            for p in (x for x in poses if x["gender"] == gender and x["category"] == cat_id):
                out += [f"### `{p['id']}.png` · {p['title']}", "", "```", p["prompt"], "```", ""]
    (ROOT / "tools" / "PROMPTS.md").write_text("\n".join(out), encoding="utf-8")
    RAW.mkdir(parents=True, exist_ok=True)
    print(f"Wrote tools/PROMPTS.md ({len(poses)} prompts). Save images into {RAW}")


def crop_3x4(img):
    w, h = img.size
    if w / h > 0.75:
        nw = int(h * 0.75)
        left = (w - nw) // 2
        return img.crop((left, 0, left + nw, h))
    nh = int(w / 0.75)
    top = max(0, (h - nh) // 3)
    return img.crop((0, top, w, top + nh))


def cmd_process():
    try:
        from PIL import Image
    except ImportError:
        sys.exit("Run first:  pip install pillow")
    poses = list(all_poses())
    ids = {p["id"] for p in poses}
    found = {}
    for f in RAW.glob("*"):
        stem = f.stem.lower().strip()
        if f.suffix.lower() in (".png", ".jpg", ".jpeg", ".webp") and stem in ids:
            found[stem] = f
    unknown = [f.name for f in RAW.glob("*") if f.is_file() and f.stem.lower().strip() not in ids]
    IMAGES.mkdir(parents=True, exist_ok=True)
    for old in IMAGES.glob("*.webp"):
        old.unlink()
    for pid, path in sorted(found.items()):
        img = crop_3x4(Image.open(path).convert("RGB"))
        img.resize(FULL, Image.LANCZOS).save(IMAGES / f"{pid}.webp", "WEBP", quality=80, method=6)
        img.resize(THUMB, Image.LANCZOS).save(IMAGES / f"{pid}_t.webp", "WEBP", quality=72, method=6)
    ready = [p for p in poses if p["id"] in found]
    write_manifest(ready)
    size = sum(f.stat().st_size for f in IMAGES.glob("*.webp")) / 1e6
    print(f"{len(ready)}/{len(poses)} poses added to the app ({size:.1f} MB of images).")
    missing = [p["id"] for p in poses if p["id"] not in found]
    if missing:
        print(f"Still missing {len(missing)}: {', '.join(missing[:10])}{' ...' if len(missing) > 10 else ''}")
    if unknown:
        print(f"Ignored (name doesn't match any pose): {', '.join(unknown[:10])}")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "prompts":
        cmd_prompts()
    elif cmd == "process":
        cmd_process()
    else:
        sys.exit(__doc__)
