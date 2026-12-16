# 辅助功能示例 Mod

这是一个**不包含任何角色资源**的 Mod，只演示三件事：

1. `keybinds` 声明两个自定义按键（`F7` / `Ctrl+F7`）；
2. `chat` 调整聊天面板的条数、单条上限、字号和尺寸；
3. `aux_script` 指向自带脚本，由脚本接管按键逻辑和 HUD。

## 安装

把整个 `mod-example` 目录压成 zip（压缩包里套不套一层都行，安装时会自动找
最近的 `config.json` 并提平），在「设置 → Mod」里点「添加」选中 zip。

装完会立刻弹出描述面板，显示 `description` 和这份 README。

## 目录约定

```
mod-example/
├── config.json         # 必需：元数据 + 辅助功能声明
├── README.md           # 可选：描述面板正文
├── cover.png           # 可选：封面（也认 preview.png / thumbnail.png）
└── example_helper.gd   # 可选：aux_script 指向的脚本
```

只放角色 / 关卡 / 配饰资源的 Mod 不需要 `keybinds` / `chat` / `aux_script`。

## 写自己的辅助功能

* **自定义按键**：在 `keybinds` 里写 `{"action": "你的动作名", "keys": ["F8"]}`，
  也支持 `{"你的动作名": "F8"}` 的字典写法，组合键写成 `"Ctrl+F8"` / `"Shift+A"`。
  改游戏自带的 action 也行，停用时会还原成原事件。
* **聊天面板**：`chat` 支持 `max_lines` / `max_length` / `font_size` /
  `width` / `height` / `x` / `y`，只写想改的字段，停用后回到出厂值。
* **更多功能**：写一个脚本填进 `aux_script`，实现 `apply(root)` 挂东西、
  `reset()` 撤销、`uninstall(root)` 清理自己在 `user://` 留下的文件。
  脚本会自动挂到 `GameCanvs` 下，`_process` / 信号都能用。

## 清理残留

Mod 在 `user://` 下写的配置文件 / 缓存不会跟着 `mods/` 目录一起删。写
`uninstall(mod_root)`，玩家点「删除」时会调用一次：

```gdscript
func uninstall(mod_root: String) -> void:
    if FileAccess.file_exists("user://my_mod_settings.json"):
        DirAccess.remove_absolute("user://my_mod_settings.json")
```

调用顺序是 `reset()` → `uninstall(root)` → 删目录，所以这时候
`mod_root` 里的 `config.json` 还读得到。正常开关 Mod **不会**触发它。

> 不要用 `aux.gd` 当文件名：Windows 上 `AUX` 是保留设备名，读不到文件。
