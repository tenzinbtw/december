"""Shared chibi rig + PS1-style stepped animations for the December cast.

Usage (headless, `pip install bpy`):
    python3 rig.py <in.glb> <out.glb> [--preview <dir>]

Every character is built from separate rigid parts (head, sleeves, legs...).
This script imports a character .glb, adds one shared skeleton
(root > hips > spine > head, spine > arm_L/R, hips > leg_L/R > foot_L/R), binds each
part 100% to one bone (rigid segments, like PS1 games), and keys two looping
actions with CONSTANT interpolation (= choppy, low frame rate):
    idle  6 fps, 2 s breathing/settle loop
    walk 12 fps, 8-frame cycle (two hops)
    fight 8 fps, fists-up boxer bounce
    warm  6 fps, hands out to the fire
    guard 4 fps, fists lowered, calming down after the fight pose
    peer  4 fps, bent over looking down at the ground
    jump  2 held poses (pushed off the left foot / the right foot)
Glb keys come out as baked linear pairs; the game sets them to NEAREST and trims
the extra end frame (see CharacterModel._setup_anims).
Joint positions are measured from the character's own parts, so the same
script fits every chibi in the cast.  Parts are matched by name; see RULES.
"""
import bpy, sys, math, os
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
SRC, DST = argv[0], argv[1]
PREVIEW = argv[argv.index("--preview") + 1] if "--preview" in argv else None

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
S = bpy.context.scene
meshes = [o for o in S.objects if o.type == 'MESH']
top = [o for o in S.objects if o.parent is None][0]


def bounds(objs):
    ws = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    return Vector([min(w[i] for w in ws) for i in range(3)]), Vector([max(w[i] for w in ws) for i in range(3)])


def side(o):
    n = o.name.split(".")[0]
    if n.endswith("_L"): return "L"
    if n.endswith("_R"): return "R"
    mn, mx = bounds([o])
    return "L" if (mn.x + mx.x) < 0 else "R"


# --- which bone each part follows (first matching keyword wins) ---
RULES = [
    ("foot", ["shoe", "boot", "sneaker", "oxford", "trainer", "pulltab", "sock", "foot", "feet", "sole"]),
    ("leg",  ["leg", "jeans", "pants", "cargo", "trouser"]),
    ("arm",  ["sleeve", "paw", "claw", "glove", "cuff", "hand", "ring", "finger"]),
    ("head", ["head", "face", "ear", "muzzle", "nose", "quill", "glasses", "eye", "brow", "beanie",
              "cap", "brim", "hat", "whisker", "tuft", "hair", "mane", "fur_head"]),
    ("hips", ["hips", "tail", "belt"]),
]


def bone_for(o):
    n = o.name.split(".")[0].lower()
    for bone, keys in RULES:
        if any(k in n for k in keys):
            return bone + ("_" + side(o) if bone in ("leg", "arm", "foot") else "")
    return "spine"   # torso, jacket, collar, bag, straps, pouch...


assign = {o: bone_for(o) for o in meshes}

# --- measure joints from the parts ---
def parts(prefix):
    return [o for o, b in assign.items() if b.startswith(prefix)]

head_mn, head_mx = bounds(parts("head"))
neck_z = head_mn.z + 0.02
legs = parts("leg")
leg_mn, leg_mx = bounds(legs)
hip_z = leg_mx.z - 0.04
foot_mn, foot_mx = bounds(parts("foot"))
ankle_z = foot_mx.z - 0.05
arm_L = [o for o, b in assign.items() if b == "arm_L"]
arm_R = [o for o, b in assign.items() if b == "arm_R"]
shoulder = {}
for s, objs in (("L", arm_L), ("R", arm_R)):
    mn, mx = bounds(objs)
    inner = mn.x if s == "R" else mx.x   # x edge nearest the body
    shoulder[s] = Vector((inner + (0.05 if s == "R" else -0.05), (mn.y + mx.y) / 2, mx.z - 0.05))
hip_x = {}
for s in "LR":
    objs = [o for o, b in assign.items() if b == "leg_" + s]
    mn, mx = bounds(objs)
    hip_x[s] = Vector(((mn.x + mx.x) / 2, 0, hip_z))
ankle = {s: Vector((hip_x[s].x, 0, ankle_z)) for s in "LR"}
spine_z = hip_z + 0.05
print("joints: neck %.2f hip %.2f shoulders %s %s" % (neck_z, hip_z, tuple(shoulder["L"]), tuple(shoulder["R"])))

# --- armature ---
arm_data = bpy.data.armatures.new("Rig")
rig = bpy.data.objects.new("Rig", arm_data)
S.collection.objects.link(rig)
rig.parent = top
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones


def bone(name, head, parent=None, length=0.08):
    b = eb.new(name)
    b.head = head
    b.tail = head + Vector((0, 0, length))   # all bones point up: local X = world X
    b.roll = 0
    if parent:
        b.parent = eb[parent]
    return b

bone("root", Vector((0, 0, 0)))
bone("hips", Vector((0, 0, hip_z)), "root")
bone("spine", Vector((0, 0, spine_z)), "hips")
bone("head", Vector((0, 0, neck_z)), "spine", 0.15)
for s in "LR":
    bone("arm_" + s, shoulder[s], "spine")
    bone("leg_" + s, hip_x[s], "hips")
    bone("foot_" + s, ankle[s], "leg_" + s)
bpy.ops.object.mode_set(mode='OBJECT')

# --- bind every part rigidly to its bone ---
for o, b in assign.items():
    mw = o.matrix_world.copy()
    o.parent = rig
    o.matrix_world = mw
    vg = o.vertex_groups.new(name=b)
    vg.add(range(len(o.data.vertices)), 1.0, 'REPLACE')
    m = o.modifiers.new("Armature", 'ARMATURE')
    m.object = rig
    print(f"  {o.name:14s} -> {b}")

# --- animations ---
D = math.radians
pb = rig.pose.bones
for p in pb:
    p.rotation_mode = 'XYZ'


def key_pose(action_frame, pose):
    for p in pb:
        p.rotation_euler = (0, 0, 0)
        p.location = (0, 0, 0)
        p.scale = (1, 1, 1)
    for name, v in pose.items():
        pb[name].rotation_euler = v[0]
        pb[name].location = v[1]
        if len(v) > 2:
            pb[name].scale = v[2]
    for p in pb:
        p.keyframe_insert("rotation_euler", frame=action_frame)
        p.keyframe_insert("location", frame=action_frame)
        p.keyframe_insert("scale", frame=action_frame)


def make_action(name, frames, fps_step, pose_fn):
    act = bpy.data.actions.new(name)
    rig.animation_data_create()
    rig.animation_data.action = act
    for i in range(frames + 1):          # last key = first key, so the loop closes
        key_pose(1 + i * fps_step, pose_fn(i % frames))
    for fc in _fcurves(act):
        for k in fc.keyframe_points:
            k.interpolation = 'CONSTANT'
    tr = rig.animation_data.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, 1, act)
    rig.animation_data.action = None
    return act


def _fcurves(act):
    if hasattr(act, "fcurves") and len(getattr(act, "fcurves")):
        return act.fcurves
    out = []   # Blender 4.4+/5.x layered actions
    for layer in act.layers:
        for strip in layer.strips:
            for cb in strip.channelbags:
                out.extend(cb.fcurves)
    return out

# Blender bone space: rotating a bone about local X swings it forward/back.
# walk: a skippy hop-step. 8 frames per cycle at 12 fps = two hops.
# Each hop: 0 land (squash), 1 push off (stretch), 2 airtime peak, 3 coming down.
# root bone sits at the feet, so scaling it squashes the whole body onto the ground.
HOP = [  # (height m, squash xz, stretch y, lead leg deg, trail leg deg, lead foot, lean deg)
    (0.000, 1.05, 0.91, 22, -20, -10, 6),
    (0.060, 0.96, 1.07, 38, -12, -24, 3),
    (0.115, 1.00, 1.02, 32, -26, -14, 0),
    (0.050, 1.00, 1.00, 26, -24, -4, 4),
]

def walk(i):
    h, sq, st, lead, trail, lead_foot, lean = HOP[i % 4]
    left_leads = i < 4               # first hop the left leg leads, then the right
    sgn = 1 if left_leads else -1
    leg_L, leg_R = (lead, trail) if left_leads else (trail, lead)
    foot_L, foot_R = (lead_foot, -trail * 0.6) if left_leads else (-trail * 0.6, lead_foot)
    arm = 34 if i % 4 in (1, 2) else 22   # arms fling higher in the air
    return {
        "root":  ((0, 0, 0), (0, h, 0), (sq, st, sq)),     # bone local Y = world up
        "hips":  ((D(lean * 0.5), 0, D(7) * sgn), (0, 0, 0)),
        "spine": ((D(lean), D(-6) * sgn, 0), (0, 0, 0)),
        "head":  ((D(-lean * 0.8) + D(4 if i % 4 == 0 else 0), D(4) * sgn, D(3) * sgn), (0, 0, 0)),
        "leg_L": ((D(-leg_L), 0, 0), (0, 0, 0)),
        "leg_R": ((D(-leg_R), 0, 0), (0, 0, 0)),
        "foot_L": ((D(-foot_L), 0, 0), (0, 0, 0)),
        "foot_R": ((D(-foot_R), 0, 0), (0, 0, 0)),
        "arm_L": ((D(arm) * sgn, 0, D(-10)), (0, 0, 0)),
        "arm_R": ((D(-arm) * sgn, 0, D(10)), (0, 0, 0)),
    }

# idle: 12 frames at 6 fps (2 s): breathe, settle, small head tilt
def idle(i):
    p = i / 12 * 2 * math.pi
    s = math.sin(p)
    return {
        "root":  ((0, 0, 0), (0, -0.008 * (1 + s) * 0.5, 0)),
        "spine": ((D(-1.5) * s, 0, 0), (0, 0, 0)),
        "head":  ((D(1.5) * s, 0, D(3) * math.sin(p * 0.5 + 1)), (0, 0, 0)),
        "arm_L": ((D(2) * s, 0, D(-4) - D(2) * s), (0, 0, 0)),
        "arm_R": ((D(2) * s, 0, D(4) + D(2) * s), (0, 0, 0)),
    }

# fight: fists up, wide stance, small boxer bounce. 4 frames at 8 fps.
def fight(i):
    up = i % 2          # 0 low, 1 high
    return {
        "root":  ((0, 0, 0), (0, -0.03 + 0.03 * up, 0), (1.03 - 0.03 * up, 0.95 + 0.05 * up, 1.03 - 0.03 * up)),
        "hips":  ((D(8), 0, D(4) if i < 2 else D(-4)), (0, 0, 0)),
        "spine": ((D(10), 0, 0), (0, 0, 0)),
        "head":  ((D(-6), 0, 0), (0, 0, 0)),
        "arm_L": ((D(-120), D(-8), D(-34)), (0, 0, 0)),
        "arm_R": ((D(-104), D(8), D(34)), (0, 0, 0)),
        "leg_L": ((D(-14), 0, D(-12)), (0, 0, 0)),
        "leg_R": ((D(16), 0, D(12)), (0, 0, 0)),
        "foot_L": ((D(14), 0, D(12)), (0, 0, 0)),
        "foot_R": ((D(-16), 0, D(-12)), (0, 0, 0)),
    }

# warm: hands held out to a fire, rubbing them together now and then. 8 frames at 6 fps.
def warm(i):
    rub = [0, 1, -1, 1, 0, 0, 0, 0][i]   # quick rub, then hold
    lean = [0, 0, 0, 0, 1, 1, 0, 0][i]
    return {
        "root":  ((0, 0, 0), (0, -0.006 * lean, 0)),
        "spine": ((D(8 + 2 * lean), 0, 0), (0, 0, 0)),
        "head":  ((D(4), 0, 0), (0, 0, 0)),
        "arm_L": ((D(-72), D(4) * rub, D(-16) + D(6) * rub), (0, 0, 0)),
        "arm_R": ((D(-72), D(4) * rub, D(16) + D(6) * rub), (0, 0, 0)),
    }

# guard: calming down after the fight pose: fists lowered to the chest, no bounce,
# just a slow breath. 4 frames at 4 fps.
def guard(i):
    b = [0, 1, 1, 0][i]
    return {
        "root":  ((0, 0, 0), (0, -0.004 * b, 0)),
        "spine": ((D(4 + b), 0, 0), (0, 0, 0)),
        "arm_L": ((D(-70), D(-4), D(-22)), (0, 0, 0)),
        "arm_R": ((D(-60), D(4), D(22)), (0, 0, 0)),
        "leg_L": ((D(-6), 0, D(-5)), (0, 0, 0)),
        "leg_R": ((D(6), 0, D(5)), (0, 0, 0)),
        "foot_L": ((D(6), 0, D(5)), (0, 0, 0)),
        "foot_R": ((D(-6), 0, D(-5)), (0, 0, 0)),
    }

# peer: bent over looking down at something on the ground (hands toward knees). 2 frames at 4 fps.
def peer(i):
    return {
        "hips":  ((D(12), 0, 0), (0, 0, 0)),
        "spine": ((D(28 + 2 * i), 0, 0), (0, 0, 0)),
        "head":  ((D(30), 0, D(6)), (0, 0, 0)),
        "arm_L": ((D(-30), 0, D(12)), (0, 0, 0)),
        "arm_R": ((D(-30), 0, D(-12)), (0, 0, 0)),
    }

# jump: the in-the-air pose, held (not looped) while airborne. 2 frames:
# 0 = pushed off the LEFT foot (left leg trails down, right knee drives up),
# 1 = pushed off the RIGHT foot. Opposite arm swings forward, body tips a
# touch toward the trailing leg; the head stays level.
def jump(i):
    sgn = 1 if i == 0 else -1          # +1: left foot pushed off
    up_leg, down_leg = ("leg_R", "leg_L") if i == 0 else ("leg_L", "leg_R")
    up_foot, down_foot = ("foot_R", "foot_L") if i == 0 else ("foot_L", "foot_R")
    fwd_arm, back_arm = ("arm_L", "arm_R") if i == 0 else ("arm_R", "arm_L")
    side = {"arm_L": -1, "arm_R": 1}
    return {
        "root":  ((0, 0, 0), (0, 0, 0), (0.97, 1.05, 0.97)),
        "hips":  ((D(4), 0, D(5) * sgn), (0, 0, 0)),
        "spine": ((D(-3), 0, D(3) * sgn), (0, 0, 0)),
        "head":  ((D(2), 0, D(-6) * sgn), (0, 0, 0)),
        up_leg:   ((D(-48), 0, 0), (0, 0, 0)),
        up_foot:  ((D(34), 0, 0), (0, 0, 0)),
        down_leg: ((D(14), 0, 0), (0, 0, 0)),
        down_foot: ((D(-12), 0, 0), (0, 0, 0)),
        fwd_arm:  ((D(-48), 0, D(-24) * side[fwd_arm] * -1), (0, 0, 0)),
        back_arm: ((D(30), 0, D(-24) * side[back_arm] * -1), (0, 0, 0)),
    }

FPS = 24
S.render.fps = FPS
make_action("idle", 12, FPS // 6, idle)
make_action("walk", 8, FPS // 12, walk)
make_action("fight", 4, FPS // 8, fight)
make_action("warm", 8, FPS // 6, warm)
make_action("guard", 4, FPS // 4, guard)
make_action("peer", 2, FPS // 4, peer)
make_action("jump", 2, FPS // 4, jump)

bpy.ops.object.select_all(action='DESELECT')
for o in S.objects:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=DST, export_animations=True, export_animation_mode='NLA_TRACKS',
                          export_force_sampling=False, export_optimize_animation_size=False,
                          export_def_bones=False, export_lights=False)
print("wrote", DST)

if PREVIEW:
    # contact sheet of walk frames from the side and 3/4 views (Eevee, flat light)
    os.makedirs(PREVIEW, exist_ok=True)
    S.render.engine = 'BLENDER_WORKBENCH'
    S.display.shading.light = 'FLAT'
    S.display.shading.color_type = 'TEXTURE'
    S.render.resolution_x = 320; S.render.resolution_y = 400
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    S.collection.objects.link(cam); S.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 1.6
    rig.animation_data.action = bpy.data.actions["walk"]
    for t in rig.animation_data.nla_tracks: t.mute = True
    views = {"side": (-3, 0, 0.65), "front": (0, -3, 0.65), "back34": (2.2, 2.2, 0.9), "front34": (-2.2, -2.2, 0.9)}
    for vname, loc in views.items():
        cam.location = loc
        d = Vector((0, 0, 0.62)) - Vector(loc)
        cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
        for f in range(8):
            S.frame_set(1 + f * (FPS // 12))
            S.render.filepath = os.path.join(PREVIEW, f"walk_{vname}_{f}.png")
            bpy.ops.render.render(write_still=True)
