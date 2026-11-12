extends Plugin

## Adds a "Switch to Steam" button to the power menu on ChimeraOS.
##
## OpenGamepadUI's ChimeraOS support can switch to the desktop, but not back
## to Steam's game mode. This button switches back.

const SESSION_SELECT_PATH := "/usr/lib/os-session-select"
const CARD_BUTTON_SCENE_PATH := "res://core/ui/components/card_button.tscn"
const POWER_MENU_GROUP := "power_menu"
const BUTTON_NODE_NAME := "SwitchToSteamButton"
const BUTTON_LABEL := "Switch to Steam"
## The power menu is built after plugins load, so it's looked for on each
## frame for about 10 seconds.
const MAX_POLL_FRAMES := 600
## ChimeraOS records the session that was active before OpenGamepadUI here.
## Returning to it keeps the autologin configuration as the user set it.
const RETURN_SESSION_FILE := ".config/chimeraos-session-return"
const DEFAULT_RETURN_SESSION := "gamescope-session-steam-plus"
## Only Steam sessions count. The file can point at OpenGamepadUI's own
## session, which would just come straight back here.
const STEAM_SESSIONS: Array[String] = ["gamescope-session-steam-plus", "gamescope-session-steam"]


func _ready() -> void:
	logger = Log.get_logger("SessionSwitch", Log.LEVEL.INFO)
	if not FileAccess.file_exists(SESSION_SELECT_PATH):
		logger.info("No session switcher at " + SESSION_SELECT_PATH + ". Not adding the button.")
		return
	_add_button_once_power_menu_exists()


func _add_button_once_power_menu_exists() -> void:
	for frame in MAX_POLL_FRAMES:
		var power_menu := get_tree().get_first_node_in_group(POWER_MENU_GROUP)
		if power_menu != null and power_menu.get("exit_button") != null:
			_add_switch_button(power_menu)
			return
		await get_tree().process_frame
	logger.warn("The power menu never appeared. The '" + BUTTON_LABEL + "' button wasn't added.")


## The button goes right above the power menu's exit button.
func _add_switch_button(power_menu: Node) -> void:
	var exit_button: Control = power_menu.get("exit_button")
	var button_container := exit_button.get_parent()
	if button_container.has_node(BUTTON_NODE_NAME):
		return
	var switch_button: CardButton = (load(CARD_BUTTON_SCENE_PATH) as PackedScene).instantiate()
	switch_button.name = BUTTON_NODE_NAME
	switch_button.text = BUTTON_LABEL
	switch_button.pressed.connect(_on_switch_button_pressed)
	button_container.add_child(switch_button)
	button_container.move_child(switch_button, exit_button.get_index())
	# The power menu's focus group only knows the buttons it had at startup.
	var focus_group: Variant = power_menu.get("focus_group")
	if focus_group != null and focus_group.has_method("recalculate_focus"):
		focus_group.recalculate_focus()
	logger.info("Added the '" + BUTTON_LABEL + "' button to the power menu.")


func _on_switch_button_pressed() -> void:
	_restart_inputplumber()
	var return_session := _return_session()
	logger.info("Switching to " + return_session)
	var output := []
	if OS.execute(SESSION_SELECT_PATH, [return_session], output) != OK:
		logger.error("Unable to switch sessions: " + _first_line(output))


## OpenGamepadUI's exclusive session leaves the gamepad grabbed by
## InputPlumber, which blocks it for Steam. ChimeraOS allows this exact command
## through sudo without a password, so the switch needs no prompt.
func _restart_inputplumber() -> void:
	var output := []
	if OS.execute("sudo", ["-n", "systemctl", "restart", "inputplumber"], output) != OK:
		logger.warn("Unable to restart InputPlumber: " + _first_line(output))


func _return_session() -> String:
	var recorded_session := FileAccess.get_file_as_string("/".join([OS.get_environment("HOME"), RETURN_SESSION_FILE])).strip_edges()
	if recorded_session in STEAM_SESSIONS:
		return recorded_session
	return DEFAULT_RETURN_SESSION


func _first_line(output: Array) -> String:
	return output[0] if not output.is_empty() else ""
