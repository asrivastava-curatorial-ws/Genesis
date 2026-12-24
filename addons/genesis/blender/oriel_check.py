"""What Cycles can render on, on this computer, and how fast each is:

    python oriel_check.py -- result.json [--time] [--eevee]

Without --time it only lists the devices (a second or two). With it, the same
small scene is rendered on the best graphics card and on the processor, and
the seconds are written down. With --eevee, Eevee draws it too ("eevee_s", or
"eevee_note" when it could not). The result goes to result.json as it is found:

    {"state": "running"|"done"|"failed", "blender": "5.2.6",
     "devices": [{"type": "OPTIX", "name": "NVIDIA GeForce RTX 4070"}, ...],
     "best": "OPTIX", "gpu_s": 1.4, "cpu_s": 31.0, "note": "..."}
Part of Oriel, MIT licence.
"""
import json
import math
import os
import sys
import time
import traceback

import bpy

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
OUT = args[0]
R = {"state": "running", "blender": bpy.app.version_string, "devices": [], "best": "", "gpu_s": -1.0, "cpu_s": -1.0, "eevee_s": -1.0, "eevee_note": "", "note": "Looking for graphics cards…"}
ORDER = ("OPTIX", "CUDA", "HIP", "ONEAPI", "METAL")
SIZE = (640, 360)
SAMPLES = 96


def save():
    tmp = OUT + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(R, f)
    for i in range(40):
        try:
            os.replace(tmp, OUT)
            return
        except PermissionError:
            time.sleep(0.01 + 0.005 * i)


def prefs():
    return bpy.context.preferences.addons["cycles"].preferences


def look():
    p = prefs()
    for kind in ORDER:
        try:
            p.compute_device_type = kind
        except Exception:
            continue
        try:
            p.refresh_devices()
        except Exception:
            pass
        for d in p.devices:
            if d.type == kind and not any(x["type"] == kind and x["name"] == d.name for x in R["devices"]):
                R["devices"].append({"type": kind, "name": d.name})
        if not R["best"] and any(x["type"] == kind for x in R["devices"]):
            R["best"] = kind


def scene():
    """A corner of a room: a floor, a wall, glossy, glass and matt things, a lamp and a sky."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.render.resolution_x, sc.render.resolution_y = SIZE
    sc.render.resolution_percentage = 100

    def mat(name, colour, rough=0.6, metal=0.0, glass=0.0):
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*colour, 1)
        b.inputs["Roughness"].default_value = rough
        b.inputs["Metallic"].default_value = metal
        if "Transmission Weight" in b.inputs:
            b.inputs["Transmission Weight"].default_value = glass
        return m

    def put(ob, m):
        ob.data.materials.append(m)

    bpy.ops.mesh.primitive_plane_add(size=12)
    put(bpy.context.object, mat("floor", (0.45, 0.33, 0.22), 0.35))
    bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 4, 4), rotation=(math.pi / 2, 0, 0))
    put(bpy.context.object, mat("wall", (0.75, 0.74, 0.7), 0.9))
    looks = [mat("a", (0.8, 0.2, 0.1), 0.4), mat("b", (0.9, 0.9, 0.9), 0.05, 1.0), mat("c", (1, 1, 1), 0.0, 0.0, 1.0), mat("d", (0.1, 0.3, 0.6), 0.2)]
    for i, m in enumerate(looks * 3):
        x = (i % 4) * 1.5 - 2.25
        y = (i // 4) * 1.6 - 1.2
        bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=0.55, location=(x, y, 0.55))
        bpy.ops.object.shade_smooth()
        put(bpy.context.object, m)
    lamp = bpy.data.lights.new("lamp", "AREA")
    lamp.energy = 260
    lamp.size = 2.0
    lo = bpy.data.objects.new("lamp", lamp)
    lo.location = (-3, -3, 5)
    lo.rotation_euler = (math.radians(40), 0, math.radians(-45))
    sc.collection.objects.link(lo)
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
    if bg:
        bg.inputs[0].default_value = (0.5, 0.65, 0.9, 1)
        bg.inputs[1].default_value = 0.6
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.location = (0, -7.2, 2.6)
    cam.rotation_euler = (math.radians(76), 0, 0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.cycles.use_adaptive_sampling = False
    sc.cycles.use_denoising = False
    sc.cycles.max_bounces = 8
    sc.render.image_settings.file_format = "PNG"
    sc.render.filepath = os.path.join(os.path.dirname(os.path.abspath(OUT)), "check.png")
    return sc


def render(sc, samples):
    sc.cycles.samples = samples
    t = time.time()
    bpy.ops.render.render(write_still=True)
    return time.time() - t


def main():
    look()
    save()
    if "--time" in args:
        sc = scene()
        p = prefs()
        if R["best"]:
            R["note"] = "Trying the graphics card (the first time, its programs are loaded)…"
            save()
            p.compute_device_type = R["best"]
            try:
                p.refresh_devices()
            except Exception:
                pass
            for d in p.devices:
                d.use = d.type == R["best"]
            sc.cycles.device = "GPU"
            render(sc, 1)
            R["gpu_s"] = round(render(sc, SAMPLES), 2)
            save()
        R["note"] = "Trying the processor…"
        save()
        sc.cycles.device = "CPU"
        # A quarter of the work, and four times the time: the processor is not kept busy for long.
        render(sc, 1)
        R["cpu_s"] = round(render(sc, SAMPLES // 4) * 4.0, 2)
    if "--eevee" in args:
        R["note"] = "Trying Eevee…"
        save()
        sc = scene()
        sc.render.engine = "BLENDER_EEVEE"
        sc.eevee.taa_render_samples = 16
        path = sc.render.filepath
        if os.path.exists(path):
            os.remove(path)
        try:
            t = time.time()
            bpy.ops.render.render(write_still=True)
            took = round(time.time() - t, 2)
            img = bpy.data.images.load(path)
            px = [img.pixels[i] for i in range(0, len(img.pixels), 4099)]
            if max(px) - min(px) < 0.02:
                R["eevee_note"] = "its picture came out empty"
            else:
                R["eevee_s"] = took
        except Exception as e:
            R["eevee_note"] = str(e).strip() or type(e).__name__
    R["state"] = "done"
    R["note"] = ""
    save()


try:
    main()
except Exception as e:
    traceback.print_exc()
    R["state"] = "failed"
    R["note"] = "%s: %s" % (type(e).__name__, e)
    save()
if sys.stdout:
    sys.stdout.flush()
os._exit(0)
