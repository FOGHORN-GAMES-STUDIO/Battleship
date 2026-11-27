"""
Blender headless ship generator for Battleship.
Usage:
  blender --background --python tools/make_ships.py
"""
import math
import os
import sys

import bpy

OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "ships")


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in bpy.data.meshes:
        if block.users == 0:
            bpy.data.meshes.remove(block)
    for block in bpy.data.materials:
        if block.users == 0:
            bpy.data.materials.remove(block)


def mat(name, color, metallic=0.7, roughness=0.35):
    m = bpy.data.materials.new(name=name)
    m.use_nodes = True
    nodes = m.node_tree.nodes
    links = m.node_tree.links
    nodes.clear()
    out = nodes.new("ShaderNodeOutputMaterial")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
    return m


def add_box(name, size, loc, rot=(0, 0, 0), material=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if material:
        obj.data.materials.append(material)
    return obj


def add_cylinder(name, radius, depth, loc, rot=(0, 0, 0), material=None, vertices=16):
    bpy.ops.mesh.primitive_cylinder_add(
        radius=radius, depth=depth, location=loc, rotation=rot, vertices=vertices
    )
    obj = bpy.context.active_object
    obj.name = name
    if material:
        obj.data.materials.append(material)
    return obj


def add_cone(name, radius1, depth, loc, rot=(0, 0, 0), material=None):
    bpy.ops.mesh.primitive_cone_add(
        radius1=radius1, radius2=0.02, depth=depth, location=loc, rotation=rot, vertices=12
    )
    obj = bpy.context.active_object
    obj.name = name
    if material:
        obj.data.materials.append(material)
    return obj


def make_turret(x, y, z, hull_mat, accent_mat, barrel_len=0.55):
    base = add_cylinder(f"turret_base_{x}", 0.18, 0.14, (x, y, z), material=hull_mat)
    gun = add_cylinder(
        f"gun_{x}",
        0.045,
        barrel_len,
        (x + barrel_len * 0.45, y, z + 0.02),
        rot=(0, math.radians(90), 0),
        material=accent_mat,
        vertices=10,
    )
    return [base, gun]


def build_ship(length: int):
    clear_scene()
    hull_mat = mat("Hull", (0.72, 0.76, 0.82), 0.85, 0.28)
    deck_mat = mat("Deck", (0.16, 0.2, 0.26), 0.55, 0.45)
    accent_mat = mat("Accent", (0.12, 0.4, 0.68), 0.75, 0.32)
    stripe_mat = mat("Stripe", (0.85, 0.55, 0.12), 0.3, 0.4)
    sunk_hint = mat("DarkMetal", (0.25, 0.28, 0.32), 0.8, 0.4)

    # Length along +X, beam along Y. Unit ≈ one board cell.
    span = float(length) * 0.95
    beam = 0.52
    hull_h = 0.36

    parts = []
    # Main hull
    parts.append(add_box("hull", (span * 0.82, beam, hull_h), (0, 0, hull_h * 0.5), material=hull_mat))
    # Bow taper block
    parts.append(
        add_box(
            "bow",
            (span * 0.2, beam * 0.7, hull_h * 0.85),
            (span * 0.42, 0, hull_h * 0.42),
            rot=(0, math.radians(-14), 0),
            material=hull_mat,
        )
    )
    # Stern
    parts.append(
        add_box("stern", (span * 0.14, beam * 0.88, hull_h * 0.9), (-span * 0.4, 0, hull_h * 0.45), material=hull_mat)
    )
    # Deck
    parts.append(
        add_box("deck", (span * 0.74, beam * 0.78, 0.05), (0, 0, hull_h + 0.02), material=deck_mat)
    )
    # Waterline stripe
    parts.append(add_box("stripe", (span * 0.8, beam * 1.02, 0.05), (0, 0, 0.12), material=stripe_mat))

    if length >= 2:
        parts.append(
            add_box(
                "bridge",
                (min(0.5, span * 0.26), beam * 0.5, 0.38),
                (-span * 0.12, 0, hull_h + 0.28),
                material=accent_mat,
            )
        )
        parts.append(
            add_box(
                "bridge_top",
                (min(0.36, span * 0.18), beam * 0.36, 0.1),
                (-span * 0.12, 0, hull_h + 0.52),
                material=deck_mat,
            )
        )

    if length >= 3:
        parts.append(
            add_cylinder("funnel", 0.1, 0.5, (-span * 0.02, 0, hull_h + 0.55), material=accent_mat)
        )
        # second smaller funnel on battleship
        if length >= 4:
            parts.append(
                add_cylinder("funnel2", 0.08, 0.42, (span * 0.08, 0, hull_h + 0.5), material=accent_mat)
            )

    # Mast
    if length >= 2:
        parts.append(
            add_cylinder("mast", 0.03, 0.7, (-span * 0.18, 0, hull_h + 0.7), material=sunk_hint, vertices=8)
        )

    turret_count = max(1, min(3, length - 1 if length > 1 else 1))
    if length == 1:
        turret_count = 1
    xs = []
    if turret_count == 1:
        xs = [span * 0.15]
    elif turret_count == 2:
        xs = [span * 0.28, -span * 0.28]
    else:
        xs = [span * 0.32, 0.0, -span * 0.3]
    for x in xs:
        parts.extend(make_turret(x, 0.0, hull_h + 0.16, deck_mat, accent_mat, 0.45 + 0.05 * length))

    # Join into one object for clean export
    bpy.ops.object.select_all(action="DESELECT")
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    ship = bpy.context.active_object
    ship.name = f"ship_{length}"

    # Origin at keel center
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    ship.location = (0, 0, 0)
    # Lift so bottom sits near z=0
    min_z = min((ship.matrix_world @ v.co).z for v in ship.data.vertices)
    ship.location.z -= min_z

    os.makedirs(OUT_DIR, exist_ok=True)
    out_path = os.path.join(OUT_DIR, f"ship_{length}.glb")
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
    )
    print(f"Exported {out_path}")


def main():
    for length in (1, 2, 3, 4):
        build_ship(length)
    print("DONE")


if __name__ == "__main__":
    main()
