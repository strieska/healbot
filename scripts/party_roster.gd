class_name PartyRoster
extends Resource

const PARTY_SIZE := 3

@export var members: Array[Companion] = []
@export var default_ids: Array[String] = []

func validate() -> PackedStringArray:
 var errors := PackedStringArray()
 var seen := {}
 for member in members:
  if member == null:
   errors.append("The roster contains an empty companion.")
   continue
  if member.id.strip_edges().is_empty() or seen.has(member.id):
   errors.append("Companion IDs must be unique and nonempty: %s." % member.id)
  seen[member.id] = true
  if member.companion_name.strip_edges().is_empty():
   errors.append("A companion is missing a name: %s." % member.id)
  if member.role not in ["Tank", "Damage"]:
   errors.append("%s has an invalid role." % member.id)
  if not is_finite(member.max_hp) or member.max_hp <= 0.0:
   errors.append("%s must have positive, finite HP." % member.id)
  if not is_finite(member.damage_per_second) or member.damage_per_second < 0.0:
   errors.append("%s must have nonnegative, finite damage." % member.id)
  if member.attack_type not in Elements.AttackType.values():
   errors.append("%s has an invalid attack type." % member.id)
  if member.attributes == null:
   errors.append("%s is missing combat attributes." % member.id)
  else:
   for error in member.attributes.validate():
    errors.append("%s: %s" % [member.id, error])
   if member.attack_type == Elements.AttackType.MAGIC and not Elements.is_magic_element(member.attributes.affinity):
    errors.append("%s needs an elemental affinity to use a magical attack." % member.id)
 if resolve(default_ids).size() != PARTY_SIZE:
  errors.append("Choose three distinct roster members for the default party.")
 return errors

func resolve(ids: Variant) -> Array[Companion]:
 var party: Array[Companion] = []
 if not ids is Array or ids.size() != PARTY_SIZE:
  return party
 for id in ids:
  if not id is String:
   return []
  var member := find_member(id)
  if member == null or party.has(member):
   return []
  party.append(member)
 return party

func find_member(id: String) -> Companion:
 for member in members:
  if member != null and member.id == id:
   return member
 return null
