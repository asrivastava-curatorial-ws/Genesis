"""Fixtures for tests/app/online_tests.gd: a stand-in for Poly Haven's API
(lists, file trees with MD5s) and the small files it points at. With "many",
eight of each kind and 130 ambientCG materials (on two pages), for
tests/app/library_tests.gd.
    python3 tests/make_online_fixtures.py <folder> <port> [many]"""
import hashlib
import json
import os
import struct
import sys
import zipfile
import zlib

root, port = sys.argv[1], int(sys.argv[2])
files = os.path.join(root, "files")
os.makedirs(files, exist_ok=True)
base = "http://127.0.0.1:%d/files/" % port


def png(path, rgb, size=8):
    raw = b"".join(b"\0" + bytes(rgb) * size for _ in range(size))
    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    data = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0)) + \
        chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
    open(path, "wb").write(data)


def entry(name):
    p = os.path.join(files, name)
    d = open(p, "rb").read()
    return {"url": base + name, "md5": hashlib.md5(d).hexdigest(), "size": len(d)}


# A sky: a tiny Radiance HDR (header, then flat RGBE scanlines).
hdr = b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y 4 +X 8\n" + bytes([128, 128, 160, 129]) * 32
open(os.path.join(files, "test_sky_2k.hdr"), "wb").write(hdr)
# A material's maps.
png(os.path.join(files, "test_brick_diff_2k.png"), (150, 60, 40))
png(os.path.join(files, "test_brick_nor_gl_2k.png"), (128, 128, 255))
png(os.path.join(files, "test_brick_rough_2k.png"), (200, 200, 200))
for t in ("test_sky", "test_brick", "test_chair"):
    png(os.path.join(files, t + ".png"), (90, 90, 90), 16)
# A model: one triangle, glTF with its buffer and a texture beside it.
tri = struct.pack("<9f", 0, 0, 0, 1, 0, 0, 0, 1, 0)
open(os.path.join(files, "test_chair.bin"), "wb").write(tri)
png(os.path.join(files, "test_chair_diff.png"), (120, 80, 50))
gltf = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "chair"}],
        "meshes": [{"primitives": [{"attributes": {"POSITION": 0}, "material": 0}]}],
        "materials": [{"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}}}],
        "textures": [{"source": 0}], "images": [{"uri": "textures/test_chair_diff.png"}],
        "buffers": [{"uri": "test_chair.bin", "byteLength": 36}],
        "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": 36}],
        "accessors": [{"bufferView": 0, "componentType": 5126, "count": 3, "type": "VEC3", "min": [0, 0, 0], "max": [1, 1, 0]}]}
open(os.path.join(files, "test_chair_2k.gltf"), "w").write(json.dumps(gltf))

lists = {
    "hdris": {"test_sky": {"name": "Test sky", "categories": ["skies", "outdoor"], "tags": ["clear"], "authors": {"A. Tester": "All"}, "download_count": 5}},
    "textures": {"test_brick": {"name": "Test brick", "categories": ["brick", "wall"], "tags": ["red"], "authors": {"B. Tester": "All"}, "download_count": 9, "dimensions": [2000, 2000]}},
    "models": {"test_chair": {"name": "Test chair", "categories": ["furniture", "seating"], "tags": ["wood"], "authors": {"C. Tester": "All"}, "download_count": 7}},
}
for t, d in lists.items():
    json.dump(d, open(os.path.join(files, "ph_assets_%s.json" % t), "w"))
json.dump({"hdri": {"2k": {"hdr": entry("test_sky_2k.hdr")}}}, open(os.path.join(files, "ph_files_test_sky.json"), "w"))
json.dump({"Diffuse": {"2k": {"png": entry("test_brick_diff_2k.png")}}, "nor_gl": {"2k": {"png": entry("test_brick_nor_gl_2k.png")}},
           "Rough": {"2k": {"png": entry("test_brick_rough_2k.png")}}}, open(os.path.join(files, "ph_files_test_brick.json"), "w"))
g = entry("test_chair_2k.gltf")
g["include"] = {"test_chair.bin": entry("test_chair.bin"), "textures/test_chair_diff.png": entry("test_chair_diff.png")}
json.dump({"gltf": {"2k": {"gltf": g}}}, open(os.path.join(files, "ph_files_test_chair.json"), "w"))

if len(sys.argv) > 3 and sys.argv[3] == "many":
    import shutil
    lists = {"hdris": {}, "textures": {}, "models": {}}
    for i in range(8):
        for kind, what, cats in (("hdris", "sky", ["skies"]), ("textures", "wall", ["brick"]), ("models", "chair", ["furniture"])):
            name = "many_%s_%d" % (what, i)
            lists[kind][name] = {"name": "%s %d" % (what.title(), i), "categories": cats, "tags": [], "authors": {"D. Tester": "All"}, "download_count": 100 - i}
            source = json.load(open(os.path.join(files, "ph_files_%s.json" % {"sky": "test_sky", "wall": "test_brick", "chair": "test_chair"}[what])))
            # Each has files of its own, so each is fetched.
            text = json.dumps(source)
            for f in ("test_sky_2k.hdr", "test_brick_diff_2k.png", "test_brick_nor_gl_2k.png", "test_brick_rough_2k.png", "test_chair_2k.gltf"):
                if f in text:
                    shutil.copy(os.path.join(files, f), os.path.join(files, name + "_" + f))
                    text = text.replace("/files/" + f, "/files/" + name + "_" + f)
            open(os.path.join(files, "ph_files_%s.json" % name), "w").write(text)
    for t, d in lists.items():
        json.dump(d, open(os.path.join(files, "ph_assets_%s.json" % t), "w"))
    jpg = os.path.join(files, "acg.png")
    png(jpg, (90, 110, 130))
    for page in range(3):
        assets = []
        for i in range(page * 100, min((page + 1) * 100, 130)):
            name = "Many%03d" % i
            if i < 12 or i == 129:
                with zipfile.ZipFile(os.path.join(files, name + ".zip"), "w") as z:
                    for m in ("Color", "NormalGL", "Roughness"):
                        z.write(jpg, "%s_1K-JPG_%s.png" % (name, m))
            assets.append({"id": name, "title": name, "dimensions": {"width": 150, "height": 75, "depth": 0}, "tags": ["concrete"],
                           "downloads": [{"attributes": "1K-JPG", "url": base + name + ".zip"}, {"attributes": "2K-JPG", "url": base + name + ".zip"}]})
        json.dump({"assets": assets}, open(os.path.join(files, "acg_assets_%d.json" % page), "w"))
print("fixtures in", files)
