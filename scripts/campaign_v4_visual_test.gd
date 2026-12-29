extends SceneTree
const PLANNER=preload("res://scripts/campaign_v4_test.gd")
var game
var operations:=0
var failure:=""
func _initialize() -> void:call_deferred("_run")
func button(node:Node,copy:String) -> Button:
	if node is Button and node.text==copy:return node
	for child in node.get_children():
		var found:=button(child,copy)
		if found:return found
	return null
func first_button(node:Node) -> Button:
	if node is Button and node.is_visible_in_tree() and not node.disabled:return node
	for child in node.get_children():
		var found:=first_button(child)
		if found:return found
	return null
func press(copy:String) -> bool:
	var control:=button(game,copy)
	if control==null or control.disabled:
		failure="Button unavailable: "+copy+" screen="+game.screen_mode
		return false
	control.pressed.emit()
	operations+=1
	return true
func _run() -> void:
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	press("ゲーム開始")
	for step in range(1400):
		await process_frame
		await process_frame
		if not failure.is_empty():break
		if game.screen_mode=="ending":break
		match String(game.screen_mode):
			"event":
				var next:=button(game,"次へ")
				if next==null:next=button(game,"イベント完了")
				if next:next.pressed.emit();operations+=1
				else:failure="Missing event continuation"
			"battle":
				if game.battle_busy:continue
				var action:="attack"
				if not game.model.active_battle.definition.get("fixedLoss",false):
					var plan:Array=PLANNER.new().plan(game.model)
					if plan.is_empty():failure="Insufficient army in UI battle";break
					action=String(plan[0])
				game.battle_widgets.actionButtons[action].pressed.emit()
				operations+=1
				while game.battle_busy and game.screen_mode=="battle":await process_frame
			"base":
				if button(game,"HARA MAXイベントを開始"):press("HARA MAXイベントを開始")
				else:press("目的へ進む  →")
			"result":
				var proceed:=first_button(game.footer_panel)
				if proceed:proceed.pressed.emit();operations+=1
				else:failure="Missing result continuation"
			"rooms":
				var goal:Dictionary=game.model.progression_objective()
				var cid:=String(goal.get("characterId","village_girl_01"))
				var actions:Array=game.model.available_character_actions(cid)
				var selected:Dictionary={}
				for action in actions:
					if action.id==goal.get("characterActionId","action_c"):selected=action
				if selected.is_empty():failure="No growth action in room";break
				press(String(selected.displayName))
			"stage":
				var goal:Dictionary=game.model.progression_objective()
				if goal.action!="explore":press("ステージを去る")
				else:press({"advance":"さらに進む","search":"ここを探索する","backtrack":"一つ前へ"}.get(goal.get("command","search"),"ここを探索する"))
			_:
				failure="Unhandled UI screen: "+game.screen_mode
	if not game.model.state.ending or game.model.state.characters.size()!=13:failure+=" Incomplete campaign"
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://campaign_v4_final.png")
	print("CAMPAIGN_V4_REAL_UI_%s operations=%d characters=%d turns=%d goblins=%d %s" % ["PASS" if failure.is_empty() else "FAIL",operations,game.model.state.characters.size(),game.model.state.turn,game.model.state.goblinCount,failure])
	game.queue_free()
	await create_timer(.15).timeout
	quit(0 if failure.is_empty() else 1)
