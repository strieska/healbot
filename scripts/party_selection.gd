class_name PartySelection
extends RefCounted

var _roster: PartyRoster
var _path: String
var _confirmed: Array[String]

func _init(roster: PartyRoster, path: String = "user://party.cfg") -> void:
 _roster = roster
 _path = path
 _confirmed = roster.default_ids.duplicate()
 var config := ConfigFile.new()
 if config.load(_path) == OK:
  var saved: Variant = config.get_value("party", "members", [])
  if not roster.resolve(saved).is_empty():
   _confirmed.assign(saved)

func confirmed_ids() -> Array[String]:
 return _confirmed.duplicate()

func confirm(ids: Array[String]) -> bool:
 if _roster.resolve(ids).is_empty():
  return false
 var config := ConfigFile.new()
 config.set_value("party", "members", ids)
 var temporary := "%s.%d.tmp" % [_path, OS.get_process_id()]
 if config.save(temporary) != OK:
  return false
 var result := DirAccess.rename_absolute(temporary, _path)
 if result != OK:
  DirAccess.remove_absolute(temporary)
  return false
 _confirmed = ids.duplicate()
 return true
