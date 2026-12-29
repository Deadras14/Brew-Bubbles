from pathlib import Path
import trimesh, numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from mpl_toolkits.mplot3d.art3d import Poly3DCollection

R=Path(__file__).parent
files=sorted((R/'assets/models').glob('*.glb'))
fig=plt.figure(figsize=(18,11),dpi=150)
for idx,f in enumerate(files,1):
    ax=fig.add_subplot(4,6,idx,projection='3d')
    scene=trimesh.load(f,force='scene')
    allv=[]; all_faces=[]; all_colors=[]
    for node in scene.graph.nodes_geometry:
        trans, geom_name=scene.graph[node]
        m=scene.geometry[geom_name].copy()
        m.apply_transform(trans)
        # Convert Godot / glTF Y-up coordinates to Matplotlib's conventional Z-up view.
        m.vertices = m.vertices[:, [0, 2, 1]]
        allv.append(m.vertices)
        if len(m.faces)>320:
            inds=np.linspace(0,len(m.faces)-1,320).astype(int)
            faces=m.faces[inds]
        else:
            faces=m.faces
        all_faces.extend(m.vertices[faces])
        fc=np.asarray(m.visual.face_colors)
        if len(m.faces)>320: fc=fc[inds]
        all_colors.extend(fc/255.0)
    if all_faces:
        coll=Poly3DCollection(np.asarray(all_faces),facecolors=np.asarray(all_colors),edgecolors=(0.2,0.25,0.22,0.10),linewidths=0.10,zsort='average')
        ax.add_collection3d(coll)
    if allv:
        vv=np.vstack(allv); lo=vv.min(axis=0); hi=vv.max(axis=0); center=(lo+hi)/2
        span=max(hi-lo); radius=span*0.64
        ax.set_xlim(center[0]-radius,center[0]+radius)
        ax.set_ylim(center[1]-radius,center[1]+radius)
        ax.set_zlim(center[2]-radius,center[2]+radius)
    ax.view_init(elev=25,azim=55)
    ax.set_proj_type('ortho')
    ax.set_box_aspect([1,1,1])
    ax.set_axis_off()
    ax.set_title(f.stem.replace('_',' '),fontsize=8,pad=2)
fig.suptitle('Sampay & Kape — Original 3D Starter Asset Catalogue',fontsize=18,y=0.985)
fig.tight_layout(rect=[0,0,1,0.96])
out=R/'docs'/'3d_asset_preview.png'
fig.savefig(out,bbox_inches='tight',facecolor='#f7f2e8')
print(out)
