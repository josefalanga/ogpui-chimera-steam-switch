extends Plugin

## Adds a "Switch to Steam" button to the power menu on ChimeraOS.
##
## OpenGamepadUI's ChimeraOS support can switch to the desktop, but not back
## to Steam's game mode. This button switches back.

const SESSION_SELECT_PATH := "/usr/lib/os-session-select"
const CARD_BUTTON_SCENE_PATH := "res://core/ui/components/card_button.tscn"
const POWER_MENU_GROUP := "power_menu"
const BUTTON_LABEL := "Switch to Steam"
## ChimeraOS records the session that was active before OpenGamepadUI here.
## Returning to it keeps the autologin configuration as the user set it.
const RETURN_SESSION_FILE := ".config/chimeraos-session-return"
const DEFAULT_RETURN_SESSION := "gamescope-session-steam-plus"
## Only Steam sessions count. The file can point at OpenGamepadUI's own
## session, which would just come straight back here.
const STEAM_SESSIONS: Array[String] = ["gamescope-session-steam-plus", "gamescope-session-steam"]
## ChimeraOS's sudoers allows exactly this command without a password.
const RESTART_INPUTPLUMBER_COMMAND := "sudo"
const RESTART_INPUTPLUMBER_ARGS: Array[String] = ["-n", "systemctl", "restart", "inputplumber"]

var _switch_button: CardButton


func _ready() -> void:
	logger = Log.get_logger("SessionSwitch", Log.LEVEL.INFO)
	if not FileAccess.file_exists(SESSION_SELECT_PATH):
		logger.info("No session switcher at " + SESSION_SELECT_PATH + ". Not adding the button.")
		return
	# Overlay mode has no power menu.
	var power_menu := get_tree().get_first_node_in_group(POWER_MENU_GROUP)
	if power_menu == null:
		logger.info("No power menu. Not adding the button.")
		return
	# Plugins load before the power menu is ready.
	if not power_menu.is_node_ready():
		await power_menu.ready
	_add_switch_button(power_menu)


## The button lives in OpenGamepadUI's power menu, so it has to be removed
## when the plugin is disabled or updated.
func unload() -> void:
	if is_instance_valid(_switch_button):
		_switch_button.queue_free()


## The button goes right above the power menu's exit button.
func _add_switch_button(power_menu: Node) -> void:
	var button_scene := load(CARD_BUTTON_SCENE_PATH) as PackedScene
	if button_scene == null:
		logger.error("Unable to load " + CARD_BUTTON_SCENE_PATH + ". The button wasn't added.")
		return
	var exit_button: Control = power_menu.exit_button
	_switch_button = button_scene.instantiate()
	_switch_button.text = BUTTON_LABEL
	_switch_button.pressed.connect(_on_switch_button_pressed)
	exit_button.add_sibling(_switch_button)
	exit_button.get_parent().move_child(_switch_button, exit_button.get_index())
	# The power menu's focus group only knows the buttons it had at startup.
	var focus_group: FocusGroup = power_menu.focus_group
	focus_group.recalculate_focus()
	logger.info("Added the '" + BUTTON_LABEL + "' button to the power menu.")


func _on_switch_button_pressed() -> void:
	_restart_inputplumber()
	var return_session := _return_session()
	logger.info("Switching to " + return_session)
	var output := []
	var exit_code := OS.execute(SESSION_SELECT_PATH, [return_session], output, true)
	if exit_code != OK:
		logger.error("Unable to switch sessions (exit code " + str(exit_code) + "): " + _output_text(output))


## OpenGamepadUI's exclusive session leaves the gamepad grabbed by
## InputPlumber, which blocks it for Steam.
func _restart_inputplumber() -> void:
	var output := []
	var exit_code := OS.execute(RESTART_INPUTPLUMBER_COMMAND, RESTART_INPUTPLUMBER_ARGS, output, true)
	if exit_code != OK:
		logger.warn("Unable to restart InputPlumber (exit code " + str(exit_code) + "): " + _output_text(output))


func _return_session() -> String:
	var home := OS.get_environment("HOME")
	if home == "":
		return DEFAULT_RETURN_SESSION
	var recorded_session := FileAccess.get_file_as_string("/".join([home, RETURN_SESSION_FILE])).strip_edges()
	if recorded_session in STEAM_SESSIONS:
		return recorded_session
	return DEFAULT_RETURN_SESSION


## OS.execute returns all of the output, stdout and stderr, as one string.
func _output_text(output: Array) -> String:
	return (output[0] as String).strip_edges() if not output.is_empty() else ""
