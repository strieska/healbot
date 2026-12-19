class_name EncounterCatalog
extends RefCounted

# The biome arrays set the journey order and keep the resources in exported builds.
const COASTLANDS := [
 preload("res://encounters/training_ground.tres"),
 preload("res://encounters/17_tide_flooded_stair.tres"),
 preload("res://encounters/18_tide_coral_crypt.tres"),
 preload("res://encounters/19_tide_brineworks.tres"),
 preload("res://encounters/20_tide_pearl_chamber.tres"),
 preload("res://encounters/21_tide_undertow.tres"),
 preload("res://encounters/22_tide_sunken_chapel.tres"),
 preload("res://encounters/23_tide_tidal_throne.tres"),
 preload("res://encounters/24_tide_abyssal_gate.tres"),
 preload("res://encounters/25_radiant_dawn_terrace.tres"),
 preload("res://encounters/26_radiant_gilded_hall.tres"),
 preload("res://encounters/27_radiant_prism_gallery.tres"),
 preload("res://encounters/28_radiant_sunward_stair.tres"),
 preload("res://encounters/29_radiant_halo_sanctum.tres"),
 preload("res://encounters/30_radiant_mirror_court.tres"),
 preload("res://encounters/31_radiant_daybreak_throne.tres"),
 preload("res://encounters/32_radiant_solar_crown.tres"),
]

const FOREST := [
 preload("res://encounters/02_moss_bramble_gate.tres"),
 preload("res://encounters/03_moss_spore_hollow.tres"),
 preload("res://encounters/04_moss_rootbound_passage.tres"),
 preload("res://encounters/05_moss_fernstone_vault.tres"),
 preload("res://encounters/06_moss_thornwatch.tres"),
 preload("res://encounters/07_moss_oldwood_shrine.tres"),
 preload("res://encounters/08_moss_verdant_heart.tres"),
]

const VOLCANIC_LANDS := [
 preload("res://encounters/09_ember_cinder_steps.tres"),
 preload("res://encounters/10_ember_ashen_hall.tres"),
 preload("res://encounters/11_ember_coalheart_forge.tres"),
 preload("res://encounters/12_ember_flamewatch.tres"),
 preload("res://encounters/13_ember_scorched_gallery.tres"),
 preload("res://encounters/14_ember_molten_crossing.tres"),
 preload("res://encounters/15_ember_ember_throne.tres"),
 preload("res://encounters/16_ember_furnace_core.tres"),
]

const SHADOWED_RUINS := [
 preload("res://encounters/33_eclipse_shadow_gate.tres"),
 preload("res://encounters/34_eclipse_whispering_hall.tres"),
 preload("res://encounters/35_eclipse_duskmire.tres"),
 preload("res://encounters/36_eclipse_obsidian_court.tres"),
 preload("res://encounters/37_eclipse_starless_chapel.tres"),
 preload("res://encounters/38_eclipse_nightfall_throne.tres"),
 preload("res://encounters/39_eclipse_eclipse_ascent.tres"),
 preload("res://encounters/40_eclipse_dragons_eclipse.tres"),
]

const ALL := COASTLANDS + FOREST + VOLCANIC_LANDS + SHADOWED_RUINS
