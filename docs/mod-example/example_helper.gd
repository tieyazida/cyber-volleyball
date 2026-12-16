extends Node
## 辅助功能示例：Mod 自带脚本。
##
## `ModLoader` 会实例化本脚本并挂到 `GameCanvs` 下（所以 `_process` / 信号能跑），
## 启用时调 `apply(root)`，停用或重新应用前调 `reset()`，
## 玩家点「删除」时调一次 `uninstall(root)`（此时 Mod 目录还在）。
## 三个方法都可以不写，只实现需要的那个。

## 按键对应的动作名必须和 config.json 的 `keybinds[].action` 一致。
const ACTION_CHAT := "ModExampleChat"
const ACTION_QUICK := "ModExampleQuick"
## 这个 Mod 自己写的本地文件。删 Mod 时游戏不会管它，得自己清。
const HINT_COUNT_PATH := "user://mod_example_hint_count.txt"

var _hint: Label
var _open_count := 0


func apply(mod_root: String) -> void:
	# 这里只做一个最小的可见反馈：屏幕左上角显示 Mod 已启用。
	# 真实 Mod 可以在这里加 HUD、接管按键、监听 Game 的信号等。
	set_meta("mod_root", mod_root)
	_open_count = _read_hint_count()
	_hint = Label.new()
	_hint.text = "辅助功能示例已启用（F7 打开聊天，已开 %d 次）" % _open_count
	_hint.add_theme_color_override("font_color", Color(0.5, 0.9, 0.7))
	_hint.position = Vector2(24, 96)
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)

	# 按键动作由 config.json 的 keybinds 建好，这里只负责响应。
	# 用 `_unhandled_input` 而不是 `_input`：输入框正在打字时不该抢键。
	set_process_unhandled_input(true)


func reset() -> void:
	# 撤销 apply() 里挂的一切。不撤销的话停用后 HUD 会留在屏幕上。
	if is_instance_valid(_hint):
		_hint.queue_free()
		_hint = null
	set_process_unhandled_input(false)


## 只在玩家点「删除」时调用一次，顺序是 reset() → uninstall() → 删目录。
## 这里清理自己在 user:// 留下的文件；不写的话删了 Mod 再装回来，
## 之前累计的次数还在。
func uninstall(mod_root: String) -> void:
	print("[mod-example] 正在卸载，Mod 根目录还在：", mod_root)
	if FileAccess.file_exists(HINT_COUNT_PATH):
		DirAccess.remove_absolute(HINT_COUNT_PATH)


func _read_hint_count() -> int:
	if not FileAccess.file_exists(HINT_COUNT_PATH):
		return 0
	return int(FileAccess.get_file_as_string(HINT_COUNT_PATH).strip_edges())


func _save_hint_count() -> void:
	var file := FileAccess.open(HINT_COUNT_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(str(_open_count))
	file.close()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION_CHAT):
		var canvas := get_parent()
		var chat: Variant = canvas.get("player_message") if canvas else null
		if chat and chat.has_method("vis_change"):
			chat.call("vis_change")
		_open_count += 1
		_save_hint_count()
		if is_instance_valid(_hint):
			_hint.text = "辅助功能示例已启用（F7 打开聊天，已开 %d 次）" % _open_count
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(ACTION_QUICK):
		# 自定义按键不一定非要做游戏动作，也可以只发一条本地提示。
		print("[mod-example] Ctrl+F7 被按下，Mod 根目录 = ", get_meta("mod_root", ""))
		get_viewport().set_input_as_handled()
