extends RefCounted
class_name WorldRegistry

## Deterministic entity-ID and world-state registry.
## Keeps exploration collectibles, chests, portals, waypoints, and wild spawns
## structured for clean local persistence now and 1-3 player WebSocket sync later.

var entities: Dictionary = {}
var region_discovery: Dictionary = {}


func register_entity(entity_id: String, kind: String, region_id: String, pos: Vector3, meta: Dictionary = {}) -> Dictionary:
	var record := {
		"id": entity_id,
		"kind": kind,
		"region": region_id,
		"position": pos,
		"state": meta.get("state", "active"),
		"meta": meta,
	}
	entities[entity_id] = record
	return record


func set_entity_state(entity_id: String, state: String) -> void:
	if entities.has(entity_id):
		entities[entity_id]["state"] = state


func get_entity_state(entity_id: String, fallback: String = "active") -> String:
	if entities.has(entity_id):
		return str(entities[entity_id].get("state", fallback))
	return fallback


func mark_region_discovered(region_id: String) -> bool:
	if region_discovery.get(region_id, false):
		return false
	region_discovery[region_id] = true
	return true


func is_region_discovered(region_id: String) -> bool:
	return region_discovery.get(region_id, false) == true


func export_sync_snapshot() -> Dictionary:
	var compact_entities := {}
	for key in entities.keys():
		compact_entities[key] = entities[key]["state"]
	return {
		"regions": region_discovery.duplicate(),
		"entities": compact_entities,
	}


func import_sync_snapshot(snapshot: Dictionary) -> void:
	var regions = snapshot.get("regions", {})
	if regions is Dictionary:
		for rid in regions.keys():
			region_discovery[str(rid)] = bool(regions[rid])
	var ent = snapshot.get("entities", {})
	if ent is Dictionary:
		for eid in ent.keys():
			if entities.has(eid):
				entities[eid]["state"] = str(ent[eid])
