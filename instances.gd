extends RefCounted

# Immutable geometry and one transform table per group. Static groups die with
# their 64 m road section. Mobile groups keep their allocation across frames.
static var cube = BoxMesh.new()
var boxes = {}

func box(material,pose):
	if not boxes.has(material): boxes[material] = []
	boxes[material].append(pose)

func flush(parent):
	for material in boxes:
		group(parent,cube,boxes[material],material)
	boxes.clear()

static func group(parent,mesh,poses,material=null,layer=1):
	if poses.is_empty(): return null
	var batch = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = poses.size()
	for i in poses.size(): batch.set_instance_transform(i,poses[i])
	var node = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.layers = layer
	node.material_override = material
	parent.add_child(node)
	return node

class Stream:
	var node = MultiMeshInstance3D.new()
	var batch = MultiMesh.new()
	var poses = []
	var colours = []
	var used = 0

	func _init(parent,mesh,painted,layer):
		node.layers = layer
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = painted
		batch.mesh = mesh
		node.multimesh = batch
		if not painted:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

	func put(pose,colour):
		if used==poses.size():
			poses.append(pose)
			if batch.use_custom_data: colours.append(colour)
		else:
			poses[used] = pose
			if batch.use_custom_data: colours[used] = colour
		used += 1

	func commit():
		if used>batch.instance_count:
			batch.instance_count = maxi(4,nearest_po2(used))
		if batch.visible_instance_count!=used: batch.visible_instance_count = used
		node.visible = used>0
		for i in used:
			batch.set_instance_transform(i,poses[i])
			if batch.use_custom_data: batch.set_instance_custom_data(i,colours[i])
		used = 0

var buckets = {}
var streams = []
func put(parent,section,mesh,pose,colour=null,layer=1):
	# A spatial key keeps distant traffic out of the near camera/shadow passes.
	if not buckets.has(section): buckets[section] = {}
	var cell = buckets[section]
	if not cell.has(mesh):
		cell[mesh] = Stream.new(parent,mesh,colour!=null,layer)
		streams.append(cell[mesh])
	cell[mesh].put(pose,colour)

func commit():
	for stream in streams: stream.commit()

func clear():
	for stream in streams: stream.node.free()
	streams.clear()
	buckets.clear()
