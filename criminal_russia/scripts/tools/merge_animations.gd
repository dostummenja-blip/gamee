@tool
extends EditorScript

## ─────────────────────────────────────────────────────────
## RUN ONCE FROM THE EDITOR: File > Run (or Ctrl+Shift+X) with
## this script open, AFTER opening player.tscn at least once so
## the scene's dependencies are imported.
##
## WHY THIS EXISTS: Godot's FBX importer creates one AnimationPlayer
## PER imported scene. Since Running.fbx, Running_Jump.fbx,
## Freehang_Climb.fbx, and Illegal_Elbow_Punch.fbx were imported
## as four separate PackedScenes (each with their own copy of the
## Beta_Surface mesh + skeleton, per how Mixamo exports "with
## skin"), their baked animations live in four different
## AnimationPlayer nodes -- not the one AnimationPlayer under
## CharacterModel in player.tscn. This script copies each
## animation's data into that single shared AnimationPlayer so
## the AnimationTree in player.tscn (which expects one
## AnimationPlayer holding all clips) can actually find them.
##
## This only needs to run once. After running it, the animations
## are baked into player.tscn itself and this script doesn't need
## to run again unless you re-import one of the source FBX files.
## ─────────────────────────────────────────────────────────

const SOURCE_CLIPS := {
	"Running": "res://assets/animations/Running.fbx",
	"Running_Jump": "res://assets/animations/Running_Jump.fbx",
	"Freehang_Climb": "res://assets/animations/Freehang_Climb.fbx",
	"Illegal_Elbow_Punch": "res://assets/animations/Illegal_Elbow_Punch.fbx",
}

const PLAYER_SCENE_PATH := "res://scenes/player.tscn"
const TARGET_PLAYER_NODE_PATH := "CharacterModel/AnimationPlayer"


func _run() -> void:
	var player_scene: PackedScene = load(PLAYER_SCENE_PATH)
	if not player_scene:
		push_error("merge_animations: could not load %s" % PLAYER_SCENE_PATH)
		return

	var root: Node = player_scene.instantiate()
	var target_player: AnimationPlayer = root.get_node_or_null(TARGET_PLAYER_NODE_PATH)
	if not target_player:
		push_error("merge_animations: could not find AnimationPlayer at %s" % TARGET_PLAYER_NODE_PATH)
		root.queue_free()
		return

	var target_library: AnimationLibrary
	if target_player.has_animation_library(""):
		target_library = target_player.get_animation_library("")
	else:
		target_library = AnimationLibrary.new()
		target_player.add_animation_library("", target_library)

	var merged_count: int = 0
	var skipped_names: Array[String] = []

	for anim_name in SOURCE_CLIPS.keys():
		var source_path: String = SOURCE_CLIPS[anim_name]
		var source_scene: PackedScene = load(source_path)
		if not source_scene:
			push_warning("merge_animations: could not load %s, skipping" % source_path)
			continue

		var source_root: Node = source_scene.instantiate()
		var source_player: AnimationPlayer = _find_first_animation_player(source_root)
		if not source_player:
			push_warning("merge_animations: no AnimationPlayer found inside %s, skipping" % source_path)
			source_root.queue_free()
			continue

		var lib_names: PackedStringArray = source_player.get_animation_library_list()
		var found_any: bool = false
		for lib_name in lib_names:
			var lib: AnimationLibrary = source_player.get_animation_library(lib_name)
			for clip_name in lib.get_animation_list():
				var anim: Animation = lib.get_animation(clip_name)
				if target_library.has_animation(anim_name):
					skipped_names.append(anim_name + " (already present, not overwritten)")
				else:
					target_library.add_animation(anim_name, anim)
					merged_count += 1
					found_any = true

		if not found_any:
			push_warning("merge_animations: %s had no animations in its library" % source_path)

		source_root.queue_free()

	# Also verify the Walking clip (baked directly into
	# character_base.fbx / player.tscn's own AnimationPlayer) is
	# actually named "Walking" and not something like
	# "mixamo_com" -- the .import files set this via
	# animation/rename hints, but the merge is a good moment to
	# double check rather than assume.
	if not target_library.has_animation("Walking"):
		push_warning("merge_animations: no 'Walking' animation found in the base AnimationPlayer. Check the .import settings on character_base.fbx -- the baked clip name might not match what player.tscn's BlendTree expects (AnimNode_walk / AnimNode_idle reference &\"Walking\" by name).")

	print("merge_animations: done. Merged %d clip(s)." % merged_count)
	if skipped_names.size() > 0:
		print("merge_animations: skipped (already present): %s" % str(skipped_names))
	print("merge_animations: IMPORTANT -- this ran on an in-memory instance. Now save it: with root selected in the running instance tree, or simply re-save player.tscn from the editor after this script confirms success, so the merged library persists to disk.")

	root.queue_free()


func _find_first_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found: AnimationPlayer = _find_first_animation_player(child)
		if found:
			return found
	return null
