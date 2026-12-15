r"""
Blender 5.3.1 Stylized Fairytale Asset Generator for Starling Isles (Phase 2).
Generates cohesive, detailed, web-optimized GLB models for the Benchmark Trio:
  - Starlight Castle (exterior keep, clocktower, 6 spires, gatehouse, battlements, windows)
  - Castle Magic Fountain & Crystal
  - Castle Stone Drawbridge with chains & lanterns
  - Stardew Town half-timbered cottages (2 variants), Market Stall, Town Plaza & Arch
  - Windbell Plains detailed Windmill (with separate 'Blades' node for rotation)
  - Fairytale Oak & Alpine Pine stylized trees (gnarled roots + sculpted canopies)
  - Exploration Treasure Chest, Starlight Crystal Cluster, European Street Lantern

Run headless:
  D:\blender.exe --background --python D:\洛克王国\Windbell02\tools\generate_phase2_assets.py
"""

import os
import math
import random
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

OUT_DIR = r"D:\洛克王国\Windbell02\assets\models\phase2"
os.makedirs(OUT_DIR, exist_ok=True)


# ---------------------------------------------------------------------------
# Scene & Material Utilities (Blender 5.3.1 safe)
# ---------------------------------------------------------------------------

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def hex_to_rgba(hex_str):
    h = hex_str.lstrip("#")
    r = int(h[0:2], 16) / 255.0
    g = int(h[2:4], 16) / 255.0
    b = int(h[4:6], 16) / 255.0
    # sRGB to linear for Blender Principled BSDF
    def to_lin(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (to_lin(r), to_lin(g), to_lin(b), 1.0)


def make_mat(name, color_hex, roughness=0.82, metallic=0.0, emission_hex=None, emission_strength=0.0):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = hex_to_rgba(color_hex)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission_hex and emission_strength > 0.0:
            em_key = "Emission Color" if "Emission Color" in bsdf.inputs else "Emission"
            if em_key in bsdf.inputs:
                bsdf.inputs[em_key].default_value = hex_to_rgba(emission_hex)
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def export_glb(filename):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_normals=True,
        export_tangents=False,
    )
    print(f"[Phase2] Exported {path}")


# ---------------------------------------------------------------------------
# BMesh Multi-Material Builder (Clean beveled & architectural geometry)
# ---------------------------------------------------------------------------

class MeshBuilder:
    def __init__(self, name="Mesh"):
        self.name = name
        self.bm = bmesh.new()
        self.materials = []
        self.mat_map = {}

    def mat_idx(self, mat):
        if mat.name not in self.mat_map:
            self.mat_map[mat.name] = len(self.materials)
            self.materials.append(mat)
        return self.mat_map[mat.name]

    def _finish_geom(self, geom_verts, mat, smooth=False, xform=None):
        if xform is not None:
            bmesh.ops.transform(self.bm, matrix=xform, verts=geom_verts)
        m_i = self.mat_idx(mat)
        vset = set(geom_verts)
        for f in self.bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = m_i
                f.smooth = smooth

    def add_box(self, center, size, mat, rot=(0, 0, 0), bevel=0.0, smooth=False):
        res = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = res["verts"]
        scale_m = Matrix.Diagonal((size[0], size[1], size[2], 1.0))
        bmesh.ops.transform(self.bm, matrix=scale_m, verts=verts)
        if bevel > 0.0:
            vset = set(verts)
            edges = [e for e in self.bm.edges if e.verts[0] in vset and e.verts[1] in vset]
            bev = bmesh.ops.bevel(
                self.bm,
                geom=edges,
                offset=bevel,
                segments=1,
                affect="EDGES",
                clamp_overlap=True,
            )
            verts = [v for v in (set(verts) | set(bev.get("verts", []))) if v.is_valid]
        rot_m = Euler(rot, "XYZ").to_matrix().to_4x4()
        xf = Matrix.Translation(Vector(center)) @ rot_m
        self._finish_geom(verts, mat, smooth=smooth, xform=xf)

    def add_cone(self, center, r_bot, r_top, depth, segs, mat, rot=(0, 0, 0), smooth=True):
        res = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segs,
            radius1=max(0.001, r_bot),
            radius2=max(0.001, r_top),
            depth=depth,
        )
        verts = res["verts"]
        rot_m = Euler(rot, "XYZ").to_matrix().to_4x4()
        xf = Matrix.Translation(Vector(center)) @ rot_m
        self._finish_geom(verts, mat, smooth=smooth, xform=xf)

    def add_flared_spire(self, base_center, r_base, height, segs, mat, flare=1.22, rings=6):
        """Creates an authentic curved fairytale slate spire (flared eaves + slender peak)."""
        ring_verts = []
        bx, by, bz = base_center
        for i in range(rings + 1):
            t = i / float(rings)
            # Exponential fairytale curve: wide flared eaves tapering gracefully to tip
            r = r_base * ((1.0 - t) ** 1.48)
            if i == 0:
                r *= flare
            elif i == 1:
                r *= 0.98
            z = bz + height * t
            r = max(0.04, r)
            rv = []
            for s in range(segs):
                a = s * math.tau / segs
                v = self.bm.verts.new((bx + math.cos(a) * r, by + math.sin(a) * r, z))
                rv.append(v)
            ring_verts.append(rv)

        m_i = self.mat_idx(mat)
        # Side faces
        for i in range(rings):
            for s in range(segs):
                sn = (s + 1) % segs
                f = self.bm.faces.new((
                    ring_verts[i][s],
                    ring_verts[i][sn],
                    ring_verts[i + 1][sn],
                    ring_verts[i + 1][s],
                ))
                f.material_index = m_i
                f.smooth = True
        # Bottom cap & top tip
        bot_f = self.bm.faces.new(list(reversed(ring_verts[0])))
        bot_f.material_index = m_i
        bot_f.smooth = False
        tip_v = self.bm.verts.new((bx, by, bz + height + 0.15))
        for s in range(segs):
            sn = (s + 1) % segs
            f = self.bm.faces.new((ring_verts[-1][s], ring_verts[-1][sn], tip_v))
            f.material_index = m_i
            f.smooth = True

    def add_icosphere(self, center, scale, mat, subdiv=2, wobble=0.0, seed=1, smooth=True):
        res = bmesh.ops.create_icosphere(self.bm, subdivisions=subdiv, radius=1.0)
        verts = res["verts"]
        rng = random.Random(seed)
        if wobble > 0.0:
            for v in verts:
                n = 1.0 + rng.uniform(-wobble, wobble)
                v.co *= n
        scale_m = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
        xf = Matrix.Translation(Vector(center)) @ scale_m
        self._finish_geom(verts, mat, smooth=smooth, xform=xf)

    def add_ring(self, center, r_major, r_minor, seg_major, seg_minor, mat, rot=(0, 0, 0), smooth=True):
        rot_m = Euler(rot, "XYZ").to_matrix().to_4x4()
        xf = Matrix.Translation(Vector(center)) @ rot_m
        rings = []
        for i in range(seg_major):
            theta = i * math.tau / seg_major
            ct, st = math.cos(theta), math.sin(theta)
            rv = []
            for j in range(seg_minor):
                phi = j * math.tau / seg_minor
                cp, sp = math.cos(phi), math.sin(phi)
                rr = r_major + r_minor * cp
                local = Vector((rr * ct, rr * st, r_minor * sp))
                rv.append(self.bm.verts.new(xf @ local))
            rings.append(rv)
        m_i = self.mat_idx(mat)
        for i in range(seg_major):
            inext = (i + 1) % seg_major
            for j in range(seg_minor):
                jnext = (j + 1) % seg_minor
                f = self.bm.faces.new((rings[i][j], rings[inext][j], rings[inext][jnext], rings[i][jnext]))
                f.material_index = m_i
                f.smooth = smooth

    def add_gable_roof(self, center, width, length, height, overhang, mat_roof, mat_trim, rot_z=0.0):
        """Detailed fairytale pitched gable roof with flared eaves and bargeboard trim."""
        cx, cy, cz = center
        hw = width * 0.5 + overhang
        hl = length * 0.5 + overhang
        rot_m = Euler((0, 0, rot_z), "XYZ").to_matrix().to_4x4()
        xf = Matrix.Translation(Vector((cx, cy, cz))) @ rot_m

        # Slightly flared profile (5 points across X)
        prof = [
            (-hw, -0.18),
            (-hw * 0.58, height * 0.42),
            (0.0, height),
            (hw * 0.58, height * 0.42),
            (hw, -0.18),
        ]
        thick = 0.24
        for side_y in [-hl, hl]:
            pass
        # Build extruded roof shell along Y (-hl .. +hl)
        front_top = [self.bm.verts.new(xf @ Vector((px, -hl, pz + thick))) for px, pz in prof]
        back_top = [self.bm.verts.new(xf @ Vector((px, hl, pz + thick))) for px, pz in prof]
        front_bot = [self.bm.verts.new(xf @ Vector((px, -hl, pz))) for px, pz in prof]
        back_bot = [self.bm.verts.new(xf @ Vector((px, hl, pz))) for px, pz in prof]

        m_r = self.mat_idx(mat_roof)
        m_t = self.mat_idx(mat_trim)
        for i in range(len(prof) - 1):
            # Top roof slope
            f1 = self.bm.faces.new((front_top[i], back_top[i], back_top[i + 1], front_top[i + 1]))
            f1.material_index = m_r
            f1.smooth = False
            # Bottom eaves soffit
            f2 = self.bm.faces.new((front_bot[i + 1], back_bot[i + 1], back_bot[i], front_bot[i]))
            f2.material_index = m_t
            f2.smooth = False
            # Front & back trim fascia
            f3 = self.bm.faces.new((front_bot[i], front_top[i], front_top[i + 1], front_bot[i + 1]))
            f3.material_index = m_t
            f4 = self.bm.faces.new((back_bot[i + 1], back_top[i + 1], back_top[i], back_bot[i]))
            f4.material_index = m_t

        # Ridge beam cap
        self.add_box((cx, cy, cz + height + thick + 0.08), (0.32, length + overhang * 2.15, 0.28), mat_trim, rot=(0, 0, rot_z), bevel=0.04)

    def add_gothic_window(self, pos, normal_yaw, w, h, mat_frame, mat_glow):
        """Arched recessed fairytale window with stone surround, cross mullions & warm glass."""
        rot_m = Euler((0, 0, normal_yaw), "XYZ").to_matrix().to_4x4()
        base = Vector(pos)
        def loc(lx, ly, lz):
            return base + (rot_m @ Vector((lx, ly, lz)))
        # Outer stone frame & sill (facing -Y outward -> Godot +Z South)
        self.add_box(loc(0, -0.06, 0), (w + 0.34, 0.24, h + 0.30), mat_frame, rot=(0, 0, normal_yaw), bevel=0.04)
        self.add_box(loc(0, -0.16, -h * 0.5 - 0.16), (w + 0.52, 0.38, 0.20), mat_frame, rot=(0, 0, normal_yaw), bevel=0.03)
        # Pointed arch cap
        self.add_cone(loc(0, -0.08, h * 0.5 + w * 0.24), w * 0.56, 0.05, w * 0.52, 6, mat_frame, rot=(0, 0, normal_yaw), smooth=False)
        # Glowing glass pane
        self.add_box(loc(0, -0.17, 0), (w, 0.08, h), mat_glow, rot=(0, 0, normal_yaw))
        # Mullions
        self.add_box(loc(0, -0.22, 0), (0.10, 0.08, h + 0.04), mat_frame, rot=(0, 0, normal_yaw))
        self.add_box(loc(0, -0.22, h * 0.08), (w + 0.04, 0.08, 0.10), mat_frame, rot=(0, 0, normal_yaw))

    def build_object(self, parent=None, location=(0, 0, 0)):
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        mesh = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for m in self.materials:
            mesh.materials.append(m)
        obj = bpy.data.objects.new(self.name, mesh)
        obj.location = Vector(location)
        bpy.context.collection.objects.link(obj)
        if parent is not None:
            obj.parent = parent
        return obj


# ---------------------------------------------------------------------------
# Palette Factory (Cohesive Japanese Fairytale European Magic Colors)
# ---------------------------------------------------------------------------

def get_palette():
    return {
        "stone_white": make_mat("StoneWhite", "dcd8ce", roughness=0.88),
        "stone_warm": make_mat("StoneWarm", "cfc7b8", roughness=0.90),
        "stone_base": make_mat("StoneBase", "9d978e", roughness=0.92),
        "stone_trim": make_mat("StoneTrim", "eae6dc", roughness=0.82),
        "spire_indigo": make_mat("SpireIndigo", "434da8", roughness=0.68),
        "spire_violet": make_mat("SpireViolet", "5e4ea8", roughness=0.68),
        "gold": make_mat("RoyalGold", "e8b84b", roughness=0.35, metallic=0.55),
        "gold_glow": make_mat("GoldGlow", "ffd96b", roughness=0.3, metallic=0.3, emission_hex="ffd25a", emission_strength=0.9),
        "win_glow": make_mat("WindowGlow", "ffe28f", roughness=0.25, emission_hex="ffca58", emission_strength=1.35),
        "crystal": make_mat("StarCrystal", "6be8ff", roughness=0.18, emission_hex="5de2ff", emission_strength=1.6),
        "water": make_mat("FountainWater", "3ac5de", roughness=0.15, emission_hex="4ad2eb", emission_strength=0.35),
        "plaster": make_mat("PlasterCream", "f0e2c2", roughness=0.88),
        "timber": make_mat("TimberOak", "6a4332", roughness=0.86),
        "timber_light": make_mat("TimberLight", "9e6d47", roughness=0.85),
        "roof_teal": make_mat("RoofTeal", "2d7c82", roughness=0.72),
        "roof_coral": make_mat("RoofCoral", "c95742", roughness=0.72),
        "roof_terra": make_mat("RoofTerra", "c7593e", roughness=0.74),
        "cloth_white": make_mat("ClothCream", "f4ebd2", roughness=0.9),
        "cloth_red": make_mat("ClothCoral", "d95b45", roughness=0.88),
        "iron": make_mat("WroughtIron", "343d48", roughness=0.5, metallic=0.65),
        "leaf_bright": make_mat("LeafBright", "5cb548", roughness=0.85),
        "leaf_mid": make_mat("LeafMid", "3b8f44", roughness=0.88),
        "leaf_deep": make_mat("LeafDeep", "246848", roughness=0.90),
        "pine_top": make_mat("PineTop", "2e8a73", roughness=0.86),
        "pine_deep": make_mat("PineDeep", "1d615c", roughness=0.90),
        "bark": make_mat("TreeBark", "664435", roughness=0.92),
        "flower_pink": make_mat("FlowerPink", "f28da8", roughness=0.8),
        "flower_gold": make_mat("FlowerGold", "ffd057", roughness=0.8),
        "chest_wood": make_mat("ChestWood", "7d492d", roughness=0.78),
        "gem_mint": make_mat("GemMint", "57f0c0", roughness=0.2, emission_hex="4cf5c0", emission_strength=1.4),
    }


# ---------------------------------------------------------------------------
# 1. Starlight Castle (Exterior Keep, Clocktower, 6 Spires, Gatehouse, Walls)
# Note: In Blender Z is Up, -Y faces South (maps to +Z South in Godot glTF Y-up).
#Wait: glTF export_yup=True maps Blender (+X, +Y, +Z) -> Godot (+X, +Z_up -> +Y, +Y -> -Z).
# So Blender -Y becomes Godot +Z (South, facing Stardew Town)!
# ---------------------------------------------------------------------------

def build_starlight_castle():
    clear_scene()
    P = get_palette()
    mb = MeshBuilder("StarlightCastle")

    # 1. Stepped octagonal foundation terrace + South grand steps
    mb.add_cone((0, 0, 1.5), 42.0, 40.5, 3.0, 16, P["stone_base"], smooth=False)
    mb.add_cone((0, 0, 3.3), 40.2, 39.6, 0.7, 16, P["stone_trim"], smooth=False)
    # Grand stair steps on South (-Y)
    for step in range(5):
        mb.add_box((0, -39.0 - step * 1.1, 3.2 - step * 0.65), (12.0 + step * 0.9, 1.4, 0.65), P["stone_warm"], bevel=0.06)

    # 2. Perimeter curtain wall + battlements (leaving South Gate open)
    wall_r = 35.5
    segs = 12
    for i in range(segs):
        a0 = i * math.tau / segs
        a1 = (i + 1) * math.tau / segs
        amid = (a0 + a1) * 0.5
        wx = math.cos(amid) * wall_r
        wy = math.sin(amid) * wall_r
        # Skip South gate opening (around -Y, angle = -pi/2 = 3pi/2)
        if wy < -27.0 and abs(wx) < 13.0:
            continue
        seg_len = 2.0 * wall_r * math.sin(math.pi / segs) + 1.2
        yaw = amid + math.pi * 0.5
        mb.add_box((wx, wy, 7.5), (seg_len, 2.4, 9.0), P["stone_white"], rot=(0, 0, yaw), bevel=0.08)
        mb.add_box((wx, wy, 12.2), (seg_len + 0.2, 2.9, 0.7), P["stone_trim"], rot=(0, 0, yaw))
        # Battlement crenellations
        for k in range(-3, 4):
            offset = Vector((k * (seg_len / 7.5), 0.75, 13.1))
            rot_m = Euler((0, 0, yaw), "XYZ").to_matrix()
            mp = Vector((wx, wy, 0)) + rot_m @ offset
            mb.add_box((mp.x, mp.y, mp.z), (1.3, 1.0, 1.3), P["stone_trim"], rot=(0, 0, yaw), bevel=0.04)

    # 3. South Royal Gatehouse (facing -Y -> Godot +Z South)
    gate_y = -32.0
    for s in [-1.0, 1.0]:
        # Twin octagonal gate towers
        gx = s * 9.5
        mb.add_cone((gx, gate_y, 12.5), 5.0, 4.6, 19.0, 8, P["stone_white"], smooth=False)
        mb.add_cone((gx, gate_y, 22.3), 5.3, 5.1, 1.2, 8, P["stone_trim"], smooth=False)
        mb.add_flared_spire((gx, gate_y, 22.8), 5.2, 14.5, 8, P["spire_indigo"], flare=1.18)
        mb.add_cone((gx, gate_y, 38.6), 0.25, 0.05, 3.0, 6, P["gold"])
        mb.add_icosphere((gx, gate_y, 37.6), (0.65, 0.65, 0.65), P["gold_glow"], subdiv=1)
        mb.add_gothic_window((gx, gate_y - 4.7, 15.0), 0.0, 1.6, 3.4, P["stone_trim"], P["win_glow"])
    # Gatehouse bridge span & recessed gothic portal (future Castle Interior entry!)
    mb.add_box((0, gate_y, 15.2), (14.5, 6.2, 7.2), P["stone_white"], bevel=0.12)
    mb.add_box((0, gate_y, 19.2), (15.2, 6.8, 0.9), P["stone_trim"], bevel=0.06)
    # Recessed gothic doorway arch pillars & golden crest
    for s in [-1.0, 1.0]:
        mb.add_box((s * 4.4, gate_y - 2.6, 7.5), (1.8, 1.8, 9.2), P["stone_trim"], bevel=0.06)
    mb.add_box((0, gate_y - 3.2, 14.8), (3.8, 0.5, 3.8), P["gold"], rot=(0, math.pi * 0.25, 0), bevel=0.05)
    mb.add_icosphere((0, gate_y - 3.5, 14.8), (1.0, 0.35, 1.0), P["crystal"], subdiv=1)

    # 4. Grand Royal Keep (multi-tiered fairytale palace in northern half of courtyard)
    keep_y = 8.0
    mb.add_box((0, keep_y, 13.0), (36.0, 24.0, 20.0), P["stone_white"], bevel=0.18)
    mb.add_box((0, keep_y, 23.4), (37.0, 25.0, 1.1), P["stone_trim"], bevel=0.08)
    # Upper Royal Hall & pitched slate roof
    mb.add_box((0, keep_y + 1.0, 29.5), (24.0, 16.0, 13.0), P["stone_white"], bevel=0.16)
    mb.add_gable_roof((0, keep_y + 1.0, 36.0), 24.6, 16.6, 9.5, 1.4, P["spire_violet"], P["gold"])

    # Gothic windows along South Keep facade
    for wx in [-12.0, -6.0, 0.0, 6.0, 12.0]:
        mb.add_gothic_window((wx, keep_y - 12.0, 14.5), 0.0, 2.2, 5.0, P["stone_trim"], P["win_glow"])
    for wx in [-7.0, 0.0, 7.0]:
        mb.add_gothic_window((wx, keep_y - 7.0, 29.5), 0.0, 2.0, 4.4, P["stone_trim"], P["win_glow"])

    # Side Royal Wings (West & East galleries)
    for s in [-1.0, 1.0]:
        mb.add_box((s * 21.5, keep_y - 4.0, 11.5), (10.0, 15.0, 16.0), P["stone_warm"], bevel=0.12)
        mb.add_gable_roof((s * 21.5, keep_y - 4.0, 19.5), 10.6, 15.4, 6.5, 1.0, P["spire_indigo"], P["stone_trim"], rot_z=math.pi * 0.5)
        mb.add_gothic_window((s * 21.5, keep_y - 11.5, 12.5), 0.0, 2.0, 4.2, P["stone_trim"], P["win_glow"])

    # 5. Central Grand Clocktower (Rising to +74m!)
    ct_y = keep_y + 2.0
    mb.add_cone((0, ct_y, 33.0), 8.2, 7.0, 36.0, 12, P["stone_white"], smooth=True)
    # Stone corbel gallery collar
    mb.add_cone((0, ct_y, 50.8), 7.2, 8.6, 2.4, 12, P["stone_trim"], smooth=False)
    mb.add_cone((0, ct_y, 52.8), 8.8, 8.8, 1.4, 12, P["gold"], smooth=False)
    # Belfry open column tier
    for i in range(8):
        a = i * math.tau / 8.0
        mb.add_cone((math.cos(a) * 6.4, ct_y + math.sin(a) * 6.4, 56.5), 0.75, 0.7, 6.2, 8, P["stone_trim"])
    mb.add_cone((0, ct_y, 56.5), 5.0, 5.0, 5.8, 12, P["win_glow"])
    # Grand Flared Fairytale Main Spire + Golden Astrolabe Finial
    mb.add_flared_spire((0, ct_y, 59.2), 8.2, 23.0, 12, P["spire_indigo"], flare=1.22, rings=7)
    mb.add_cone((0, ct_y, 84.5), 0.35, 0.05, 5.5, 8, P["gold"])
    mb.add_ring((0, ct_y, 83.2), 2.0, 0.22, 16, 6, P["gold_glow"], rot=(math.pi * 0.5, 0, 0))
    mb.add_ring((0, ct_y, 83.2), 2.0, 0.22, 16, 6, P["gold_glow"], rot=(math.pi * 0.5, 0, math.pi * 0.5))
    # 4 Golden Clock Faces
    for ang in [0.0, math.pi * 0.5, math.pi, math.pi * 1.5]:
        cx = math.sin(ang) * 7.35
        cy = ct_y - math.cos(ang) * 7.35
        mb.add_cone((cx, cy, 45.5), 3.3, 3.3, 0.5, 16, P["gold"], rot=(math.pi * 0.5, 0, ang))
        mb.add_cone((cx * 1.03, ct_y - math.cos(ang) * 7.55, 45.5), 2.75, 2.75, 0.25, 16, P["win_glow"], rot=(math.pi * 0.5, 0, ang))

    # 6. Six Asymmetric Fairy Turrets framing the silhouette
    turrets = [
        (-22.0, 16.0, 5.2, 34.0, 17.0, P["spire_violet"]),
        (22.0, 16.0, 5.2, 34.0, 17.0, P["spire_violet"]),
        (-28.0, -4.0, 4.4, 24.0, 14.0, P["spire_indigo"]),
        (28.0, -4.0, 4.4, 24.0, 14.0, P["spire_indigo"]),
        (-13.5, 22.0, 4.0, 40.0, 16.0, P["spire_indigo"]),
        (13.5, 22.0, 4.0, 40.0, 16.0, P["spire_violet"]),
    ]
    for tx, ty, tr, th, sh, smat in turrets:
        mb.add_cone((tx, ty, 3.0 + th * 0.5), tr * 1.06, tr * 0.96, th, 10, P["stone_white"], smooth=True)
        mb.add_cone((tx, ty, 3.0 + th + 0.8), tr * 0.98, tr * 1.14, 1.8, 10, P["stone_trim"], smooth=False)
        mb.add_flared_spire((tx, ty, 3.0 + th + 1.5), tr * 1.12, sh, 10, smat, flare=1.20)
        mb.add_cone((tx, ty, 3.0 + th + 1.5 + sh + 1.6), 0.22, 0.04, 3.2, 6, P["gold"])
        mb.add_icosphere((tx, ty, 3.0 + th + 1.5 + sh + 0.5), (0.6, 0.6, 0.6), P["gold_glow"], subdiv=1)

    mb.build_object()
    export_glb("starlight_castle.glb")


# ---------------------------------------------------------------------------
# 2. Castle Fountain & Magic Crystal
# ---------------------------------------------------------------------------

def build_castle_fountain_crystal():
    clear_scene()
    P = get_palette()
    root = bpy.data.objects.new("CastleFountainRoot", None)
    bpy.context.collection.objects.link(root)

    mb = MeshBuilder("FountainBasin")
    mb.add_cone((0, 0, 0.45), 7.2, 6.8, 0.9, 16, P["stone_warm"], smooth=False)
    mb.add_cone((0, 0, 1.25), 6.2, 6.4, 1.1, 16, P["stone_trim"], smooth=False)
    mb.add_cone((0, 0, 1.55), 5.6, 5.6, 0.35, 16, P["water"], smooth=True)
    # Center sculpted pedestal + upper bowl
    mb.add_cone((0, 0, 2.7), 1.9, 1.2, 2.4, 12, P["stone_white"])
    mb.add_cone((0, 0, 4.1), 1.4, 3.1, 0.9, 12, P["stone_trim"])
    mb.add_cone((0, 0, 4.45), 2.7, 2.7, 0.25, 12, P["water"])
    # 8 Golden rim ornaments
    for i in range(8):
        a = i * math.tau / 8.0
        mb.add_icosphere((math.cos(a) * 6.3, math.sin(a) * 6.3, 1.95), (0.38, 0.38, 0.45), P["gold"], subdiv=1)
    mb.build_object(parent=root)

    # Separate Floating Crystal node for Godot rotation animation!
    cb = MeshBuilder("MagicCrystal")
    cb.add_cone((0, 0, 1.5), 1.45, 0.05, 3.0, 6, P["crystal"], smooth=False)
    cb.add_cone((0, 0, -1.2), 0.05, 1.45, 2.4, 6, P["crystal"], smooth=False)
    cb.add_ring((0, 0, 0.1), 2.35, 0.11, 20, 6, P["gold_glow"], rot=(0.45, 0.3, 0.0))
    cb.add_ring((0, 0, 0.1), 2.85, 0.09, 20, 6, P["gold_glow"], rot=(-0.55, 0.4, 0.8))
    cb.build_object(parent=root, location=(0, 0, 8.2))

    export_glb("castle_fountain_crystal.glb")


# ---------------------------------------------------------------------------
# 3. Castle Stone Drawbridge (Arched stone + timber deck + chains + lanterns)
# ---------------------------------------------------------------------------

def build_castle_drawbridge():
    clear_scene()
    P = get_palette()
    mb = MeshBuilder("CastleDrawbridge")

    half_len = 24.0
    deck_w = 8.8
    # Main stone roadway base + arched underside piers
    mb.add_box((0, 0, -0.45), (deck_w, half_len * 2.0, 0.9), P["stone_warm"], bevel=0.08)
    # Timber drawbridge planks inlaid on deck surface
    for i in range(-18, 19):
        mb.add_box((0, i * 1.25, 0.04), (deck_w - 1.4, 1.05, 0.14), P["timber_light"] if i % 2 == 0 else P["timber"], bevel=0.02)
    # Stone support piers descending into moat
    for py in [-16.0, -5.5, 5.5, 16.0]:
        mb.add_box((0, py, -5.5), (deck_w - 0.6, 2.8, 10.0), P["stone_base"], bevel=0.12)

    # Carved Stone Parapets, Gate Pylons & Hanging Lanterns
    for s in [-1.0, 1.0]:
        px = s * (deck_w * 0.5 - 0.35)
        mb.add_box((px, 0, 0.65), (0.7, half_len * 2.0, 1.2), P["stone_white"], bevel=0.06)
        mb.add_box((px, 0, 1.32), (0.92, half_len * 2.0 + 0.2, 0.25), P["gold"], bevel=0.03)
        for py in [-21.0, -10.5, 0.0, 10.5, 21.0]:
            mb.add_box((px, py, 1.25), (1.15, 1.15, 2.3), P["stone_trim"], bevel=0.06)
            # Fairytale bridge lamp
            mb.add_cone((px, py, 2.95), 0.14, 0.10, 1.2, 6, P["iron"])
            mb.add_cone((px, py, 3.85), 0.32, 0.42, 0.72, 6, P["win_glow"], smooth=False)
            mb.add_cone((px, py, 4.4), 0.48, 0.05, 0.45, 6, P["iron"], smooth=False)
        # Tall North Gatehouse Chain Pylons + Golden Chains
        mb.add_box((px, 19.0, 4.8), (1.8, 1.8, 9.6), P["stone_white"], bevel=0.08)
        mb.add_cone((px, 19.0, 11.0), 1.35, 0.1, 3.2, 6, P["spire_indigo"])
        # Angled heavy iron-gold chain from pylon top down to mid-bridge
        chain_len = 16.5
        mb.add_cone((px * 0.94, 11.5, 4.6), 0.14, 0.14, chain_len, 6, P["gold"], rot=(1.08, 0, 0))

    mb.build_object()
    export_glb("castle_drawbridge.glb")


# ---------------------------------------------------------------------------
# 4. Stardew Town Half-Timbered Fairytale Cottages (2 distinct variants)
# ---------------------------------------------------------------------------

def build_town_cottage(filename, roof_mat_key, has_shop_awning=False):
    clear_scene()
    P = get_palette()
    mb = MeshBuilder(filename.replace(".glb", ""))

    w, d, h = 9.0, 7.2, 5.4
    # Stone plinth + beveled corner quoins
    mb.add_box((0, 0, 0.65), (w + 0.45, d + 0.45, 1.3), P["stone_base"], bevel=0.08)
    # Main stucco plaster body (slightly overhanging upper story!)
    mb.add_box((0, 0, 2.4), (w, d, 2.4), P["plaster"], bevel=0.04)
    mb.add_box((0, 0, 4.55), (w + 0.42, d + 0.42, 2.2), P["plaster"], bevel=0.05)

    # Half-timber beams (horizontal belts, corner posts, diagonal braces)
    mb.add_box((0, 0, 3.52), (w + 0.62, d + 0.62, 0.34), P["timber"], bevel=0.03)
    mb.add_box((0, 0, 5.6), (w + 0.56, d + 0.56, 0.32), P["timber"], bevel=0.03)
    for sx in [-1.0, 1.0]:
        for sy in [-1.0, 1.0]:
            mb.add_box((sx * (w * 0.5 + 0.14), sy * (d * 0.5 + 0.14), 3.45), (0.36, 0.36, 4.6), P["timber"], bevel=0.02)
        # Front vertical & diagonal half-timber framing (-Y is front)
        mb.add_box((sx * 2.1, -d * 0.5 - 0.16, 4.55), (0.28, 0.24, 2.1), P["timber"])
        mb.add_box((sx * 3.3, -d * 0.5 - 0.16, 4.55), (0.22, 0.22, 2.4), P["timber"], rot=(0, sx * 0.52, 0))

    # Pitched fairytale gable roof + brick chimney + roof dormer
    mb.add_gable_roof((0, 0, 5.65), w + 0.5, d + 0.5, 4.2, 0.85, P[roof_mat_key], P["timber"])
    # Gable triangular plaster fill (front & back)
    for sy in [-1.0, 1.0]:
        for lvl in range(6):
            t = lvl / 6.0
            mb.add_box((0, sy * (d * 0.5 + 0.12), 6.0 + t * 3.4), ((w + 0.2) * (1.0 - t * 0.92), 0.3, 0.68), P["plaster"])
    # Stone chimney
    mb.add_box((-2.8, 1.6, 8.2), (1.35, 1.35, 3.8), P["stone_warm"], bevel=0.06)
    mb.add_box((-2.8, 1.6, 10.2), (1.72, 1.72, 0.45), P["stone_base"], bevel=0.05)

    # Front arched timber door + stone steps (-Y facade)
    mb.add_box((0, -d * 0.5 - 0.1, 1.55), (1.85, 0.34, 2.7), P["timber"], bevel=0.04)
    mb.add_box((0, -d * 0.5 - 0.22, 1.55), (1.45, 0.16, 2.35), P["timber_light"])
    mb.add_icosphere((0.45, -d * 0.5 - 0.34, 1.45), (0.11, 0.11, 0.11), P["gold"], subdiv=1)
    mb.add_box((0, -d * 0.5 - 0.72, 0.24), (2.4, 1.1, 0.48), P["stone_warm"], bevel=0.05)

    # Mullioned glowing windows + flower boxes
    for sx in [-2.8, 2.8]:
        mb.add_gothic_window((sx, -d * 0.5 - 0.15, 2.2), 0.0, 1.35, 1.45, P["timber"], P["win_glow"])
        # Flower box
        mb.add_box((sx, -d * 0.5 - 0.55, 1.25), (1.65, 0.48, 0.38), P["timber_light"], bevel=0.03)
        for fk in range(-2, 3):
            mb.add_icosphere((sx + fk * 0.28, -d * 0.5 - 0.55, 1.52), (0.20, 0.20, 0.16), P["leaf_bright"], subdiv=1)
            mb.add_icosphere((sx + fk * 0.28, -d * 0.5 - 0.60, 1.64), (0.12, 0.12, 0.10), P["flower_pink"] if fk % 2 == 0 else P["flower_gold"], subdiv=1)
    # Upper gable round oculus window
    mb.add_cone((0, -d * 0.5 - 0.28, 7.25), 0.78, 0.78, 0.25, 14, P["timber"], rot=(math.pi * 0.5, 0, 0))
    mb.add_cone((0, -d * 0.5 - 0.36, 7.25), 0.58, 0.58, 0.14, 14, P["win_glow"], rot=(math.pi * 0.5, 0, 0))

    # Striped Shop Awning (Coral Shop Variant)
    if has_shop_awning:
        for i in range(9):
            ax = (i - 4) * 0.56
            mat_a = P["cloth_red"] if i % 2 == 0 else P["cloth_white"]
            mb.add_box((ax, -d * 0.5 - 1.1, 3.15), (0.55, 1.9, 0.16), mat_a, rot=(0.38, 0, 0))
        # Hanging wrought-iron shop sign
        mb.add_box((3.8, -d * 0.5 - 1.0, 3.65), (0.12, 1.4, 0.12), P["iron"])
        mb.add_box((3.8, -d * 0.5 - 1.4, 3.05), (0.14, 0.95, 0.8), P["gold"], bevel=0.03)

    mb.build_object()
    export_glb(filename)


# ---------------------------------------------------------------------------
# 5. Stardew Town Market Stall
# ---------------------------------------------------------------------------

def build_town_market_stall():
    clear_scene()
    P = get_palette()
    mb = MeshBuilder("TownMarketStall")

    # Timber counter & 4 corner posts
    mb.add_box((0, 0, 0.55), (4.2, 2.0, 1.1), P["timber_light"], bevel=0.05)
    mb.add_box((0, 0, 1.15), (4.5, 2.25, 0.16), P["timber"], bevel=0.03)
    for sx in [-1.95, 1.95]:
        for sy in [-0.88, 0.88]:
            mb.add_box((sx, sy, 1.7), (0.18, 0.18, 3.4), P["timber"])
    # Striped scalloped fabric awning
    for i in range(8):
        ax = (i - 3.5) * 0.58
        m_c = P["cloth_red"] if i % 2 == 0 else P["cloth_white"]
        mb.add_box((ax, 0.0, 3.45), (0.57, 2.75, 0.14), m_c, rot=(0.24, 0, 0))
        mb.add_box((ax, -1.32, 2.98), (0.54, 0.10, 0.35), m_c)
    # Colorful goods crates & potion jars on counter
    for cx, col in [(-1.2, P["flower_gold"]), (0.0, P["flower_pink"]), (1.2, P["gem_mint"])]:
        mb.add_box((cx, -0.2, 1.42), (0.95, 0.82, 0.42), P["timber"], bevel=0.02)
        for k in range(3):
            mb.add_icosphere((cx + (k - 1) * 0.24, -0.2, 1.72), (0.18, 0.18, 0.18), col, subdiv=1)
    # Hanging lantern
    mb.add_cone((1.95, -1.25, 2.65), 0.18, 0.24, 0.42, 6, P["win_glow"], smooth=False)

    mb.build_object()
    export_glb("town_market_stall.glb")


# ---------------------------------------------------------------------------
# 6. Stardew Town Plaza Fountain & Welcome Arch
# ---------------------------------------------------------------------------

def build_town_plaza_arch():
    clear_scene()
    P = get_palette()
    mb = MeshBuilder("TownWelcomeArch")

    for s in [-1.0, 1.0]:
        px = s * 6.8
        mb.add_box((px, 0, 1.1), (2.5, 2.5, 2.2), P["stone_base"], bevel=0.08)
        mb.add_cone((px, 0, 5.2), 1.05, 0.92, 6.4, 10, P["stone_white"])
        mb.add_box((px, 0, 8.65), (2.2, 2.2, 0.7), P["stone_trim"], bevel=0.06)
        mb.add_flared_spire((px, 0, 9.0), 1.4, 3.2, 8, P["spire_indigo"], flare=1.18)
        mb.add_icosphere((px, 0, 12.5), (0.35, 0.35, 0.35), P["gold_glow"], subdiv=1)
        # Hanging lantern under arch
        mb.add_cone((s * 5.2, 0, 7.1), 0.26, 0.34, 0.58, 6, P["win_glow"], smooth=False)
    # Timber & stone arched lintel with golden star crest
    mb.add_box((0, 0, 8.6), (13.6, 1.6, 1.2), P["timber"], bevel=0.06)
    mb.add_gable_roof((0, 0, 9.2), 14.4, 2.4, 1.9, 0.4, P["roof_teal"], P["gold"])
    mb.add_icosphere((0, -0.95, 9.6), (0.95, 0.32, 0.95), P["gold_glow"], subdiv=1)

    mb.build_object()
    export_glb("town_plaza_arch.glb")


# ---------------------------------------------------------------------------
# 7. Windbell Plains Detailed Windmill (with separate 'Blades' pivot node!)
# ---------------------------------------------------------------------------

def build_windbell_windmill():
    clear_scene()
    P = get_palette()
    root = bpy.data.objects.new("WindmillRoot", None)
    bpy.context.collection.objects.link(root)

    mb = MeshBuilder("WindmillTower")
    # Stone foundation + tapered plaster tower
    mb.add_cone((0, 0, 1.2), 4.2, 3.8, 2.4, 14, P["stone_base"], smooth=False)
    mb.add_cone((0, 0, 6.4), 3.7, 2.6, 8.4, 14, P["plaster"], smooth=True)
    # Timber balcony ring around mid-tower
    mb.add_cone((0, 0, 5.2), 4.2, 4.2, 0.35, 14, P["timber"], smooth=False)
    for i in range(14):
        a = i * math.tau / 14.0
        mb.add_box((math.cos(a) * 4.05, math.sin(a) * 4.05, 5.85), (0.16, 0.16, 1.0), P["timber"])
    mb.add_ring((0, 0, 6.32), 4.05, 0.11, 16, 6, P["timber_light"])
    # Flared terracotta fairytale dome roof + golden weathervane
    mb.add_flared_spire((0, 0, 10.4), 3.1, 4.8, 12, P["roof_terra"], flare=1.22)
    mb.add_cone((0, 0, 15.8), 0.12, 0.04, 1.6, 6, P["gold"])
    # Arched doorway & windows facing South (-Y)
    mb.add_box((0, -3.55, 1.45), (1.7, 0.6, 2.5), P["timber"], bevel=0.05)
    mb.add_gothic_window((0, -3.15, 7.6), 0.0, 1.25, 1.5, P["timber"], P["win_glow"])
    # Windmill axle hub housing
    mb.add_cone((0, -2.9, 9.6), 0.55, 0.45, 1.4, 10, P["timber"], rot=(math.pi * 0.5, 0, 0))
    mb.build_object(parent=root)

    # Separate rotating Blades object centered at hub (0, -3.55, 9.6)
    bb = MeshBuilder("Blades")
    bb.add_cone((0, -0.15, 0), 0.65, 0.45, 0.6, 10, P["gold"], rot=(math.pi * 0.5, 0, 0))
    for i in range(4):
        ang = i * math.pi * 0.5
        rot_m = Euler((0, ang, 0), "XYZ").to_matrix()
        # Main spar arm
        spar_c = rot_m @ Vector((0, 0, 3.6))
        bb.add_box((spar_c.x, spar_c.y, spar_c.z), (0.28, 0.24, 6.8), P["timber"], rot=(0, ang, 0))
        # Lattice sail cloth & crossbars
        sail_c = rot_m @ Vector((0.85, -0.06, 4.1))
        bb.add_box((sail_c.x, sail_c.y, sail_c.z), (1.55, 0.07, 5.2), P["cloth_white"], rot=(0, ang, 0))
        for r in range(5):
            bar_c = rot_m @ Vector((0.85, -0.08, 2.0 + r * 1.15))
            bb.add_box((bar_c.x, bar_c.y, bar_c.z), (1.65, 0.12, 0.14), P["timber_light"], rot=(0, ang, 0))
    bb.build_object(parent=root, location=(0, -3.55, 9.6))

    export_glb("windbell_windmill.glb")


# ---------------------------------------------------------------------------
# 8. Stylized Fairytale Trees (Gnarled Roots + Sculpted Layered Leaf Puffs)
# ---------------------------------------------------------------------------

def build_fairytale_tree_oak():
    clear_scene()
    P = get_palette()
    mb = MeshBuilder("FairytaleOak")

    # Tapered organic trunk + 5 flared roots + upper branches
    mb.add_cone((0, 0, 1.8), 0.68, 0.34, 3.8, 9, P["bark"])
    for i in range(5):
        a = i * math.tau / 5.0
        mb.add_cone((math.cos(a) * 0.62, math.sin(a) * 0.62, 0.35), 0.32, 0.12, 1.25, 6, P["bark"], rot=(math.sin(a) * 0.9, -math.cos(a) * 0.9, 0))
    for i in range(4):
        a = i * math.tau / 4.0 + 0.3
        mb.add_cone((math.cos(a) * 0.85, math.sin(a) * 0.85, 3.65), 0.24, 0.12, 1.9, 6, P["bark"], rot=(-math.sin(a) * 0.65, math.cos(a) * 0.65, 0))

    # Multi-layered stylized leaf canopy puffs (shaded bottom -> lush mid -> sunlit crown)
    puffs = [
        ((0.0, 0.0, 4.4), (2.4, 2.3, 1.7), P["leaf_deep"], 11),
        ((-1.4, -0.9, 4.8), (1.65, 1.6, 1.35), P["leaf_mid"], 12),
        ((1.45, -0.8, 4.9), (1.7, 1.55, 1.35), P["leaf_mid"], 13),
        ((0.1, 1.4, 4.8), (1.75, 1.6, 1.35), P["leaf_mid"], 14),
        ((-0.7, 0.5, 5.95), (1.55, 1.5, 1.25), P["leaf_bright"], 15),
        ((0.85, -0.1, 6.05), (1.45, 1.45, 1.2), P["leaf_bright"], 16),
        ((0.0, 0.15, 6.8), (1.25, 1.2, 1.0), P["leaf_bright"], 17),
    ]
    for pos, scl, mat, seed in puffs:
        mb.add_icosphere(pos, scl, mat, subdiv=2, wobble=0.14, seed=seed)

    mb.build_object()
    export_glb("fairytale_tree_oak.glb")


def build_fairytale_tree_pine():
    clear_scene()
    P = get_palette()
    mb = MeshBuilder("FairytalePine")

    mb.add_cone((0, 0, 1.6), 0.52, 0.24, 3.4, 8, P["bark"])
    # 5 Layered scalloped pine tiers
    tiers = [
        (2.4, 2.45, 2.2, P["pine_deep"]),
        (3.8, 2.05, 2.1, P["pine_deep"]),
        (5.1, 1.65, 2.0, P["pine_top"]),
        (6.3, 1.25, 1.85, P["pine_top"]),
        (7.4, 0.82, 1.6, P["leaf_bright"]),
    ]
    for z, r, h, mat in tiers:
        mb.add_flared_spire((0, 0, z), r, h, 9, mat, flare=1.18, rings=3)
    mb.build_object()
    export_glb("fairytale_tree_pine.glb")


# ---------------------------------------------------------------------------
# 9. Exploration Props: Treasure Chest, Starlight Crystal Cluster, Street Lantern
# ---------------------------------------------------------------------------

def build_explore_chest():
    clear_scene()
    P = get_palette()
    root = bpy.data.objects.new("ExploreChestRoot", None)
    bpy.context.collection.objects.link(root)

    mb = MeshBuilder("ChestBase")
    mb.add_box((0, 0, 0.42), (1.35, 0.92, 0.78), P["chest_wood"], bevel=0.05)
    # Golden corner straps & base trim
    mb.add_box((0, 0, 0.08), (1.42, 0.98, 0.14), P["gold"], bevel=0.02)
    for sx in [-0.54, 0.54]:
        mb.add_box((sx, 0, 0.42), (0.14, 0.98, 0.80), P["gold"], bevel=0.02)
    # Glowing emerald-star lockplate
    mb.add_box((0, -0.49, 0.62), (0.34, 0.12, 0.34), P["gold"], bevel=0.02)
    mb.add_icosphere((0, -0.56, 0.62), (0.12, 0.08, 0.12), P["gem_mint"], subdiv=1)
    mb.build_object(parent=root)

    # Separate Lid node so Godot can animate opening!
    lb = MeshBuilder("ChestLid")
    lb.add_cone((0, -0.46, 0.0), 0.46, 0.46, 1.35, 10, P["chest_wood"], rot=(0, math.pi * 0.5, 0))
    for sx in [-0.54, 0.54]:
        lb.add_cone((sx, -0.46, 0.0), 0.49, 0.49, 0.14, 10, P["gold"], rot=(0, math.pi * 0.5, 0))
    lb.build_object(parent=root, location=(0, 0.46, 0.80))

    export_glb("explore_chest.glb")


def build_explore_crystal():
    clear_scene()
    P = get_palette()
    mb = MeshBuilder("StarlightCrystalCluster")

    # Mossy stone base
    mb.add_icosphere((0, 0, 0.25), (1.15, 1.05, 0.45), P["stone_base"], subdiv=2, wobble=0.18, seed=42)
    # 5 Faceted glowing crystal shards angled outward
    shards = [
        ((0.0, 0.0, 1.25), 0.38, 2.35, (0.05, -0.04, 0.2), P["crystal"]),
        ((-0.45, -0.25, 0.92), 0.28, 1.65, (0.35, -0.32, 0.5), P["crystal"]),
        ((0.48, -0.18, 0.85), 0.26, 1.50, (0.28, 0.42, 0.9), P["gem_mint"]),
        ((-0.18, 0.45, 0.78), 0.24, 1.38, (-0.42, -0.18, 1.4), P["crystal"]),
        ((0.35, 0.35, 0.72), 0.22, 1.25, (-0.34, 0.38, 2.1), P["gold_glow"]),
    ]
    for pos, r, h, rot, mat in shards:
        mb.add_cone(pos, r, 0.03, h, 6, mat, rot=rot, smooth=False)
    mb.build_object()
    export_glb("explore_crystal.glb")


def build_street_lantern():
    clear_scene()
    P = get_palette()
    mb = MeshBuilder("FairytaleStreetLantern")

    mb.add_cone((0, 0, 0.45), 0.36, 0.22, 0.9, 8, P["stone_base"], smooth=False)
    mb.add_cone((0, 0, 2.35), 0.12, 0.08, 3.8, 8, P["iron"])
    mb.add_ring((0, 0, 1.0), 0.18, 0.05, 10, 6, P["gold"])
    # Curved scroll bracket extending toward -Y
    mb.add_box((0, -0.45, 4.15), (0.10, 1.15, 0.10), P["iron"])
    mb.add_box((0, -0.32, 3.82), (0.08, 0.78, 0.08), P["gold"], rot=(0.68, 0, 0))
    # Hexagonal glowing lantern
    mb.add_cone((0, -0.92, 3.65), 0.24, 0.34, 0.62, 6, P["win_glow"], smooth=False)
    mb.add_cone((0, -0.92, 4.08), 0.42, 0.05, 0.34, 6, P["iron"], smooth=False)
    mb.add_cone((0, -0.92, 3.26), 0.18, 0.25, 0.18, 6, P["iron"], smooth=False)
    mb.build_object()
    export_glb("street_lantern.glb")


def main():
    build_starlight_castle()
    build_castle_fountain_crystal()
    build_castle_drawbridge()
    build_town_cottage("town_cottage_teal.glb", "roof_teal", has_shop_awning=False)
    build_town_cottage("town_cottage_coral.glb", "roof_coral", has_shop_awning=True)
    build_town_market_stall()
    build_town_plaza_arch()
    build_windbell_windmill()
    build_fairytale_tree_oak()
    build_fairytale_tree_pine()
    build_explore_chest()
    build_explore_crystal()
    build_street_lantern()
    print("[Phase2] All 13 stylized Blender GLB assets generated successfully!")


if __name__ == "__main__":
    main()
