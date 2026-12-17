extends SceneTree
# Compact simulation runner for the matching official Linux release template.
# Only the SceneTree harness is adapted, never the game or its tick rate.
func _initialize():
	var folder="res://.build/runner/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	save(folder+"project.godot",'config_version=5\n[application]\nrun/main_scene="res://runner.tscn"\n')
	save(folder+"runner.tscn",'[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://tests/league.gd" id="1"]\n[node name="League" type="Node"]\nscript = ExtResource("1")\n')
	var code=FileAccess.get_file_as_string("res://tests/league.gd")
	save(folder+"league.gd",code.replace("extends SceneTree","extends Node").replace("_initialize()","_ready()").replace("quit()","get_tree().quit()"))
	var pack=PCKPacker.new()
	assert(pack.pck_start("res://.build/linux_release.pck")==OK)
	for file in ["project.godot","runner.tscn","league.gd"]:
		assert(pack.add_file(("res://tests/" if file=="league.gd" else "res://")+file,folder+file)==OK)
	for file in ["battle","brain","perimeter","rules"]:
		var path="res://game/"+file+".gd"
		assert(pack.add_file(path,path)==OK)
	assert(pack.add_file("res://.godot/global_script_class_cache.cfg","res://.godot/global_script_class_cache.cfg")==OK)
	assert(pack.flush()==OK)
	quit()

func save(path,content):
	var handle=FileAccess.open(path,FileAccess.WRITE)
	handle.store_string(content)
	handle.close()
