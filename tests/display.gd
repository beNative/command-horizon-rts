extends Node
# Exercise real window resizes and the OS-pixel -> canvas input path.
var failures=0

func check(result,message):
	print("PASS " if result else "FAIL ",message)
	if not result: failures+=1

func settle():
	for i in 6: await get_tree().process_frame

func press(window,position):
	for down in [true,false]:
		var event=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=position
		event.pressed=down
		window.push_input(event,false)

func run(game):
	var window=get_window()
	game.start()
	game.set_process(false)
	game.resize_ui(-1)
	game.resize_ui(-1)
	var zoom=game.cam.zoom
	for requested in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(3840,2160),Vector2i(3840,2400),Vector2i(2560,1080),Vector2i(1600,1200)]:
		window.size=requested
		await settle()
		var transform=window.get_stretch_transform()
		var extent=window.get_visible_rect().size
		var m=transform*game.hud.map_rect()
		var expected=206*0.75*minf(game.density,minf(window.size.x/1600.0,window.size.y/900.0))
		print(JSON.stringify({"request":str(requested),"output":str(window.size),"viewport":str(extent),"map_pixels":m.size.x,"expected":expected}))
		check(game.hud.size.is_equal_approx(extent) and (transform*extent).distance_to(Vector2(window.size))<2,"viewport fills the resized window")
		check(game.ui_percent==75 and absf(m.size.x-expected)<1 and absf(m.size.y-expected)<1,"minimap pixel size follows DPI and preset")
		game.cam.center_at(Vector2(24,84),true)
		press(window,m.get_center())
		check(game.cam.goal.distance_to(Vector2(56,56))<0.1 and game.cam.zoom==zoom,"physical minimap click keeps zoom")
		for action in game.hud.actions:
			if action[1]=="pause": press(window,transform*action[0].get_center())
		check(game.state=="pause","physical pause click")
		game.handle("resume")
		game.hud.queue_redraw()
		await settle()
	print("DISPLAY FAILURES ",failures)
	await game.sound.drain()
	get_tree().quit(failures)
