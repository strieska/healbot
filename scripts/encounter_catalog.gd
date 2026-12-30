class_name EncounterCatalog
extends RefCounted

const PLAYABLE_COUNT := 10

# The biome arrays set the journey order and keep the resources in exported builds.
const COASTLANDS := [
 preload("res://encounters/1-1.tres"),
 preload("res://encounters/1-2.tres"),
 preload("res://encounters/1-3.tres"),
 preload("res://encounters/1-4.tres"),
 preload("res://encounters/1-5.tres"),
 preload("res://encounters/1-6.tres"),
 preload("res://encounters/1-7.tres"),
 preload("res://encounters/1-8.tres"),
 preload("res://encounters/1-9.tres"),
 preload("res://encounters/1-10.tres"),
 preload("res://encounters/1-11.tres"),
 preload("res://encounters/1-12.tres"),
 preload("res://encounters/1-13.tres"),
 preload("res://encounters/1-14.tres"),
 preload("res://encounters/1-15.tres"),
 preload("res://encounters/1-16.tres"),
 preload("res://encounters/1-17.tres"),
]

const FOREST := [
 preload("res://encounters/1-18.tres"),
 preload("res://encounters/1-19.tres"),
 preload("res://encounters/1-20.tres"),
 preload("res://encounters/1-21.tres"),
 preload("res://encounters/1-22.tres"),
 preload("res://encounters/1-23.tres"),
 preload("res://encounters/1-24.tres"),
]

const VOLCANIC_LANDS := [
 preload("res://encounters/1-25.tres"),
 preload("res://encounters/1-26.tres"),
 preload("res://encounters/1-27.tres"),
 preload("res://encounters/1-28.tres"),
 preload("res://encounters/1-29.tres"),
 preload("res://encounters/1-30.tres"),
 preload("res://encounters/1-31.tres"),
 preload("res://encounters/1-32.tres"),
]

const SHADOWED_RUINS := [
 preload("res://encounters/1-33.tres"),
 preload("res://encounters/1-34.tres"),
 preload("res://encounters/1-35.tres"),
 preload("res://encounters/1-36.tres"),
 preload("res://encounters/1-37.tres"),
 preload("res://encounters/1-38.tres"),
 preload("res://encounters/1-39.tres"),
 preload("res://encounters/1-40.tres"),
]

const ALL := COASTLANDS + FOREST + VOLCANIC_LANDS + SHADOWED_RUINS
