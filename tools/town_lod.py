"""Build one rigid distant pose per town pet and mobile props from the original GLBs.
Run after town.py -- --lite using Blender --background --factory-startup --python tools/town_lod.py.
"""
from pathlib import Path
import bpy

base = Path(__file__).resolve().parents[1] / "assets" / "models"

def simplify(folder, name, suffix, limit):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    bpy.ops.import_scene.gltf(filepath=str(base / folder / (name + '.glb')))
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for obj in meshes:
        obj.select_set(True)
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes)>1:
        bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj = bpy.context.object
    obj.name = name + suffix
    obj.data.materials.clear()
    assert obj.data.color_attributes, name
    # Reconnect split normals before collapsing the least significant edges.
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=.00001)
    bpy.ops.object.mode_set(mode='OBJECT')
    mod = obj.modifiers.new('Distance', 'DECIMATE')
    mod.ratio = min(1., limit / len(obj.data.loop_triangles))
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.export_scene.gltf(filepath=str(base / folder / (name + suffix + '.glb')),
        use_selection=True,export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_materials='NONE')
    print('LOD',name,len(obj.data.loop_triangles))

for index in [0,1,2,3,4,5,6,7,15]:
    simplify('pets',f'pet_{index}','_far',1350)
for name,limit in dict(clock=4200,gate=3600,market=3000,market_tea=2600,lantern=700,pond_shore=2600,
                       fountain=3400,bench=360,mill=5200,crest_0=950,crest_1=950,crest_2=950).items():
    simplify('windbell',name,'_lite',limit)

