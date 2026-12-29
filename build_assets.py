from pathlib import Path
import math, json, zipfile, shutil, textwrap
import numpy as np
import trimesh
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).parent
MODELS = ROOT/'assets'/'models'
UI = ROOT/'assets'/'ui'
TEX = ROOT/'assets'/'textures'
for p in [MODELS, UI, TEX]: p.mkdir(parents=True, exist_ok=True)

# Original soft pastel palette (RGBA)
C = {
 'cream': (248, 240, 220, 255), 'ivory': (255, 250, 237, 255),
 'mint': (139, 190, 169, 255), 'mint_light': (190, 220, 204, 255),
 'teal': (66, 143, 133, 255), 'teal_dark': (42, 104, 100, 255),
 'sage': (164, 190, 153, 255), 'sage_light': (203, 218, 186, 255),
 'coral': (224, 139, 126, 255), 'coral_light': (244, 183, 161, 255),
 'mango': (234, 184, 101, 255), 'butter': (248, 218, 148, 255),
 'lavender': (184, 174, 210, 255), 'lavender_light': (219, 210, 232, 255),
 'sky': (159, 203, 218, 255), 'wood': (191, 143, 97, 255),
 'wood_light': (221, 184, 137, 255), 'wood_dark': (139, 96, 67, 255),
 'brown': (103, 75, 57, 255), 'charcoal': (70, 77, 78, 255),
 'glass': (179, 219, 222, 190), 'white': (255, 255, 255, 255),
 'pink': (232, 169, 177, 255), 'leaf': (91, 145, 100, 255),
 'leaf_light': (133, 180, 119, 255), 'soil': (114, 83, 61, 255),
 'gold': (238, 190, 86, 255), 'steel': (177, 192, 193, 255),
 'dark_teal': (34, 92, 91, 255)
}

def rgba(name_or_tuple):
    return C.get(name_or_tuple, name_or_tuple)

def color_mesh(mesh, col):
    mesh.visual.vertex_colors = np.tile(np.array(rgba(col), dtype=np.uint8), (len(mesh.vertices), 1))
    return mesh

def tr_mesh(mesh, center=(0,0,0)):
    mesh.apply_translation(center)
    return mesh

def box(extents, center, col, name='box'):
    m = trimesh.creation.box(extents=extents)
    color_mesh(m, col); tr_mesh(m, center); m.metadata['name'] = name
    return m

def sphere(center, scale, col, name='sphere', subdivisions=2):
    m = trimesh.creation.icosphere(subdivisions=subdivisions, radius=1.0)
    m.apply_scale(scale); tr_mesh(m, center); color_mesh(m, col); m.metadata['name'] = name
    return m

def cylinder(center, radius, height, col, name='cylinder', sections=24, axis='z'):
    m = trimesh.creation.cylinder(radius=radius, height=height, sections=sections)
    if axis == 'y':
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi/2, [1,0,0]))
    elif axis == 'x':
        m.apply_transform(trimesh.transformations.rotation_matrix(math.pi/2, [0,1,0]))
    tr_mesh(m, center); color_mesh(m, col); m.metadata['name'] = name
    return m

def torus(center, major, minor, col, name='torus'):
    m = trimesh.creation.torus(major_radius=major, minor_radius=minor, major_sections=32, minor_sections=10)
    tr_mesh(m, center); color_mesh(m, col); m.metadata['name'] = name
    return m

def rod_between(a, b, radius, col, name='rod'):
    a, b = np.array(a, float), np.array(b, float)
    vec = b-a; length = float(np.linalg.norm(vec))
    m = trimesh.creation.cylinder(radius=radius, height=length, sections=12)
    # cylinder default Z; rotate local Z onto vector
    direction = vec / max(length, 1e-8)
    rot = trimesh.geometry.align_vectors([0,0,1], direction)
    m.apply_transform(rot); tr_mesh(m, (a+b)/2); color_mesh(m, col); m.metadata['name'] = name
    return m

def frustum(center, bottom_r, top_r, height, col, sections=32, name='frustum'):
    # axis Y, closed truncated cone mesh
    verts=[]; faces=[]
    for y, r in [(-height/2,bottom_r),(height/2,top_r)]:
        for i in range(sections):
            ang=2*math.pi*i/sections
            verts.append([r*math.cos(ang), y, r*math.sin(ang)])
    for i in range(sections):
        j=(i+1)%sections
        faces.extend([[i,j,sections+j],[i,sections+j,sections+i]])
    for i in range(1, sections-1):
        faces.append([0, i+1, i])
        faces.append([sections, sections+i, sections+i+1])
    m=trimesh.Trimesh(vertices=np.array(verts),faces=np.array(faces),process=True)
    tr_mesh(m,center); color_mesh(m,col); m.metadata['name']=name
    return m

def export_model(filename, meshes):
    scene=trimesh.Scene()
    for i,m in enumerate(meshes):
        name = m.metadata.get('name', f'part_{i:02d}')
        # ensure unique graph names
        scene.add_geometry(m, node_name=f'{name}_{i:02d}', geom_name=f'{name}_{i:02d}')
    out=MODELS/filename
    scene.export(out, file_type='glb')
    return out

# ------------------------- Laundry props -------------------------
def washer(color='mint', label='Sage'):
    parts=[]
    bodycol = color
    parts += [box((0.92,1.14,0.76),(0,0.67,0),bodycol,'rounded_washer_body')]
    parts += [box((0.84,0.12,0.70),(0,1.28,0.02),'ivory','top_cap')]
    parts += [box((0.78,0.22,0.045),(0,1.12,0.392),'cream','control_strip')]
    # window frame & glass facing forward (-Z)
    parts += [cylinder((0,0.62,0.405),0.345,0.055,'white','door_outer_rim')]
    parts += [torus((0,0.62,0.445),0.285,0.038,'steel','door_ring')]
    parts += [cylinder((0,0.62,0.447),0.245,0.025,'glass','door_glass')]
    parts += [torus((0,0.62,0.47),0.105,0.012,'mint_light','drum_highlight')]
    # knobs and display
    parts += [box((0.16,0.09,0.025),(-0.26,1.12,0.425),'sky','display')]
    parts += [cylinder((-0.02,1.12,0.43),0.062,0.045,'mango','selector_knob')]
    parts += [cylinder((0.22,1.12,0.43),0.035,0.035,'coral','option_button')]
    parts += [sphere((0.36,1.12,0.43),(0.025,0.025,0.02),'white','status_light',2)]
    # feet
    for x in [-0.32,0.32]:
        for z in [-0.25,0.25]: parts.append(box((0.14,0.10,0.14),(x,0.08,z),'wood_dark','rubber_foot'))
    return parts

export_model('washer_mint.glb', washer('mint','Mint'))
export_model('washer_sage.glb', washer('sage','Sage'))
export_model('dryer_coral.glb', washer('coral','Coral'))

# Folding station with towels
p=[]
p += [box((2.65,0.16,1.05),(0,1.08,0),'wood_light','folding_table_top')]
for x in [-1.12,1.12]:
    for z in [-0.35,0.35]: p.append(box((0.10,1.02,0.10),(x,0.54,z),'mint','table_leg'))
p += [box((0.65,0.08,0.44),(-0.58,1.20,-0.08),'lavender_light','folded_towel_1')]
p += [box((0.65,0.08,0.44),(-0.58,1.29,-0.08),'lavender','folded_towel_2')]
p += [box((0.52,0.09,0.40),(0.40,1.19,0.04),'mint_light','folded_towel_3')]
p += [box((0.52,0.07,0.40),(0.40,1.28,0.04),'white','folded_towel_4')]
export_model('folding_station.glb',p)

# Laundry basket
p=[frustum((0,0.42,0),0.38,0.52,0.78,'coral_light',name='basket_body'),
   cylinder((0,0.82,0),0.535,0.08,'coral','basket_rim',axis='y'),
   box((0.55,0.12,0.48),(0,0.90,0),'cream','laundry_contents')]
for x in [-0.24,-0.08,0.08,0.24]:
    for z in [-0.34,0.34]: p.append(box((0.035,0.35,0.025),(x,0.42,z),'coral','basket_vent'))
export_model('laundry_basket.glb',p)

# Detergent bottle
p=[box((0.43,0.62,0.28),(0,0.38,0),'sky','bottle_body'),
   box((0.22,0.20,0.22),(-0.09,0.77,0),'sky','bottle_neck'),
   cylinder((0.0,0.89,0),0.14,0.13,'ivory','bottle_cap',axis='y'),
   box((0.29,0.22,0.025),(0,0.40,0.15),'ivory','bottle_label'),
   sphere((0,0.42,0.174),(0.07,0.07,0.015),'mint','bubble_logo',2)]
export_model('detergent_bottle.glb',p)

# Drying rack with clothes
p=[]
p += [rod_between((-1.5,2.0,0),(1.5,2.0,0),0.035,'wood','rack_rail')]
for x in [-1.35,1.35]:
    p.append(rod_between((x,0,0),(x,2.1,0),0.04,'wood','rack_post'))
    p.append(rod_between((x-0.32,0,0),(x+0.32,0,0),0.035,'wood','rack_foot'))
for i,(x,col) in enumerate([(-0.95,'sky'),(-0.33,'coral_light'),(0.32,'mint_light'),(0.95,'lavender')]):
    p.append(rod_between((x,2.0,0),(x,1.73,0),0.018,'gold','hanger_hook'))
    p.append(rod_between((x-0.18,1.70,0),(x,1.85,0),0.018,'gold','hanger_left'))
    p.append(rod_between((x+0.18,1.70,0),(x,1.85,0),0.018,'gold','hanger_right'))
    p.append(box((0.44,0.54,0.045),(x,1.40,-0.01),col,'hanging_shirt'))
    p.append(box((0.07,0.08,0.07),(x,1.78,0.02),'mango','clothespin'))
export_model('drying_rack.glb',p)

# Hanging laundry line variant
p=[]
p += [rod_between((-2.0,2.2,0),(2.0,2.2,0),0.025,'wood','clothesline')]
for x,col in [(-1.35,'coral_light'),(-0.45,'sky'),(0.5,'butter'),(1.35,'lavender')]:
    p.append(rod_between((x,2.2,0),(x,1.97,0),0.014,'gold','peg') )
    p.append(box((0.46,0.48,0.035),(x,1.70,0),col,'hanging_linen'))
export_model('hanging_laundry.glb',p)

# ------------------------- Coffee props -------------------------
# Espresso machine
p=[]
p += [box((1.25,1.02,0.76),(0,0.72,0),'coral_light','espresso_machine_body')]
p += [box((1.12,0.24,0.72),(0,1.30,0),'cream','machine_top')]
p += [box((0.68,0.32,0.045),(0,0.90,0.395),'teal','machine_front_panel')]
p += [box((0.50,0.10,0.03),(0,1.02,0.43),'sky','machine_display')]
for x in [-0.42,0.42]:
    p.append(cylinder((x,1.03,0.44),0.075,0.05,'gold','steam_knob'))
    p.append(rod_between((x,0.65,0.30),(x,0.45,0.30),0.045,'steel','coffee_spout'))
p += [box((0.98,0.08,0.58),(0,0.20,0),'steel','drip_tray')]
p += [box((0.36,0.26,0.36),(0,1.58,0.08),'mint','bean_hopper')]
p += [cylinder((0,1.73,0.08),0.19,0.12,'cream','hopper_lid',axis='y')]
export_model('espresso_machine.glb',p)

# Café service counter with pastry case
p=[]
p += [box((3.3,1.0,0.92),(0,0.52,0),'mint','counter_cabinet')]
p += [box((3.48,0.16,1.05),(0,1.10,0),'wood_light','counter_top')]
for x in [-1.12,-0.38,0.38,1.12]:
    p.append(box((0.58,0.58,0.035),(x,0.52,0.48),'mint_light','cabinet_panel'))
# pastry display at right
p += [box((1.15,0.58,0.58),(0.92,1.48,0.06),'glass','pastry_case')]
p += [box((1.20,0.06,0.62),(0.92,1.78,0.06),'cream','pastry_case_top')]
for x in [0.55,0.92,1.25]: p.append(sphere((x,1.36,-0.01),(0.13,0.11,0.10),'mango','pastry_bun',2))
p += [box((0.65,0.52,0.05),(-0.95,1.42,-0.02),'cream','menu_board')]
export_model('cafe_counter.glb',p)

# Cup
p=[cylinder((0,0.34,0),0.28,0.55,'ivory','cup_body',axis='y'),
   cylinder((0,0.63,0),0.30,0.07,'coral_light','cup_lid',axis='y'),
   torus((0.27,0.36,0),0.14,0.045,'ivory','cup_handle'),
   box((0.38,0.22,0.04),(0,0.34,-0.265),'mint','cup_sleeve')]
export_model('takeaway_cup.glb',p)

# Café table
p=[cylinder((0,0.92,0),0.68,0.13,'wood_light','table_top',axis='y'),
   cylinder((0,0.47,0),0.12,0.85,'wood','table_pedestal',axis='y'),
   box((0.95,0.10,0.95),(0,0.08,0),'mint','table_base')]
export_model('cafe_table.glb',p)

# Chair
p=[box((0.75,0.14,0.72),(0,0.60,0),'coral_light','chair_seat'),
   box((0.75,0.76,0.13),(0,1.02,-0.29),'mint','chair_back')]
for x in [-0.27,0.27]:
    for z in [-0.24,0.24]: p.append(box((0.09,0.60,0.09),(x,0.30,z),'wood','chair_leg'))
export_model('cafe_chair.glb',p)

# Service bell
p=[cylinder((0,0.09,0),0.24,0.12,'gold','bell_base',axis='y'),
   sphere((0,0.20,0),(0.20,0.12,0.20),'gold','bell_dome',3),
   sphere((0,0.35,0),(0.055,0.055,0.055),'wood_dark','bell_button',2)]
export_model('service_bell.glb',p)

# ------------------------- Decorative props -------------------------
# Potted plant
p=[frustum((0,0.30,0),0.25,0.36,0.55,'coral_light',name='plant_pot'),
   cylinder((0,0.59,0),0.34,0.07,'soil','soil_top',axis='y'),
   rod_between((0,0.60,0),(0,1.20,0),0.035,'wood','plant_stem')]
for i,(x,y,z,col,s) in enumerate([
    (-0.32,0.98,0.02,'leaf',(0.28,0.15,0.18)),(0.29,1.08,0.03,'leaf_light',(0.28,0.15,0.18)),
    (-0.15,1.35,0.00,'leaf_light',(0.25,0.16,0.18)),(0.16,1.43,0.03,'leaf',(0.28,0.16,0.18)),
    (0.02,1.68,0.00,'leaf_light',(0.22,0.17,0.18))]): p.append(sphere((x,y,z),s,col,'leaf_cluster',2))
export_model('potted_plant.glb',p)

# Wall shelf with bottles and books
p=[box((2.1,0.12,0.42),(0,1.35,0),'wood_light','wall_shelf')]
for x,col in [(-0.68,'sky'),(-0.22,'mango'),(0.28,'mint'),(0.72,'lavender')]:
    p.append(box((0.22,0.38,0.20),(x,1.60,0),col,'supply_bottle'))
    p.append(box((0.14,0.08,0.16),(x,1.82,0),'cream','bottle_cap'))
export_model('wall_supply_shelf.glb',p)

# Shop name sign; text is intentionally blank so user can customize in Godot
p=[box((3.8,1.15,0.20),(0,2.05,0),'cream','sign_board'),
   box((3.96,0.12,0.26),(0,2.66,0),'wood','sign_top_trim'),
   box((3.96,0.12,0.26),(0,1.44,0),'wood','sign_bottom_trim'),
   box((0.16,0.16,0.26),(-1.72,2.05,0),'coral','sign_left_accent'),
   box((0.16,0.16,0.26),(1.72,2.05,0),'mint','sign_right_accent')]
export_model('shop_sign_blank.glb',p)

# Outdoor storefront facade with striped awning
p=[]
p += [box((9.2,3.4,0.42),(0,1.72,0),'cream','facade_wall')]
# shopfront window bays and lower panels
for x in [-2.45,0.0,2.45]:
    p.append(box((2.05,1.55,0.10),(x,1.70,0.25),'glass','shop_window'))
    p.append(box((2.10,0.22,0.20),(x,0.78,0.29),'mint','window_sill'))
    for xx in [x-1.0,x+1.0]: p.append(box((0.10,1.65,0.18),(xx,1.68,0.33),'wood_light','window_frame'))
# door right side
p += [box((1.1,2.55,0.15),(3.75,1.28,0.35),'teal','front_door'),
      box((0.78,1.95,0.06),(3.75,1.43,0.45),'glass','door_glass_panel'),
      sphere((4.13,1.18,0.50),(0.045,0.045,0.045),'gold','door_knob',2)]
# awning top and hanging scalloped valance
p += [box((9.7,0.18,1.10),(0,3.55,0.12),'coral_light','awning_roof')]
for i in range(12):
    x=-4.4+i*0.8
    col='ivory' if i%2==0 else 'mint'
    p.append(box((0.78,0.42,0.95),(x,3.30,0.23),col,'awning_stripe'))
    p.append(sphere((x,3.08,0.23),(0.40,0.17,0.48),col,'awning_scallop',2))
# trim/columns
for x in [-4.45,4.45]: p.append(box((0.22,3.2,0.3),(x,1.68,-0.12),'wood_light','facade_column'))
# planters
for x in [-3.7,3.0]:
    p.append(frustum((x,0.32,0.30),0.28,0.38,0.58,'mint',name='front_planter'))
    for dx,dz in [(-0.17,0),(0.14,0.05),(0,0.15)]: p.append(sphere((x+dx,0.91,0.30+dz),(0.22,0.25,0.22),'leaf_light','front_bush',2))
export_model('storefront_facade.glb',p)

# Room shell: two zones split by low partition with arch gap; open front
p=[]
p += [box((12.0,0.24,9.0),(0,0,0),'wood_light','wood_floor')]
# wall bases & back wall parts
p += [box((12.0,3.2,0.26),(0,1.65,-4.48),'cream','back_wall')]
p += [box((0.24,3.2,9.0),(-5.88,1.65,0),'cream','left_wall')]
p += [box((0.24,3.2,9.0),(5.88,1.65,0),'cream','right_wall')]
# wainscoting back wall
p += [box((11.8,0.82,0.12),(0,0.52,-4.30),'mint_light','back_wall_panel')]
# central partition segments leave gap for archway
p += [box((0.18,2.0,2.5),(0,1.0,-3.05),'mint','partition_back')]
p += [box((0.18,2.0,2.5),(0,1.0,3.05),'mint','partition_front')]
# arch sides and lintel
p += [box((0.22,2.65,0.22),(0,1.32,-1.70),'wood_light','arch_left')]
p += [box((0.22,2.65,0.22),(0,1.32,1.70),'wood_light','arch_right')]
p += [box((0.22,0.24,3.5),(0,2.70,0),'wood_light','arch_lintel')]
# windows on back wall
for x in [-3.6,3.5]:
    p.append(box((2.0,1.42,0.06),(x,2.15,-4.32),'sky','back_window'))
    p.append(box((0.08,1.5,0.08),(x,2.15,-4.37),'ivory','window_mullion_v'))
    p.append(box((2.0,0.08,0.08),(x,2.15,-4.37),'ivory','window_mullion_h'))
# decorative ceiling trim
p += [box((12.0,0.12,0.22),(0,3.25,-4.28),'wood','ceiling_trim')]
export_model('two_zone_shop_shell.glb',p)

# Simple no-rig character stand-ins - separate meshes, clearly labelled placeholder
# Create simple capsule-style helper; body and limbs are separate named meshes but not rigged.
def chibi_character(top='sky',bottom='wood',hair='brown',skin=(226,184,150,255),apron=False):
    p=[]
    p.append(sphere((0,1.48,0),(0.43,0.48,0.34),skin,'head',3))
    p.append(sphere((0,1.86,0.04),(0.45,0.28,0.37),hair,'hair_cap',3))
    # hair tufts
    for x,z in [(-0.26,-0.10),(-0.10,-0.20),(0.12,-0.19),(0.27,-0.05)]: p.append(sphere((x,1.72,z),(0.16,0.19,0.15),hair,'hair_tuft',2))
    # ears
    for x in [-0.42,0.42]: p.append(sphere((x,1.48,0),(0.10,0.13,0.09),skin,'ear',2))
    # eyes and smile
    for x in [-0.16,0.16]:
        p.append(sphere((x,1.52,0.305),(0.045,0.065,0.025),'brown','eye',2))
        p.append(sphere((x-0.012,1.55,0.33),(0.014,0.018,0.012),'white','eye_glint',1))
    p.append(sphere((0,1.36,0.33),(0.055,0.025,0.018),'coral','cheek_smile',2))
    p.append(sphere((0,0.88,0),(0.35,0.43,0.26),top,'shirt_body',2))
    if apron:
        p.append(box((0.38,0.52,0.035),(0,0.90,0.26),'cream','apron_front'))
        p.append(rod_between((-0.18,1.12,0.24),(0.18,1.12,0.24),0.025,'coral','apron_strap'))
    # arms
    for x in [-0.48,0.48]:
        p.append(rod_between((x*0.58,1.05,0),(x*0.90,0.72,-0.02),0.12,top,'arm'))
        p.append(sphere((x*0.90,0.70,-0.02),(0.13,0.13,0.13),skin,'hand',2))
    # legs and shoes
    for x in [-0.17,0.17]:
        p.append(rod_between((x,0.60,0),(x,0.20,0),0.13,bottom,'leg'))
        p.append(sphere((x,0.12,-0.05),(0.17,0.11,0.25),'wood_dark','shoe',2))
    return p
export_model('chibi_customer_placeholder.glb',chibi_character('coral_light','sky','brown',(227,184,151,255),False))
export_model('chibi_barista_placeholder.glb',chibi_character('mint','wood','brown',(177,116,88,255),True))

# ------------------------- Textures -------------------------
def save_texture(name, draw_fn, size=(512,512)):
    img=Image.new('RGB',size,(240,230,210)); d=ImageDraw.Draw(img); draw_fn(img,d); img.save(TEX/name)

# wood planks seamless-ish

def wood_draw(img,d):
    w,h=img.size
    d.rectangle((0,0,w,h),fill=(216,183,142))
    plank_h=64
    for row,y in enumerate(range(0,h,plank_h)):
        xoff=0 if row%2==0 else -110
        for x in range(xoff,w+240,240):
            d.rectangle((x,y,x+238,y+plank_h-2),fill=(210+(row%2)*4,176+(row%3)*3,132+(row%4)*2),outline=(180,144,106),width=2)
            for k in range(6):
                xx=x+18+k*32
                d.line((xx,y+10,xx+10,y+plank_h-12),fill=(198,164,126),width=1)
            d.ellipse((x+8,y+8,x+13,y+13),fill=(175,140,104))
save_texture('warm_wood_planks.png',wood_draw)

def tile_draw(img,d):
    w,h=img.size; s=64
    colors=[(221,235,222),(239,232,218),(210,228,225),(246,238,222)]
    for y in range(0,h,s):
        for x in range(0,w,s):
            d.rectangle((x,y,x+s-1,y+s-1),fill=colors[((x//s)+(y//s))%len(colors)],outline=(194,207,197),width=2)
save_texture('mint_cream_floor_tiles.png',tile_draw)

def fabric_draw(img,d):
    w,h=img.size; d.rectangle((0,0,w,h),fill=(236,228,220))
    for x in range(-h,w,18): d.line((x,0,x+h,h),fill=(220,211,205),width=2)
    for y in range(8,h,28): d.line((0,y,w,y),fill=(245,238,231),width=1)
save_texture('soft_linen.png',fabric_draw)

def wall_draw(img,d):
    w,h=img.size; d.rectangle((0,0,w,h),fill=(226,239,227))
    for y in range(0,h,128): d.line((0,y,w,y),fill=(197,218,203),width=3)
    for x in range(0,w,128): d.line((x,0,x,h),fill=(205,223,211),width=2)
save_texture('mint_wall_panels.png',wall_draw)

# ------------------------- UI PNG icons -------------------------
font_path='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
try: font=ImageFont.truetype(font_path,26)
except: font=ImageFont.load_default()

def icon_base(bg=(255,250,238,255)):
    im=Image.new('RGBA',(256,256),(0,0,0,0)); d=ImageDraw.Draw(im)
    d.ellipse((13,13,243,243),fill=(255,255,255,190),outline=(255,255,255,255),width=7)
    d.ellipse((29,29,227,227),fill=bg,outline=(213,226,216,255),width=5)
    return im,d

def make_icon(name, bg, painter):
    im,d=icon_base(bg); painter(d)
    im.save(UI/f'{name}.png')

make_icon('icon_washer',(191,220,209,255),lambda d: (
    d.rounded_rectangle((64,55,192,202),radius=20,fill=(246,242,229),outline=(74,132,126),width=9),
    d.ellipse((83,93,173,183),fill=(166,209,213),outline=(74,132,126),width=9),
    d.arc((95,105,162,170),190,340,fill=(255,255,255),width=8),
    d.ellipse((86,68,104,86),fill=(238,186,103)), d.ellipse((119,68,137,86),fill=(225,143,131))
))
make_icon('icon_coffee',(245,215,192,255),lambda d: (
    d.rounded_rectangle((70,91,174,181),radius=16,fill=(255,250,237),outline=(111,84,66),width=8),
    d.arc((158,106,207,160),270,90,fill=(111,84,66),width=9),
    d.arc((88,59,130,119),190,340,fill=(255,255,255),width=7),
    d.arc((124,53,166,116),190,340,fill=(255,255,255),width=7),
    d.line((85,188,178,188),fill=(111,84,66),width=9)
))
make_icon('icon_basket',(246,222,180,255),lambda d: (
    d.rounded_rectangle((61,104,195,192),radius=16,fill=(230,171,127),outline=(133,93,62),width=8),
    d.arc((85,62,171,142),180,360,fill=(133,93,62),width=8),
    d.line((84,130,84,181),fill=(255,229,200),width=8),d.line((122,130,122,181),fill=(255,229,200),width=8),d.line((160,130,160,181),fill=(255,229,200),width=8)
))
make_icon('icon_hanger',(221,216,237,255),lambda d: (
    d.arc((103,58,153,113),180,350,fill=(111,84,66),width=10),
    d.line((128,103,53,166),fill=(111,84,66),width=10),d.line((128,103,205,166),fill=(111,84,66),width=10),
    d.line((53,166,205,166),fill=(111,84,66),width=10)
))
make_icon('icon_towel',(207,231,221,255),lambda d: (
    d.rounded_rectangle((55,78,199,183),radius=18,fill=(255,250,238),outline=(70,139,131),width=8),
    d.line((74,112,179,112),fill=(172,202,187),width=6),d.line((74,145,179,145),fill=(172,202,187),width=6)
))
make_icon('icon_coin',(248,224,157,255),lambda d: (
    d.ellipse((60,60,196,196),fill=(241,195,83),outline=(176,128,48),width=10),
    d.ellipse((78,78,178,178),outline=(255,239,177),width=7),
    d.text((101,83),'S',font=ImageFont.truetype(font_path,76) if Path(font_path).exists() else font,fill=(255,250,227),stroke_width=2,stroke_fill=(176,128,48))
))
make_icon('icon_heart',(246,205,206,255),lambda d: (
    d.polygon([(128,193),(54,119),(54,93),(69,70),(94,63),(128,91),(161,63),(187,70),(202,93),(202,119)],fill=(222,112,128),outline=(153,76,94)),
    d.arc((68,62,133,135),190,280,fill=(255,224,225),width=7)
))
make_icon('icon_star',(246,224,166,255),lambda d: (
    d.polygon([(128,46),(150,102),(211,105),(164,144),(179,205),(128,171),(77,205),(92,144),(45,105),(106,102)],fill=(242,190,79),outline=(176,128,48)),
    d.line((128,62,128,104),fill=(255,239,184),width=5)
))
make_icon('icon_shop',(195,225,215,255),lambda d: (
    d.rectangle((66,105,190,197),fill=(250,244,222),outline=(56,128,120),width=8),
    d.polygon([(54,108),(78,62),(178,62),(202,108)],fill=(226,140,125),outline=(133,93,72)),
    d.rectangle((107,143,151,197),fill=(146,192,177),outline=(56,128,120),width=6),
    d.rectangle((75,125,99,153),fill=(171,213,220),outline=(56,128,120),width=5)
))
make_icon('icon_goals',(245,226,180,255),lambda d: (
    d.rounded_rectangle((69,55,184,202),radius=12,fill=(255,250,237),outline=(94,133,119),width=8),
    d.line((95,133,118,158,165,99),fill=(83,155,129),width=14,joint='curve')
))
make_icon('icon_staff',(219,232,225,255),lambda d: (
    d.ellipse((99,54,157,112),fill=(219,166,130),outline=(104,82,68),width=5),
    d.rounded_rectangle((72,119,184,198),radius=25,fill=(121,178,160),outline=(58,125,116),width=7),
    d.arc((89,78,168,146),180,360,fill=(91,66,52),width=12)
))
make_icon('icon_journal',(224,220,237,255),lambda d: (
    d.rounded_rectangle((65,55,191,201),radius=12,fill=(244,228,205),outline=(116,91,74),width=8),
    d.line((91,87,169,87),fill=(157,143,128),width=6),d.line((91,119,169,119),fill=(157,143,128),width=6),d.line((91,151,153,151),fill=(157,143,128),width=6),
    d.line((83,55,83,201),fill=(226,145,131),width=8)
))
make_icon('icon_settings',(222,232,236,255),lambda d: (
    d.ellipse((75,75,181,181),fill=(151,190,189),outline=(72,128,128),width=8),
    d.ellipse((109,109,147,147),fill=(249,244,229),outline=(72,128,128),width=6),
    *[d.rounded_rectangle((119,47,137,82),radius=7,fill=(72,128,128)) for _ in [0]]
))

# Generate a simple color palette image for quick reference
pal=Image.new('RGB',(900,150),(250,247,237)); d=ImageDraw.Draw(pal)
items=['cream','mint','teal','sage','coral','mango','lavender','sky','wood','leaf']
for i,k in enumerate(items):
    x=12+i*88; d.rounded_rectangle((x,15,x+76,91),radius=15,fill=C[k][:3],outline=(160,160,150),width=2)
    d.text((x,104),k,fill=(67,73,69),font=ImageFont.truetype(font_path,12) if Path(font_path).exists() else font)
pal.save(ROOT/'docs'/'palette_reference.png')

# Manifest
manifest = {
 'project':'Sampay & Kape', 'engine':'Godot 4.8', 'asset_type':'Original procedural stylized 3D starter asset pack',
 'license':'Original assets generated for this project; free to use and modify in Sampay & Kape. No third-party meshes or textures included.',
 'limitations':['Character placeholders are static, unrigged meshes and are not ready for skeletal animation.', 'No finished audio, particle effects, dialogue portraits, or complete gameplay systems are included.', 'The pack is a visual starter kit and demo scene; the Phase 0-11 prompts guide the remaining game development.'],
 'models': sorted([p.name for p in MODELS.glob('*.glb')]),
 'ui_icons': sorted([p.name for p in UI.glob('*.png')]),
 'textures': sorted([p.name for p in TEX.glob('*.png')])
}
(ROOT/'assets'/'ASSET_MANIFEST.json').write_text(json.dumps(manifest,indent=2))
print('Created models:', len(list(MODELS.glob('*.glb'))))
print('Created ui:', len(list(UI.glob('*.png'))))
print('Created textures:', len(list(TEX.glob('*.png'))))
