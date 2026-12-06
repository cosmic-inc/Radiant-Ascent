#!/usr/bin/env python3
"""Procedural Low-Poly 3D Asset Generator for Radiant Ascent (Blender Headless).

Run via: blender --background --python tools/generate_3d_assets.py
Outputs stylized .glb models into assets/models/ optimized for 1GB-2GB RAM Android.
"""

import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
OUT_DIR = os.path.join(os.path.dirname(SCRIPT_DIR), "assets", "models")
os.makedirs(OUT_DIR, exist_ok=True)


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_material(name: str, base_color, roughness=0.75, metallic=0.1,
                  emission_color=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*base_color, 1.0)
        if "Roughness" in bsdf.inputs:
            bsdf.inputs["Roughness"].default_value = roughness
        if "Metallic" in bsdf.inputs:
            bsdf.inputs["Metallic"].default_value = metallic
        if emission_color is not None and emission_strength > 0.0:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = (*emission_color, 1.0)
                bsdf.inputs["Emission Strength"].default_value = emission_strength
            elif "Emission" in bsdf.inputs:
                bsdf.inputs["Emission"].default_value = (*emission_color, 1.0)
                if "Emission Strength" in bsdf.inputs:
                    bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def assign_material(obj, mat):
    if obj.data.materials:
        obj.data.materials[0] = mat
    else:
        obj.data.materials.append(mat)


def export_glb(filename: str):
    path = os.path.join(OUT_DIR, filename)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
    )
    print(f"Exported {path}")


def add_box(name: str, size: tuple, location: tuple, mat, bevel=0.04, jitter=0.0, seed=1):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(scale=True)

    if bevel > 0.0:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES")
        if jitter > 0.0:
            rng = random.Random(seed)
            for v in bm.verts:
                v.co.x += rng.uniform(-jitter, jitter)
                v.co.y += rng.uniform(-jitter * 0.4, jitter * 0.4)
                v.co.z += rng.uniform(-jitter, jitter)
        bm.to_mesh(obj.data)
        bm.free()
    assign_material(obj, mat)
    return obj


def build_platform(filename: str, width: float, height: float, depth: float, seed: int):
    clear_scene()
    rock_mat = make_material("RockDark", (0.08, 0.10, 0.14), roughness=0.88, metallic=0.05)
    moss_mat = make_material("MossTeal", (0.07, 0.28, 0.24), roughness=0.72, metallic=0.0)
    glow_mat = make_material("MossGlow", (0.12, 0.78, 0.85), roughness=0.3,
                             emission_color=(0.15, 0.88, 0.95), emission_strength=2.2)

    # Rocky underside (origin at top-center for easy level snapping)
    add_box("RockBody", (width, depth, height * 0.78), (0.0, 0.0, -height * 0.61),
            rock_mat, bevel=0.08, jitter=0.05, seed=seed)
    # Angled mossy top cap
    add_box("GrassTop", (width + 0.16, depth + 0.18, height * 0.28), (0.0, 0.0, -height * 0.14),
            moss_mat, bevel=0.06, jitter=0.02, seed=seed + 1)

    # Subtle glowing forest crystals on front edge
    rng = random.Random(seed + 10)
    count = max(2, int(width / 3.0))
    for i in range(count):
        cx = -width * 0.35 + (width * 0.7) * (i / max(1, count - 1)) + rng.uniform(-0.2, 0.2)
        bpy.ops.mesh.primitive_cone_add(
            vertices=5, radius1=0.14, radius2=0.02, depth=0.38,
            location=(cx, depth * 0.48, -height * 0.25),
            rotation=(math.radians(25), rng.uniform(-0.3, 0.3), 0.0)
        )
        c = bpy.context.active_object
        assign_material(c, glow_mat)

    export_glb(filename)


def build_wall_cliff():
    clear_scene()
    rock_mat = make_material("CliffRock", (0.09, 0.11, 0.15), roughness=0.9)
    moss_mat = make_material("CliffMoss", (0.08, 0.30, 0.25), roughness=0.75)
    add_box("WallPillar", (2.0, 3.0, 8.0), (0.0, 0.0, 0.0), rock_mat, bevel=0.1, jitter=0.06, seed=33)
    add_box("WallCap", (2.15, 3.15, 0.4), (0.0, 0.0, 4.0), moss_mat, bevel=0.06, jitter=0.02, seed=34)
    export_glb("wall_cliff.glb")


def build_mystical_tree():
    clear_scene()
    bark_mat = make_material("DarkBark", (0.07, 0.06, 0.09), roughness=0.92)
    leaf_mat = make_material("MysticLeaves", (0.05, 0.24, 0.26), roughness=0.65,
                             emission_color=(0.06, 0.42, 0.48), emission_strength=0.65)
    rune_mat = make_material("TreeRune", (0.20, 0.90, 1.0), roughness=0.25,
                             emission_color=(0.20, 0.90, 1.0), emission_strength=3.0)

    # Trunk
    bpy.ops.mesh.primitive_cone_add(vertices=7, radius1=0.45, radius2=0.18, depth=4.6, location=(0, 0, 2.3))
    trunk = bpy.context.active_object
    assign_material(trunk, bark_mat)

    # Branch left & right
    for angle, side in ((32, -1), (-28, 1)):
        bpy.ops.mesh.primitive_cone_add(
            vertices=6, radius1=0.2, radius2=0.08, depth=2.0,
            location=(side * 0.75, 0.0, 3.5),
            rotation=(0.0, math.radians(angle), 0.0)
        )
        assign_material(bpy.context.active_object, bark_mat)

    # Canopy clusters
    clusters = [(0.0, 0.0, 4.9, 1.5), (-1.15, 0.15, 4.2, 1.05), (1.1, -0.1, 4.1, 1.0), (0.2, 0.2, 5.8, 0.95)]
    for cx, cy, cz, rad in clusters:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=rad, location=(cx, cy, cz))
        leaf = bpy.context.active_object
        leaf.scale = (1.15, 0.95, 0.75)
        bpy.ops.object.transform_apply(scale=True)
        assign_material(leaf, leaf_mat)

    # Glowing rune ring on trunk
    bpy.ops.mesh.primitive_cylinder_add(vertices=7, radius=0.36, depth=0.18, location=(0, 0, 1.8))
    assign_material(bpy.context.active_object, rune_mat)

    export_glb("tree_mystical.glb")


def build_mountain_bg():
    clear_scene()
    m_mat = make_material("MountainSlate", (0.04, 0.06, 0.10), roughness=0.95)
    mist_cap = make_material("MountainGlow", (0.08, 0.18, 0.24), roughness=0.8,
                             emission_color=(0.06, 0.25, 0.34), emission_strength=0.35)
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=9.0, radius2=0.3, depth=16.0, location=(0, 0, 8.0))
    assign_material(bpy.context.active_object, m_mat)
    bpy.ops.mesh.primitive_cone_add(vertices=5, radius1=5.5, radius2=0.2, depth=11.0, location=(5.5, 1.2, 5.5))
    assign_material(bpy.context.active_object, mist_cap)
    export_glb("mountain_bg.glb")


def build_foliage_fg():
    clear_scene()
    fg_mat = make_material("ForegroundSilhouette", (0.015, 0.02, 0.03), roughness=0.95)
    for idx, rot_z in enumerate((-28, -10, 8, 26)):
        bpy.ops.mesh.primitive_cone_add(
            vertices=4, radius1=0.22, radius2=0.01, depth=1.6 + (idx % 2) * 0.4,
            location=(idx * 0.22 - 0.33, 0.0, 0.75),
            rotation=(math.radians(8), math.radians(rot_z), 0.0)
        )
        assign_material(bpy.context.active_object, fg_mat)
    export_glb("foliage_fg.glb")


def build_checkpoint_shrine():
    clear_scene()
    stone_mat = make_material("ShrineStone", (0.11, 0.13, 0.18), roughness=0.8)
    gold_mat = make_material("ShrineGold", (0.78, 0.58, 0.22), roughness=0.35, metallic=0.8)
    crystal_mat = make_material("ShrineCrystal", (0.2, 0.95, 1.0), roughness=0.15,
                                emission_color=(0.25, 0.95, 1.0), emission_strength=3.5)

    add_box("BasePedestal", (1.4, 1.4, 0.4), (0, 0, 0.2), stone_mat, bevel=0.05)
    add_box("GoldTrim", (1.15, 1.15, 0.14), (0, 0, 0.47), gold_mat, bevel=0.02)
    add_box("LeftPillar", (0.28, 0.28, 1.9), (-0.42, 0, 1.4), stone_mat, bevel=0.03)
    add_box("RightPillar", (0.28, 0.28, 1.9), (0.42, 0, 1.4), stone_mat, bevel=0.03)
    add_box("ArchTop", (1.25, 0.36, 0.28), (0, 0, 2.45), gold_mat, bevel=0.04)

    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.28, location=(0, 0, 1.45))
    crystal = bpy.context.active_object
    crystal.name = "ShrineCrystal"
    crystal.scale = (0.8, 0.8, 1.4)
    bpy.ops.object.transform_apply(scale=True)
    assign_material(crystal, crystal_mat)

    export_glb("checkpoint_shrine.glb")


def build_hero_ninja():
    clear_scene()
    armor_mat = make_material("NinjaArmor", (0.06, 0.07, 0.11), roughness=0.45, metallic=0.4)
    gold_mat = make_material("NinjaGold", (0.82, 0.62, 0.24), roughness=0.3, metallic=0.85)
    scarf_mat = make_material("NinjaScarf", (0.12, 0.72, 0.88), roughness=0.5,
                              emission_color=(0.10, 0.65, 0.85), emission_strength=1.2)
    eye_mat = make_material("NinjaEyes", (0.4, 1.0, 1.0), roughness=0.1,
                            emission_color=(0.4, 1.0, 1.0), emission_strength=4.0)

    # Torso
    add_box("Torso", (0.48, 0.30, 0.62), (0, 0, 1.05), armor_mat, bevel=0.04)
    # Gold chest belt
    add_box("Belt", (0.52, 0.33, 0.12), (0, 0, 0.82), gold_mat, bevel=0.02)
    # Head / Hood
    add_box("Head", (0.38, 0.36, 0.38), (0, 0, 1.58), armor_mat, bevel=0.06)
    # Glowing visor eyes (facing +X in 2.5D)
    add_box("Visor", (0.08, 0.26, 0.08), (0.18, 0, 1.60), eye_mat, bevel=0.01)
    # Flowing Scarf trailing -X
    add_box("ScarfTail", (0.58, 0.18, 0.12), (-0.36, 0, 1.38), scarf_mat, bevel=0.02)
    # Shoulders
    add_box("ShoulderL", (0.22, 0.22, 0.18), (0, 0.24, 1.28), gold_mat, bevel=0.02)
    add_box("ShoulderR", (0.22, 0.22, 0.18), (0, -0.24, 1.28), gold_mat, bevel=0.02)
    # Arms
    add_box("ArmL", (0.16, 0.16, 0.48), (0.05, 0.26, 0.98), armor_mat, bevel=0.02)
    add_box("ArmR", (0.16, 0.16, 0.48), (0.05, -0.26, 0.98), armor_mat, bevel=0.02)
    # Legs
    add_box("LegL", (0.19, 0.18, 0.62), (0, 0.12, 0.42), armor_mat, bevel=0.02)
    add_box("LegR", (0.19, 0.18, 0.62), (0, -0.12, 0.42), armor_mat, bevel=0.02)

    export_glb("hero_ninja.glb")


def build_sword_radiant():
    clear_scene()
    hilt_mat = make_material("SwordHilt", (0.08, 0.08, 0.10), roughness=0.6)
    guard_mat = make_material("SwordGuard", (0.85, 0.65, 0.25), roughness=0.25, metallic=0.9)
    blade_mat = make_material("SwordBlade", (0.3, 0.95, 1.0), roughness=0.15, metallic=0.5,
                              emission_color=(0.25, 0.92, 1.0), emission_strength=3.2)

    add_box("Hilt", (0.06, 0.06, 0.28), (0, 0, 0.14), hilt_mat, bevel=0.01)
    add_box("Guard", (0.22, 0.12, 0.05), (0, 0, 0.30), guard_mat, bevel=0.01)
    add_box("Blade", (0.09, 0.03, 1.15), (0, 0, 0.90), blade_mat, bevel=0.01)
    export_glb("sword_radiant.glb")


def build_monster_melee():
    clear_scene()
    body_mat = make_material("ShadowBody", (0.05, 0.04, 0.07), roughness=0.75)
    eye_mat = make_material("CrimsonEye", (1.0, 0.12, 0.18), roughness=0.1,
                            emission_color=(1.0, 0.12, 0.18), emission_strength=4.0)

    add_box("BeastTorso", (0.72, 0.56, 0.72), (0, 0, 0.95), body_mat, bevel=0.08, jitter=0.03, seed=61)
    add_box("BeastHead", (0.48, 0.44, 0.42), (0.24, 0, 1.38), body_mat, bevel=0.06)
    add_box("BeastEyes", (0.08, 0.30, 0.09), (0.46, 0, 1.40), eye_mat, bevel=0.01)
    # Horns
    for side in (-1, 1):
        bpy.ops.mesh.primitive_cone_add(
            vertices=5, radius1=0.09, radius2=0.01, depth=0.45,
            location=(0.18, side * 0.20, 1.72),
            rotation=(math.radians(side * 22), math.radians(-18), 0)
        )
        assign_material(bpy.context.active_object, eye_mat)
    # Legs
    add_box("BeastLegL", (0.22, 0.22, 0.55), (0, 0.18, 0.32), body_mat, bevel=0.03)
    add_box("BeastLegR", (0.22, 0.22, 0.55), (0, -0.18, 0.32), body_mat, bevel=0.03)

    export_glb("monster_melee.glb")


def build_monster_ranged():
    clear_scene()
    cloak_mat = make_material("WispCloak", (0.08, 0.04, 0.14), roughness=0.65)
    orb_mat = make_material("WispCore", (0.95, 0.22, 0.78), roughness=0.15,
                            emission_color=(0.95, 0.22, 0.78), emission_strength=3.8)

    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.48, radius2=0.12, depth=1.35, location=(0, 0, 1.1))
    assign_material(bpy.context.active_object, cloak_mat)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.24, location=(0.22, 0, 1.25))
    assign_material(bpy.context.active_object, orb_mat)
    export_glb("monster_ranged.glb")


def build_energy_blade():
    clear_scene()
    mat = make_material("EnergyBladeMat", (0.3, 0.95, 1.0), roughness=0.1,
                        emission_color=(0.3, 0.95, 1.0), emission_strength=4.5)
    add_box("Crescent", (0.65, 0.10, 0.24), (0, 0, 0), mat, bevel=0.03)
    export_glb("energy_blade.glb")


def main():
    build_platform("platform_forest.glb", width=6.0, height=1.2, depth=3.2, seed=11)
    build_platform("platform_wide.glb", width=12.0, height=1.5, depth=3.6, seed=17)
    build_wall_cliff()
    build_mystical_tree()
    build_mountain_bg()
    build_foliage_fg()
    build_checkpoint_shrine()
    build_hero_ninja()
    build_sword_radiant()
    build_monster_melee()
    build_monster_ranged()
    build_energy_blade()
    print("All 3D .glb assets generated successfully.")


if __name__ == "__main__":
    main()
