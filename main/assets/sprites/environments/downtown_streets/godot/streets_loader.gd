# Godot 4 helper for the Downtown Streets kit (16x16 top-down 3/4 city exteriors).
#   build_map(json_path): ground + decals as TileMapLayers (streets_tileset.tres), every object as a y-sorted
#   Sprite2D with its shadow and collision, animated objects as AnimatedSprite2D, building doors as door overlays.
#   set_door(door, open): play a door forward (open) or backward (close).  doors: Array of door overlays.
# The kit folder can sit anywhere in res://; kit_root is found from this script's folder.
extends Node2D

@export_file("*.json") var map_json := ""
@export var shadows := true
var kit_root := ""
var catalog := {}
var doors: Array = []
var _tex := {}
var _terrain_source := {}
var _decal_source := -1


func _ready() -> void:
	if map_json != "":
		build_map(map_json)


func _json(p: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(p))


func _texture(rel: String) -> Texture2D:
	if not _tex.has(rel):
		_tex[rel] = load(kit_root + "/" + rel)
	return _tex[rel]


func _region(rel: String, r: Rect2) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = _texture(rel)
	at.region = r
	return at


func _h32(vals: Array) -> int:
	var v := 2166136261
	for x in vals:
		v = ((v ^ (int(x) & 0xffffffff)) * 16777619) & 0xffffffff
	return v


func _reduce(m: int) -> int:
	for t in [[2, 1, 4], [8, 16, 4], [32, 16, 64], [128, 1, 64]]:
		if m & t[0] and not (m & t[1] and m & t[2]):
			m &= ~t[0]
	return m


func _strip_frames(a: Dictionary) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("play")
	sf.set_animation_speed("play", float(a["fps"]))
	sf.set_animation_loop("play", a.get("kind", "") != "door")
	for i in int(a["frames"]):
		sf.add_frame("play", _region(a["image"], Rect2(i * a["w"], 0, a["w"], a["h"])))
	return sf


func build_map(path: String) -> void:
	kit_root = get_script().resource_path.get_base_dir().get_base_dir()
	catalog = _json(kit_root + "/catalog.json")
	var m: Dictionary = _json(path if path.begins_with("res://") else kit_root + "/" + path)
	var ts: TileSet = load(kit_root + "/godot/streets_tileset.tres")
	var terrains: Array = catalog["terrains"].keys()
	for i in terrains.size():
		_terrain_source[terrains[i]] = i
	_decal_source = terrains.size()
	var ground := TileMapLayer.new(); ground.name = "Ground"; ground.tile_set = ts; add_child(ground)
	var dec := TileMapLayer.new(); dec.name = "Decals"; dec.tile_set = ts; add_child(dec)
	var dec2 := TileMapLayer.new(); dec2.name = "Decals2"; dec2.tile_set = ts; add_child(dec2)
	var W := int(m["width"]); var H := int(m["height"])
	var g := []
	for r in m["rows"]:
		var row := []
		for c in r:
			row.append(m["legend"][c])
		g.append(row)
	var offs := [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
	for y in H:
		for x in W:
			var t: String = g[y][x]
			var mask := 0
			for b in 8:
				var xx := clampi(x + offs[b].x, 0, W - 1); var yy := clampi(y + offs[b].y, 0, H - 1)
				if g[yy][xx] == t:
					mask |= 1 << b
			mask = _reduce(mask)
			var te: Dictionary = catalog["terrains"][t]
			var idx := -1
			var masks: Array = te["masks"]
			for mi in masks.size():
				if int(masks[mi]) == mask:
					idx = mi
					break
			if mask == 255:
				var hv := _h32([x, y, 11]) % 10
				if hv >= 6:
					idx = 47 + (0 if hv < 8 else (1 if hv < 9 else 2))
			var cols := int(te["cols"])
			ground.set_cell(Vector2i(x, y), _terrain_source[t], Vector2i(idx % cols, idx / cols))
	var dc := int(catalog["decals"]["cols"])
	for d in m["decals"]:
		var i: int = catalog["decals"]["ids"].find(d[0])
		var c := Vector2i(int(d[1]), int(d[2]))
		var layer := dec if dec.get_cell_source_id(c) == -1 else dec2
		layer.set_cell(c, _decal_source, Vector2i(i % dc, i / dc))
	var shadow_layer := Node2D.new(); shadow_layer.name = "Shadows"; add_child(shadow_layer)
	var ys := Node2D.new(); ys.name = "Objects"; ys.y_sort_enabled = true; add_child(ys)
	var obj_anim := {}
	for k in catalog["anims"]:
		var a: Dictionary = catalog["anims"][k]
		if a["kind"] == "object" and not obj_anim.has(a["object"]):
			obj_anim[a["object"]] = k
	var obj_i := 0
	for o in m["objects"]:
		var e: Dictionary = catalog["objects"][o["id"]]
		var foot_top := float(o["y"]) + float(e["h"]) - float(e["foot"][1]) * 16.0
		var node: Node2D
		if obj_anim.has(o["id"]):
			var an := AnimatedSprite2D.new()
			an.sprite_frames = _strip_frames(catalog["anims"][obj_anim[o["id"]]])
			an.animation = "play"; an.centered = false; an.autoplay = "play"
			an.play("play")
			node = an
		else:
			var sp := Sprite2D.new()
			sp.texture = _region(catalog["atlases"]["objects_" + e["sheet"]], Rect2(e["atlas"][0], e["atlas"][1], e["w"], e["h"]))
			sp.centered = false
			node = sp
		node.name = "%s_%d" % [e["type"], obj_i]
		obj_i += 1
		node.position = Vector2(o["x"], o["y"] + e["h"])
		node.set("offset", Vector2(0, -float(e["h"])))
		ys.add_child(node)
		if shadows:
			var sh := Sprite2D.new()
			sh.texture = _region(catalog["atlases"]["shadows_" + e["sheet"]], Rect2(e["shadow"][0], e["shadow"][1], e["shadow_size"][0], e["shadow_size"][1]))
			sh.centered = false
			sh.position = Vector2(o["x"], foot_top)
			shadow_layer.add_child(sh)
		if e.get("solid") != null:
			var body := StaticBody2D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			var cs := CollisionShape2D.new()
			var rs := RectangleShape2D.new()
			rs.size = Vector2(e["solid"][2], e["solid"][3])
			cs.shape = rs
			cs.position = Vector2(float(e["solid"][0]) + rs.size.x / 2.0, float(e["solid"][1]) + rs.size.y / 2.0 - float(e["foot"][1]) * 16.0)
			body.add_child(cs)
			node.add_child(body)
		if e.has("door"):
			var a: Dictionary = catalog["anims"][e["door"]]
			var dsp := AnimatedSprite2D.new()
			dsp.name = "Door"
			dsp.sprite_frames = _strip_frames(a)
			dsp.animation = "play"; dsp.centered = false
			dsp.frame = 0
			dsp.position = Vector2(a["offset"][0], float(a["offset"][1]) - float(e["h"]))
			node.add_child(dsp)
			doors.append(dsp)


func set_door(door: AnimatedSprite2D, open: bool) -> void:
	if open:
		door.play("play")
	else:
		door.play_backwards("play")


func door_center(door: AnimatedSprite2D) -> Vector2:
	var tex: Texture2D = door.sprite_frames.get_frame_texture("play", 0)
	return door.global_position + Vector2(tex.get_width() / 2.0, tex.get_height())
