extends Node

const WORLD := preload("res://world/main.tscn")
const SLOT := preload("res://saves/save_slot.gd")
const PROGRESS := preload("res://saves/progress.gd")
const AUTOSAVE_SECONDS := 30.0
@onready var menu = $Overlay/Menu
var picker = preload("res://menus/class_picker.gd").new()
var settings = preload("res://menus/settings.gd").new()
var music := AudioStreamPlayer.new()
var slot = SLOT.new()
var world
var latest := {}
var save_in := AUTOSAVE_SECONDS
var save_error := false
var previous_auto_quit := true
var quitting := false

func _ready() -> void:
	previous_auto_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	menu.chosen.connect(_choose)
	$Overlay.add_child(picker)
	$Overlay.add_child(settings)
	settings.closed.connect(menu.show)
	settings.changed.connect(_apply_settings)
	add_child(music)
	music.stream = preload("res://audio/moonveil.wav")
	_apply_settings()
	picker.cancelled.connect(_show_title)
	picker.picked.connect(func(id: int): _start({}, id))
	_show_title()

func _apply_settings() -> void:
	var master: float = settings.volumes[0] / 100.0
	var gain: float = master * settings.volumes[1] / 100.0
	music.volume_db = linear_to_db(maxf(0.00001, gain))
	if gain <= 0.0:
		music.stop()
	elif not music.playing and DisplayServer.get_name() != "headless":
		music.play()
	if is_instance_valid(world):
		world.effects_volume = master * settings.volumes[2] / 100.0
		world.tips_enabled = settings.tips
		if not settings.tips and world.is_node_ready():
			world.hud.tip_left = 0
			world.tip_queue.clear()
			world.hud.queue_redraw()

func _exit_tree() -> void:
	get_tree().auto_accept_quit = previous_auto_quit
	get_tree().paused = false

func _show_title() -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
		world = null
	get_tree().paused = false
	latest = slot.read_latest()
	var message := ""
	if slot.damaged:
		message = "PREVIOUS SAVE RECOVERED" if slot.recovered else "SAVE UNREADABLE"
	menu.show_page("title", latest, message, slot.damaged)

func _select_class() -> void:
	menu.hide()
	picker.open()

func _input(event: InputEvent) -> void:
	if picker.visible and event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		picker.handle_key(event.physical_keycode if event.physical_keycode else event.keycode)

func _start(data: Dictionary, class_id := 0) -> void:
	menu.hide()
	get_tree().paused = false
	world = WORLD.instantiate()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.initial_state = data
	world.start_class = class_id
	_apply_settings()
	add_child(world)
	world.player.suppress_menu_attack = true
	world.checkpoint_requested.connect(_checkpoint)
	save_error = false
	save_in = AUTOSAVE_SECONDS
	if data.is_empty():
		_save()

func _checkpoint() -> void:
	# Coalesce item transfers and pickups into a single completed snapshot.
	save_in = minf(save_in, 0.6)

func _process(delta: float) -> void:
	if world == null or get_tree().paused:
		return
	save_in -= delta
	if save_in <= 0 and not world.recovery_pending:
		_save()

func _save() -> bool:
	save_in = AUTOSAVE_SECONDS
	if world.recovery_pending:
		world._recover_player()
	var data := PROGRESS.capture(world)
	var error: Error = slot.write(data)
	if error != OK:
		if not save_error:
			push_warning("Could not save Moonveil Island. " + error_string(error))
		save_error = true
		world.hud.show_notice("SAVE FAILED / TRY AGAIN")
		return false
	save_error = false
	latest = data
	return true

func _pause() -> void:
	get_tree().paused = true
	menu.show_page("pause", PROGRESS.capture(world), "SAVE FAILED / TRY AGAIN" if save_error else "", save_error)

func _unhandled_key_input(event: InputEvent) -> void:
	if world == null or menu.visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_pause()

func _choose(action: String) -> void:
	match action:
		"settings":
			menu.hide()
			settings.open()
		"continue":
			if not latest.is_empty():
				_start(latest)
		"new":
			if latest.is_empty() and not slot.damaged:
				_select_class()
			else:
				menu.show_page("confirm", latest)
		"cancel":
			if world == null:
				_show_title()
			else:
				_pause()
		"replace":
			_select_class()
		"resume":
			menu.hide()
			world.player.suppress_menu_attack = true
			get_tree().paused = false
		"save", "title":
			if _save():
				if action == "title":
					_show_title()
				else:
					menu.note = "SAVED  " + latest.date
					menu.warning = false
			else:
				menu.note = "SAVE FAILED / TRY AGAIN"
				menu.warning = true
		"quit", "exit", "retry":
			_request_quit()
		"discard":
			_finish_quit()

func _finish_quit() -> void:
	if quitting:
		return
	quitting = true
	if DisplayServer.get_name() != "headless":
		get_tree().paused = true
		menu.set_process_input(false)
		settings.set_process_input(false)
		music.stop()
		# Allow the audio mixer to release loop playback before teardown.
		await get_tree().create_timer(0.12, true).timeout
	get_tree().quit()

func _request_quit() -> void:
	if quitting:
		return
	if world == null or _save():
		_finish_quit()
	else:
		get_tree().paused = true
		settings.hide()
		menu.show_page("failed", {}, "", true)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_request_quit()

