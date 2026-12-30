class_name EncounterProgress
extends RefCounted

var _total: int
var _path: String
var _cleared := 0
var _saved := 0

func _init(total: int, path: String = "user://encounter_progress.cfg") -> void:
 _total = total
 _path = path
 var save := ConfigFile.new()
 if save.load(_path) == OK:
  var count: Variant = save.get_value("encounters", "cleared", 0)
  if count is int:
   _cleared = clampi(count, 0, _total)
   _saved = _cleared

func unlocked_count() -> int:
 return mini(_cleared + 1, mini(_total, EncounterCatalog.PLAYABLE_COUNT))

func is_unlocked(index: int) -> bool:
 return index >= 0 and index < unlocked_count()

func record_victory(index: int) -> Error:
 if not is_unlocked(index):
  return ERR_INVALID_PARAMETER
 if index == _cleared:
  _cleared += 1
 if _cleared == _saved:
  return OK

 var save := ConfigFile.new()
 save.set_value("encounters", "cleared", _cleared)
 var temporary := "%s.%d.tmp" % [_path, OS.get_process_id()]
 var result := save.save(temporary)
 if result == OK:
  result = DirAccess.rename_absolute(temporary, _path)
 if result == OK:
  _saved = _cleared
 else:
  DirAccess.remove_absolute(temporary)
 return result
