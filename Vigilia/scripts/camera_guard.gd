extends RefCounted

const MASK:=128

static func obstacle(mesh:MeshInstance3D):
	if not mesh.mesh or mesh.mesh.get_surface_count()==0:return
	var shape:=mesh.mesh.create_trimesh_shape()
	if not shape:return
	shape.backface_collision=true
	var body:=StaticBody3D.new()
	body.collision_layer=MASK
	body.collision_mask=0
	var col:=CollisionShape3D.new()
	col.shape=shape
	body.add_child(col)
	mesh.add_child(body)

static func resolve(cam:Camera3D,origin:Vector3,goal:Vector3)->Vector3:
	var delta:=goal-origin
	if delta.length()<.35:return goal
	var q:=PhysicsRayQueryParameters3D.create(origin,goal,MASK)
	q.hit_from_inside=false
	var result:=cam.get_world_3d().direct_space_state.intersect_ray(q)
	if result.is_empty():return goal
	return origin+delta.normalized()*maxf(.28,origin.distance_to(result.position)-.22)
