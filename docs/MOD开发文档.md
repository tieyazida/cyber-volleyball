# 赛博排球 Mod 开发文档

| 我想… | 看这里 |
|---|---|
| 装 mod、让角色出现在选人界面 | §1、§2 |
| 给 mod 加自定义按键 / 改聊天面板 / 挂自己的脚本 | §1.5 ~ §1.7 |
| 写 README、封面、让 mod 列表好看 | §1.8 ~ §1.9 |
| 加配饰 / 加关卡 | §2.6、§2.7 |
| 查某个 API 在不在、签名是什么 | §3 ~ §7 |
| 做「自由出球」相关的技能 | §8 |
| 抄一个能跑的完整 mod | §9、`docs/mod-example/` |
| 把 mod 发到游戏内的「模组市场」 | §1.12 |
| 玩家删 mod 时清掉自己写的配置 / 缓存 | §1.7（`uninstall()`） |
| 排查「角色是木桩 / 球不听话 / 脚本被拒」 | §10 |

环境：引擎 Godot 4.6（GDScript 2.0），mod 目录 `user://mods/`
（Windows 上通常是 `C:/Users/<你>/AppData/Roaming/Godot/app_userdata/Cyber Volleyball/mods/`），
日志 `user://logs/godot.log`。

---

## §0 相对 v0.67.3 文档的变更

> 本文档随 **0.69.6** 更新。0.1 ~ 0.4 是上一版（v0.67.3）对更早文档的修正，
> **0.5 是 v0.67.3 → 0.69.4 的变更** —— 这一版 Mod 系统几乎重写，
> 只照着旧文档写「角色 mod」还能跑，但会漏掉一半能力。
> **0.6 是 0.69.6 的新增**（卸载钩子 + 市场仓库命名收紧）。

### 0.1 旧文档里写错或已失效的条目

这几条如果不改，照着写一定跑不通：

| 旧文档位置 | 问题 | 实际情况 |
|---|---|---|
| §5.2 `ball.ball_dig_rpc()` | **不存在**。`ball_dig_rpc` 是 **Player** 的方法 | `player.ball_dig_rpc()` |
| §8 类名 `MouseController` | 类名是 **`MouseNode`**（文件 `Scene/mouse_node.gd`） | `Game.map.mouse_node` |
| §8 动作名 `Click` / `Select` | InputMap 里**没有这两个动作** | `FreeAtk`（鼠标左键）/ `FreeDig`（鼠标右键） |
| §8 `Input.is_action_just_pressed("Select")` | 恒为 false，鼠标传球永远判断不到 | 改成 `"FreeDig"` |
| §5.1 球 `weight = 200` | 那是 `Unity` 基类的默认值。`ball.tscn` 里写的是 **2000**，但 `base_map.tscn` 把场上那颗球覆盖成 **1000**。按 200 算，落点会差出几倍 | `ball.weight` 读实际值（场上恒为 1000） |
| §6.3 「`send_message` 不存在，别用」 | **错误**。它存在，游戏自己的 `mod_box.gd` 就在用 | `GameCanvs.player_message.send_message(text, color)` |
| §2 字段表 | 漏了 `player_name`；且 `index` **不会**写进 Player | 见 §2.1 |
| §2 `display_name` | 曾被 `_update_display_name()` 覆盖成内部名 | 0.69 起只有命中翻译条目才改写，mod 角色保留原值（§2.4） |

### 0.2 变更的接口

> 下表是 v0.66.6 → v0.67.3 的改动，**0.69.4 没有再动这些签名**（可以直接照用）。

| 接口 | v0.66.6 | v0.67.3 |
|---|---|---|
| `on_player_dig` 信号 | `(type)` | **`(type, is_cancel, angle, length)`** |
| `on_player_atk` 信号 | `(type)` | **`(type, is_custom, angle, length)`**（第二参是「是否自定义方向」，不是 `is_cancel`） |
| `dig_rpc` | 直接透传 length | 先 `length = snapped(length, 0.01)` 再透传 |
| `atk_rpc` | 无自定义角度 | **新增 `atk_rpc(type, angle)`**，`angle` 非零即走自定义方向 |
| `ActionNode._process` | 常开 | **只在 `state == AI` 时开启**（`OnStateChange` 里 `set_process(value == State.AI)`） |
| `Player` 属性 | 无难度 | **新增 `difficult: Player.Difficult`**，由 `on_team_difficult_changed()` 接收（这是方法，不是信号） |
| `ActionNode` 难度 | 无 | **新增 `on_difficult_changed(value)`** 与 6 个开关（§3.7） |
| `ActionNode` 音频 | 无 | **新增 `get_audio_path()` / `summon_audio()` / `play_audio()`** |

### 0.3 新增接口（旧文档完全没有）

`PlayerConfig` 全套静态方法与对象池、`Unity` 的力系统（`add_force` / `clear_force` / `force_arr` / `stop`）、
`BaseForce` / `PerpendicularForce` 对象池、`Tool` 的抛物线求解（`calculate_pass_ball` / `calculate_thrust_direction` / `simulate` 等，见 §7）、
`Ball` 的 `caculate_x()` / `update_path_line()` / `target_position` / `path_line` / `shoot_line_low` / `shoot_line_high` / `orin_weight` / `pending_force` / `is_in_async` / `can_ace`、
`MouseNode` 的 `is_active_mode` / `enter_mode()` / `exit_mode()` / `mouse_sprite`、
`Team` 的 `pass_ball_player` / `shoot_ball_player` / `first_dig_player` / `ground_size` / `other_team_ground_size`、
`RangeArea`（`player.atk_area`）、`Defend`（`player.defend`）、
以及 mod 可覆盖 `Level/Levels/`、`Level/Scripts/`。详见后面各章。

### 0.4 已从本文删除的内容

`MouseController` 类名、`Click`/`Select` 动作名、`ball.ball_dig_rpc()`、
「`send_message` 不存在」的提示、以及按 `weight = 200` 计算球的示例。

### 0.5 v0.67.3 → 0.69.4：Mod 系统重写

| 项目 | v0.67.3 | 0.69.4 |
|---|---|---|
| 目录扫描 | 各处自己拼 `user://mods/<名>/` | 统一走 `ModLoader.list_enabled_roots()`（§6.8） |
| 压缩包结构 | 只认「解压出来就是 mod 根」 | `find_config_root()` 广度优先找**最近**的 `config.json`，`flatten()` 把多套的目录提平成一层 |
| 缺 `config.json` | 安装失败并删临时目录 | **照装**，用文件夹名当 Mod 名，黄字提示一句 |
| 描述 | 只有列表标题 | `description` 小字 + `README.md` 正文 + 描述面板（§1.8） |
| 辅助功能 | 无 | `keybinds` / `chat` / `aux_script`，装完立刻生效，停用立刻还原（§1.5 ~ §1.7） |
| README | 无 | `MarkdownRenderer` 排版 + 自动分页（§1.9） |
| 配置读取 | 每个类各写一份 JSON→tres | 抽到 `ConfigResource` 基类，反射映射（§1.10） |
| 脚本黑名单 | 只查 `Player/Actions/<名>.gd` | **不变**；`aux_script` 不经过校验，见 §10 |

### 0.6 0.69.6 新增

| 项目 | 之前 | 0.69.6 |
|---|---|---|
| 卸载钩子 | 只有 `reset()`，删目录时 Mod 的 `user://` 残留没人清 | `aux_script` 可再实现 `uninstall(mod_root)`，只在删除时调一次（§1.7） |
| 实例管理 | `ModLoader._aux_instances` 是裸数组，删 A 会连 B 一起通知 | 改成 `{Mod 根目录: 实例}`，`ModLoader.uninstall(root)` 只影响目标 Mod |
| 市场仓库命名 | 裸 `cvmod` 也能通过过滤 | **必须有后缀名**：`cvmod-<名>`；`cvmod` / `cvmod-` 都不算（§1.12） |

---

## §1 Mod 基础

### 1.1 目录结构

```
mods/<mod_name>/
├── config.json                    # 元数据 + 辅助功能声明（强烈建议写）
├── README.md                      # 可选：描述面板正文（Markdown）
├── cover.png                      # 可选封面（也认 jpg/jpeg/webp、preview、thumbnail）
├── example_helper.gd              # 可选：aux_script 指向的脚本
├── Player/
│   ├── Configs/<角色名>.json      # 角色配置（游戏会生成同名 .tres 缓存）
│   ├── Actions/<角色名>.gd        # 动作脚本，extends ActionNode
│   ├── Players/<角色名>.tscn      # 自定义角色场景，缺省用内置 player.tscn
│   └── Audios/<音效名>.wav        # 可选：play_audio() 找的就是这里
├── Accessory/Configs/<配饰名>.tres|.saving
├── Level/
│   ├── Levels/<关卡名>.tres|.json # 关卡资源
│   └── Scripts/<关卡名>.gd        # 关卡脚本，按 resource_name 配对
└── ...
```

几条硬约定：

- `Level/Levels/` 放关卡资源，`Level/Scripts/<resource_name>.gd` 放关卡脚本，
  由 `Scene/Level/BaseLevel.gd` 扫描加载。
- 角色名**全局唯一**，和内置角色（SecondAtker / SubAtker / MainAtker 等）同名会互相覆盖。
- 文件夹名以 `_` 开头的 mod 会被整体跳过（这就是「停用」）。
- **一个 Mod 必须只有一层目录**。压缩包里多套几层没关系，安装时会自动提平（§1.3）；
  但手写进 `user://mods/` 时别自己套两层，否则停用会失效。
- 只有角色 / 关卡 / 配饰资源的 Mod 不需要 `keybinds` / `chat` / `aux_script`，
  只写 `mod_name` + `description` 就够。

### 1.2 config.json 字段表

读取入口是 `ModLoader.read_config(root)`，坏 JSON / 文件不存在都返回空字典，
调用方按「无元数据」降级，不会中断安装。

| 字段 | 类型 | 说明 |
|---|---|---|
| `mod_name` | String | Mod 名，也是安装后的文件夹名。缺省退回目录名（去掉 `_` 前缀） |
| `description` | String | 列表条目上那行小字。兼容旧写法 `descript` / `desc`，优先级 `description` > `descript` > `desc` |
| `keybinds` | Array / Dictionary | 自定义按键，两种写法都行（§1.5） |
| `chat` | Dictionary | 聊天面板参数，只写想改的字段（§1.6） |
| `aux_script` | String | 相对 Mod 根目录的脚本路径（§1.7） |

最小可用：

```json
{
    "mod_name": "我的角色包",
    "description": "三个新角色 + 一套关卡"
}
```

### 1.3 安装与卸载

必须**在游戏内**安装：设置 → Mod → 添加 → 选 zip。流程在 `Scene/Setting/mod_box.gd`：

1. 解压到 `user://mods/.install_<时间戳>/` 这个**临时目录**（`.` 开头，扫描会跳过，
   安装过程中列表里不会冒出半个 Mod）
2. `ModLoader.find_config_root()` **广度优先**找离解压目录最近的 `config.json`，
   最多下探 4 层，`__MACOSX/` 整枝跳过
3. `ModLoader.flatten()` 把那个目录里的内容上移到解压目录，删掉空壳和 `__MACOSX`
4. 定最终目录名（见下面的「更新」），把临时目录整体挪过去
5. `_load_mod()` 建列表条目 → `apply_aux_features()` → 弹出描述面板

所以下面这些包都能装：

```
my_mod.zip
├── config.json                 ← 直接就是根，不动

my_mod.zip
└── my_mod/                     ← 多套一层，提平
    └── config.json

my_mod.zip
└── my_mod/my_mod/config.json   ← 多套两层也行（≤4）

my_mod.zip                      ← macOS 打的包，__MACOSX 会被丢掉
├── __MACOSX/._config.json
└── real/config.json
```

失败与降级：

- **缺 `config.json` 不算失败**：按文件夹名装，黄字提示「Mod 缺少 config.json，已按文件夹名安装」。
- `config.json` 解析失败 → `read_config()` 返回空字典，按文件夹名装（这条不弹提示，
  只有日志里 `Mod config.json 解析失败` 一行）。
- 提平时遇到同名文件冲突 → 放弃提平，退回嵌套路径，日志 `Mod 目录提平失败`。
  这种 Mod 还能用，但停用只改外层目录，可能不生效，建议作者自己打包成单层。
- 同名 Mod 已存在 → 先删旧目录再装（**先解压到临时目录再替换**，中途失败不会
  把玩家正在用的旧版本删掉）。

启动时 `_load_existing_mods()` 也会对每个目录跑一次 `flatten()`，
所以旧版本留下的多层目录会在下次启动时自动收敛。

卸载在 Mod 面板点「删除」，删的是**最外层**目录（`user://mods/<名>`），
日志打 `Mod 已删除: <path>`。

### 1.3.1 从市场更新

市场里已装的 Mod 会显示「更新」按钮（判定见 §1.12）。更新走
`ModLoader.install_zip(zip, replace_root)`，和首装的区别只有**目录名**：

| | 首装 | 更新 |
| --- | --- | --- |
| 目录名 | `config.json` 的 `mod_name` | **沿用旧目录**（含停用前缀 `_`） |
| 停用状态 | 默认启用 | **保留** |
| 旧版本 | 不存在 | 先解压到临时目录，成功后才替换 |

两个必须知道的后果：

- **改 `mod_name` 不会改已装玩家的目录名**。目录是玩家本地的标识，
  市场按「安装记录 → 目录」定位，改名会让旧目录变孤儿。新装玩家才会用新名字。
- **停用中的 Mod 也能更新**。更新完还是停用，不会被悄悄启用。

更新完会重建设置页的本地 Mod 列表（信号 `ModMarketPanel.mods_changed`），
所以名字 / 描述 / 封面都会立刻换成新的，不用重启游戏。

删除前会先调 `ModLoader.uninstall(root)`（§1.7）：如果这个 Mod 有 `aux_script`，
它的 `uninstall(root)` 会在这里被调用一次，**此时目录还在**，脚本可以读自己的
`config.json` 来决定要清理哪些 `user://` 文件。没有 `aux_script` 的纯资源 Mod
直接删目录，不做任何通知。

> 游戏**不会**自动删除 mod。日志里出现 `Mod 已删除:` 只说明有人点了删除按钮。

### 1.4 启用 / 停用

面板上的复选框只是给文件夹加 / 去 `_` 前缀：

| 状态 | 文件夹名 | 结果 |
|---|---|---|
| 启用 | `mods/MyMod/` | 正常加载 |
| 停用 | `mods/_MyMod/` | `list_enabled_roots()` 跳过 |

只认 `user://mods/` 下的**第一层**目录名。这就是为什么安装时必须提平：
如果真实根在 `mods/Foo/Foo/`，给外层加下划线后扫描仍会顺着嵌套找到里面的
`config.json`，停用等于没生效。

切换会立刻调 `ModLoader.apply_aux_features()`，按键和聊天面板当场生效 / 还原，
不用重启游戏。

### 1.5 辅助功能之一：自定义按键（keybinds）

两种写法等价：

```json
"keybinds": [
    { "action": "ModQuickChat", "keys": ["F7"] },
    { "action": "ModPanel",     "keys": ["Ctrl+F7", "Shift+F8"] }
]
```

```json
"keybinds": {
    "ModQuickChat": "F7",
    "ModPanel": ["Ctrl+F7", "Shift+F8"]
}
```

- `action` 就是 `InputMap` 的动作名，脚本里 `Input.is_action_pressed("ModQuickChat")`。
- 键名走 `OS.find_keycode_from_string()`，写 `F7` / `A` / `Space` / `Escape` 这类；
  组合键写 `Ctrl+F7` / `Shift+A` / `Alt+Enter`。
- **修饰键必须写在前面**。解析逻辑是「按 `+` 切段，最后一段当键码，整串查
  `ctrl` / `shift` / `alt` 子串」，所以 `F7+Ctrl` 会被解析成 **Ctrl 键**（实测），
  写成 `Ctrl+F7` 才对。
- 绑定的是 `physical_keycode`，换键盘布局不会错位。
- **可以覆盖游戏自带 action**：会先备份原始事件，停用 / 重应用时还原。
- 由 Mod 新建的 action 在停用时直接 `InputMap.erase_action()` 删除。
- 多个 Mod 抢同一个 action 时，按目录遍历顺序后应用的覆盖前面的（最后一次生效）。
  但要注意：**两个 Mod 都新建同一个原本不存在的 action 时，第二个 Mod 会把
  第一个 Mod 的绑定当成「游戏自带」备份下来**，全部停用后这个 action 仍然存在、
  事件是第一个 Mod 的。要么各用各的 action 名，要么在 `aux_script` 里自己收尾。

`ModLoader.apply_aux_features()` 是**幂等**的：每次都先 `reset_aux_features()`
再按目录顺序重新叠加，所以不会越点越多。

### 1.6 辅助功能之二：聊天面板（chat）

```json
"chat": {
    "max_lines": 100,
    "max_length": 200,
    "font_size": 16,
    "width": 460,
    "height": 280,
    "x": 40,
    "y": 60
}
```

| 字段 | 作用 | 缺省 |
|---|---|---|
| `max_lines` | 保留多少条历史 | 不改 |
| `max_length` | 单条消息字符上限 | 不改 |
| `font_size` | 字号，**已显示的历史消息也会改** | 不改 |
| `width` / `height` | 面板尺寸，必须两个都 > 0 才生效 | 不改 |
| `x` / `y` | 面板位置，可只写一个 | 不改 |

只写想改的字段。出厂默认值在第一次应用前从当前实例采样并存进 `_chat_defaults`，
停用一律回到这份**快照**，不是回到「上一次 Mod 改完的值」。

### 1.7 辅助功能之三：自带脚本（aux_script）

```json
"aux_script": "example_helper.gd"
```

路径相对 Mod 根目录，可以带子目录（`helper/main.gd`）。约定：

```gdscript
extends Node            # 也可以 extends RefCounted，甚至完全不继承

func apply(mod_root: String) -> void:
    # 启用时调用一次。mod_root 是 "user://mods/<名>"，可用来拼自己的资源路径

func reset() -> void:
    # 停用 / 重新应用前调用，撤销 apply() 里挂的一切

func uninstall(mod_root: String) -> void:
    # 只在玩家点「删除」时调用一次，用来清理自己在 user:// 留下的东西
```

- 三个方法都是可选的，实现哪个调哪个。
- `extends Node` 的实例会被 `add_child` 到 **`GameCanvs`** 下，
  所以 `_process` / `_unhandled_input` / 信号都能正常跑。
- `RefCounted` 不会被挂树，只当纯逻辑对象用。
- 纯 `Object`（不带引用计数）会在释放时手动 `free()`，不要自己再 free。
- 重新应用（改任意 Mod 的开关）会先对所有旧实例调 `reset()` 再销毁，然后重建。
  所以 `reset()` 必须真的把东西撤干净，否则会看到 HUD 叠两层。
- `uninstall()` **只在删除时调一次**，正常开关 Mod 不会触发。调用顺序是
  `reset()` → `uninstall(root)` → 释放实例 → 删目录。也就是说：
  * 它**早于**目录删除，`mod_root` 里的 `config.json` / 资源这时都还读得到；
  * 它**晚于** `reset()`，所以挂在游戏里的东西已经撤掉了，这里只清磁盘；
  * 它只对**被删的那个** Mod 调，不会牵连其他 Mod 的脚本；
  * 删完之后不会再调 `reset()`，别把清理逻辑两边都写。
- **停用中的 Mod 也会收到 `uninstall()`**：这时没有活实例，`ModLoader` 会临时
  实例化脚本、只调 `uninstall()`，不会调 `apply()`（停用状态不会被打破）。
- 同一次删除里 `uninstall()` **只会跑一遍**，重复调用 `ModLoader.uninstall()`
  直接返回 `false`。清理逻辑不用自己防重入。
- 兼容写法：实现 `cleanup(root)` 也会被认（早期文档里的名字），
  `uninstall()` 优先。

#### 清理自己的残留

Mod 在 `user://` 下建的文件（配置文件、缓存、存档）**不会**跟着 `mods/` 目录一起
删掉。想清干净就写 `uninstall()`：

```gdscript
extends Node

const SETTINGS_PATH := "user://my_mod_settings.json"

func uninstall(mod_root: String) -> void:
    # mod_root 还在，可以读 config.json 决定删什么
    if FileAccess.file_exists(SETTINGS_PATH):
        DirAccess.remove_absolute(SETTINGS_PATH)
    # 自己建的子目录：先删里面的文件再删目录
    var cache_dir := "user://my_mod_cache"
    if DirAccess.dir_exists_absolute(cache_dir):
        for file in DirAccess.get_files_at(cache_dir):
            DirAccess.remove_absolute(cache_dir.path_join(file))
        DirAccess.remove_absolute(cache_dir)
```

不要在这里删 `mod_root` 自己 —— 游戏马上就会删，脚本再删一次会撞上
「目录已不存在」的报错。也不要在 `uninstall()` 里 `queue_free()` 自己，
实例由 `ModLoader` 回收。

> **不要用 `aux.gd` 当文件名。** `AUX` 是 Windows 的保留设备名，
> `FileAccess.open()` 会直接失败，脚本永远加载不上。同理避开 `con.gd` / `nul.gd` / `prn.gd`。

完整可跑的例子在 `docs/mod-example/`：`config.json` + `README.md` + `example_helper.gd`，
直接压成 zip 就能装。

### 1.7.1 麦克风权限（语音类 Mod）

Android 的 `RECORD_AUDIO` 是危险权限：APK 里没声明时，运行时申请一定失败，Mod 也改不了
manifest。游戏现在已经在 Android 包里声明了 `RECORD_AUDIO` 与
`MODIFY_AUDIO_SETTINGS`（由 `export_presets.cfg` 生成，可用 `aapt2 dump permissions`
核对），**Mod 只需要在玩家真正开麦前调一次 autoload**：

```gdscript
var ok: bool = await Microphone.ensure_permission()
if not ok:
    return    # 玩家拒绝，提示文案自己决定
# 这里再去建 AudioStreamMicrophone + AudioEffectCapture
```

接口（`Game/MicrophonePermission.gd`，autoload 名 `Microphone`）：

| 方法 / 常量 | 说明 |
|---|---|
| `await ensure_permission(timeout := 15.0) -> bool` | 未授权时弹系统框并等结果；已授权立刻返回 `true`；非 Android 直接 `true` |
| `is_granted() -> bool` | 只查状态，不弹框 |
| `is_supported() -> bool` | 当前平台是否有这套权限（只有 Android 为真） |
| `permission_resolved(granted: bool)` | 每次有结果时发一次，可用来更新 UI |
| `ANDROID_PERMISSION` / `ANDROID_PERMISSION_SHORT` | `android.permission.RECORD_AUDIO` / `RECORD_AUDIO`，真机两种写法都认 |

几条必须遵守的约定：

- **不要 `_ready()` 里调**。游戏自己从不主动申请，不玩语音的玩家不该看到权限框；
  只在玩家点「开麦」/按住说话那一刻调。
- 被拒绝返回 `false`，不抛错也不重试；要不要再弹由 Mod 决定（Android 第二次可能
  直接不弹，属系统行为，别写成死循环）。
- 等待用的是帧数而不是墙钟：系统弹窗盖住时主循环会停，墙钟照走，用时间戳会把
  「玩家多想了几秒」误判成超时。授权结果在 `NOTIFICATION_APPLICATION_RESUMED` 之后
  还会多等 6 帧，避免系统状态没来得及刷新。
- 同帧多次调用共用同一次系统弹窗，不会叠出两个框。
- 采集与传输不归游戏管：用 Godot 自带 `AudioStreamMicrophone` + `AudioEffectCapture`，
  走游戏现有的 `multiplayer` 连接即可，不需要 Steam。

> 只有 Android 需要这套。桌面 / Linux 服务器版没有危险权限，`ensure_permission()`
> 恒为 `true`，调用方不用写平台分支。macOS 预设的 `Info.plist` 用途说明已填好，
> 但项目目前没有 iOS 目标。

### 1.8 描述面板（列表小字 / 封面 / README）

装完自动弹一次；之后点列表条目本体（勾选框和删除键除外）也会弹。

面板内容自上而下：

| 区域 | 来源 |
|---|---|
| 封面 | `cover.png/jpg/jpeg/webp`，其次 `preview.png/jpg`，再次 `thumbnail.png`，都没有就用灰底占位 |
| 标题 | `ModLoader.display_name()`：`mod_name` 优先，否则目录名去掉 `_` |
| 小字 | `ModLoader.description()`：`description` / `descript` / `desc` |
| 绿色摘要 | `ModLoader.feature_summary()`，形如 `辅助功能：自定义按键 ×2 · 聊天面板 · 脚本 example_helper.gd`；纯资源 Mod 整行隐藏 |
| 正文 | `README.md`（Markdown 渲染 + 分页，§1.9） |

列表条目本身也显示 `description`（空则整行隐藏），所以别把长段落塞进
`description` —— 那是列表里的一行小字，正文写 README。

`README.md` 文件名大小写都认：`README.md` / `readme.md` / `Readme.md` / `README.MD` / `readme.MD`。

### 1.9 README 渲染与分页

README 由 `Scene/Setting/markdown_renderer.gd`（`class_name MarkdownRenderer`）
转成 BBCode 再交给 `RichTextLabel`。它是纯函数，不碰节点、不读文件：

```gdscript
MarkdownRenderer.to_bbcode(markdown: String) -> String
```

支持的子集：

| 语法 | 渲染结果 |
|---|---|
| `#` ~ `######` | 六级标题，字号 22/19/17/16/15/14，逐级变灰 |
| `**粗体**` / `*斜体*` / `***粗斜***` | `[b]` / `[i]` / `[b][i]`；`_` 还要求词边界，`snake_case` 不会被当成斜体 |
| 行内代码 | 深底 + 暖色字 |
| 围栏代码块（三个反引号或三个波浪线） | 深底 `[code]` 块，原样保留换行 |
| `-` / `*` / `+` / `1.` / `2)` 列表 | `•` 项目符号；缩进 2 空格或 1 Tab 算一级，最多 4 级；续行自动并回上一条 |
| `> 引用` | 缩进 + 灰字 |
| 管道表格 | 首行表头加粗加深，分隔行自动跳过 |
| `---` / `***` / `___` | 分隔线 |
| `[文字](https://...)` | 可点链接，点击交给系统浏览器 |
| `[文字](#锚点)` | 只留文字，不做假链接 |
| `![alt](xxx.png)` | 面板没有图片加载权限，只显示 alt 文案 |

三条硬约束（写渲染器时踩过）：

1. **正文里的 `[` 一律转成 `[lb]`**。否则 `Array[Player]` 会被 RichTextLabel
   当成 BBCode 标签吞掉，后半篇直接消失。
2. **表格列数必须对齐**。`[table=N]` 要求每行恰好 N 个 `[cell]`，
   渲染器会少补空、多截断；自己拼 BBCode 时数量对不上会**整块不渲染**。
3. 认不出的写法按普通文本输出。宁可少一种样式，也不能把正文吃掉。

**分页**：`RichTextLabel` 的布局耗时随字符数超线性增长（实测 4k 字 ≈ 83ms、
16k ≈ 143ms、32k ≈ 461ms、64k ≈ 1146ms、项目自带 83k 的 README ≈ 1522ms），
一次性塞完整篇会卡住主线程一秒多。所以 `ModDescribePanel` 按**渲染后的 BBCode**
切页：

- 每页预算 `PAGE_BBCODE_BUDGET = 12000` 字符，单页下限 `PAGE_MIN_BBCODE = 3000`
- 切点只落在块边界 `\n\n` 上，不会把 `[table]` / `[code]` 从中间劈开
- 翻页只换 `text`，不重算分页；换页自动回到顶部
- 只有一页时整行分页控件隐藏

实测 40 节的 README 打开 9.1ms、翻页 12.7ms。
所以 README 可以放心写长，**不要**再自己截断。

### 1.10 配置转换（JSON → tres）

`ConfigResource`（`Game/ConfigResource.gd`）是 `PlayerConfig` / `AccessoryConfig` /
`ItemConfig` 的共同基类，JSON → 资源的映射只写这一份：

> 注意：`ItemConfig`（卡牌）虽然共用基类，但它的 `load_config()` **只扫
> `res://Scene/Card/ItemCard/ItemConfigs/`**，不扫 `user://mods/`。
> 所以 0.69.4 里卡牌还不能靠 mod 添加；角色和配饰可以。

```gdscript
ConfigResource.read_json(path) -> Dictionary
ConfigResource.apply_json(config, data)          # 按同名脚本变量反射赋值
ConfigResource.to_color(value) -> Color          # "#ff0000" / [r,g,b,a] / {r,g,b,a}
ConfigResource.to_vector2(value) -> Vector2      # [x,y] / {x,y}
config.get_base_data() -> Dictionary             # 反射导出，给存档 / 网络同步
```

子类只保留自己的后处理。`PlayerConfig._convert_json_to_config()` 解析后立刻
`ResourceSaver.save()` 出同名 `.tres`：

- **加载优先级 `.tres` > `.json`**。改了 JSON 而旧 `.tres` 还在 → **不生效**，必须先删 `.tres`
- 只映射 `PlayerConfig` 上真实存在的 `@export` 变量，未知字段（比如 `id`）静默丢弃
- 颜色 / 向量会自动收窄类型，其余类型原样赋值
- 落盘的 `.tres` 保留 JSON 里的 `display_name`，内存里那份只有在有翻译条目时才会被改写（§2.4）
- **生成的 `.tres` 写在 Mod 自己的目录里**（`output_dir` 就是 `<mod>/Player/Configs/`）。
  所以 Mod 目录必须可写；装在只读位置（某些平台把 pck 挂成只读）时 JSON 会转换失败，
  表现是「选人列表里看不到这个角色」。
- `Player/Configs/` **不递归**：`dir.get_files()` 只看这一层。把 JSON 塞进
  `Player/Configs/extra/` 是扫不到的。

### 1.11 多 mod 同名角色的命中顺序

`ModLoader.list_enabled_roots()` 按 `DirAccess.get_directories()` 的顺序返回
启用中的 Mod 根目录，第一个提供该角色配置的 mod 胜出。
文件夹名带空格或版本号（如 `SuperAI v0.9.14`）会改变遍历次序，
排查「改了配置没生效」时别忘了这一点。

### 1.12 发到游戏内的「模组市场」

设置 → Mod 页顶部的「模组市场」是个**无中心索引**的仓库搜索：客户端直接搜
GitHub 上名字以 `cvmod` 开头的仓库，搜到就能装。

上架只需要三步：

1. **建仓库，名字以 `cvmod` 开头并跟一个名字**：`cvmod-kgym`、`cvmod_奶龙`、
   `cvmod.the-world` 都行。分隔符（`-` `_` `.` 空格）会被剥掉当显示名，
   所以 `cvmod-kgym` 在列表里叫 `kgym`。
   **光叫 `cvmod` 不算**（`cvmod-` 这种只有分隔符没有名字的也不算）——
   GitHub 的子串搜索会带回一堆名字里正好含这三个字母的无关仓库，
   加上后缀才能区分，列表里也才有名字显示。
2. **仓库里放 `config.json`**：结构和 zip 包**完全一样**（§1.1 / §1.2）。
   多套一层也行（`cvmod-kgym/Mod/config.json`），安装时会提平。
3. **可选**：`README.md`（描述面板正文，Markdown）、`cover.png`（详情封面）。

```bash
# 最小可上架的仓库
cvmod-myhero/
├── config.json        # mod_name / description / keybinds ...
├── README.md          # 可选
├── cover.png          # 可选
└── Player/            # 和手动打的 zip 一模一样
    ├── Configs/MyHero.json
    └── Actions/MyHero.gd
```

几条要知道的：

- **不用发版、不用提交索引**。客户端搜的是仓库本身，你 `git push` 之后
  `pushed_at` 变了，已经装过的玩家会在市场里看到「更新」按钮。
- **只认原仓库**，fork 会被过滤掉，免得同一个 Mod 出现好几遍。
- **目录名以 `mod_name` 为准**。`cvmod-kgym` 下载解压出来是 `kgym-main`，
  装完会改名成 config 里的 `mod_name`（比如 `BetterQuickChat`）。名字只差大小写
  时也照样改（Windows 上要先绕一个临时名），所以 `mod_name` 建议用你想要的
  **精确写法**，别指望它自动转大小写。
- **`cover.png` 建议做成正方形**。列表缩略图只有 52×52，非方形封面（竖版海报、
  长条 banner）不会被用作缩略图，会退回成你的 GitHub 头像。方形图缩到 52px
  还能认出主色块；想让人看清字就别指望缩略图，正文写在 `description` 里。
- 下载的是 GitHub 自动打的**源码包**（`archive/refs/heads/<默认分支>.zip`），
  所以仓库里别放几十 MB 的 `.wav` / `.png` 原图 —— 整包都会被打进去，
  超过 96MB 市场会拒装。大资源建议压成 `.ogg` / `.webp`。
- 列表里的描述先用**仓库简介**（GitHub 的 Description 字段），点开详情后才换成
  `config.json` 的 `description` / `mod_name`。仓库简介空着也不影响安装，
  但写一句更好认。
- **仓库要 public**。私有仓库搜不到，源码包地址也需要登录才能下。
- 搜索用的是 `cvmod in:name`，GitHub 是**子串**匹配，`cvmodel` / `cvmodule` 这类
  无关仓库也会命中，客户端会按「`cvmod` 后面必须是分隔符」过滤掉。
  所以名字里 `cvmod` 后面一定要跟 `-` `_` `.` 或空格，**并且后面还要有名字**，
  否则搜不到。

### 1.13 脚本安全校验（黑名单）

`PlayerConfig._is_script_safe()` 对**每个** `Player/Actions/<角色名>.gd` 做**子串匹配**：

```
OS.execute            OS.shell_open         OS.create_process     OS.kill
FileAccess.remove     FileAccess.remove_absolute
DirAccess.remove      DirAccess.remove_absolute
FileAccess.open_encrypted_with_pass
ResourceSaver.save    ProjectSettings.save
ProjectSettings.load_resource_pack
JavaScriptBridge.eval
execute               create_process        shell_open
```

命中任一关键字 → 整个动作脚本被拒绝，角色退回默认 AI，日志打印
`Mod 脚本包含危险代码，已拒绝加载`。

因为是**子串匹配**，`execute` 会命中 `executed`、`execute_attack()`，连注释也算。
变量名、函数名、注释都要避开这些词。校验只对 `Player/Actions/<角色名>.gd` 做，
mod 里其他 .gd（共享模块、`aux_script`）不会被检查，但自己也应该避开。

---

## §2 角色配置（PlayerConfig）

文件：`Player/Configs/<角色名>.json`，加载成 `PlayerConfig`（`Unit/Player/player_config.gd`），
再由 `apply_config()` 把字段写进 Player。

### 2.1 字段总表

| 字段 | 类型 | 默认值 | 上限（`get_max_value`） | 说明 |
|---|---|---|---|---|
| `player_name` | String | `"player"` | — | 内部名，由**文件名**决定，不要写进 JSON |
| `display_name` | String | `"display_name"` | — | 选人列表 / 头顶显示名；有翻译条目时会被翻译覆盖，见 §2.4 |
| `cost` | int | 1 | — | 组队花费 |
| `index` | int | -1 | — | 选人列表排序（-1 排最后）。**不会**写进 Player |
| `move_speed` | float | 625 | 1000 | 移动速度 |
| `jump_speed` | float | 200 | 500 | 跳跃力度 |
| `base_defend_size` | float | 65 | 100 | 防守 / 拦网范围 |
| `base_atk_range` | float | 90 | 150 | 攻击范围 |
| `spike_force` | float | 150 | 400 | 扣球力量 |
| `set_force` | float | 100 | — | 传球力量 |
| `spike_size` | float | 1.0 | 2.0 | 扣球判定大小 |
| `st_recover_speed` | float | 0.16 | — | 体力恢复速度 |
| `jump_speed_factor` | float | 650 | — | 跳跃速度系数 |
| `base_dash_cd` | float | 1.0 | — | 冲刺冷却 |
| `st_consume_speed` | float | 0.5 | — | 体力消耗速度 |
| `set_ball_order` | int | 0 | — | 二传轮转顺序 |
| `first_dig_order` | int | 0 | — | 一传轮转顺序 |
| `spike_order` | int | 0 | — | 扣球轮转顺序 |
| `color` | Color | 白 | — | 角色颜色（sprite / 特效） |
| `outline_color` | Color | 黑 | — | 描边颜色 |

`apply_config()` 会跳过 `index`，其余字段逐个 `player.set(name, value)`。
`player.index` 由队伍在编入时另行指定，不来自配置文件。

### 2.2 完整示例（对齐内置二传）

```json
{
    "display_name": "T·S",
    "cost": 1,
    "index": 1,
    "move_speed": 800.0,
    "jump_speed": 200.0,
    "base_defend_size": 75.0,
    "base_atk_range": 120.0,
    "spike_force": 150.0,
    "set_force": 100.0,
    "spike_size": 1.0,
    "st_recover_speed": 0.25,
    "jump_speed_factor": 650.0,
    "base_dash_cd": 0.7,
    "st_consume_speed": 0.1,
    "set_ball_order": 2,
    "first_dig_order": 0,
    "spike_order": 1,
    "color": "#37D6A8",
    "outline_color": "#06372C"
}
```

### 2.3 颜色写法

```json
"color": "#00FF00"                  // 十六进制字符串
"color": [1, 0, 0, 1]               // RGBA 数组，0~1
"color": {"r": 1, "g": 0, "b": 0}   // 字典，可含 a
```

### 2.4 display_name 与内部名

`PlayerConfig._update_display_name()` 现在只在**有翻译条目**时才改写 `display_name`：

```gdscript
func _update_display_name() -> void:
    var translated = tr("Player" + player_name)
    if translated != "Player" + player_name:
        display_name = translated
    # 没有翻译条目时保留 JSON 里的 display_name
```

内置角色的中文名来自翻译表（`tr("PlayerSecondAtker")` → `二传`）；
mod 角色查不到条目，于是**原样保留你写的 `display_name`**，可以放心写中文和 `·`。

```
MainAtker -> 主攻   SecondAtker -> 二传   SubAtker -> 副攻   （翻译表命中，被改写）
T·S -> T·S          kgym -> kgym                          （无条目，保留原值）
```

只有一条要注意：`player_name`（内部名）永远是**文件名**，不是 `display_name`。
`Player/Actions/<名>.gd`、`Player/Players/<名>.tscn` 都得按内部名命名。

局内头顶标签读的是 `player.name_text`。单机时由 `GameFlow.gd` 从存档里的
`display_name` 赋值；联机时由 `Game.gd` 按房间成员写入，**AI 槽位会被清空**。
所以 mod 角色想稳定显示名字，在动作脚本里补一行：

```gdscript
player.name_text = "T·S"      # 只影响头顶标签，能显示 Unicode
```

注意联机下 `Game.gd` 会在成员同步时覆盖它；单机 / 回放不受影响。

### 2.5 静态接口

```gdscript
PlayerConfig.load_config(player_name) -> PlayerConfig
PlayerConfig.get_all_configs() -> Dictionary[String, PlayerConfig]   # 已按 index 排序
PlayerConfig.get_all_config_names() -> Array[String]
PlayerConfig.get_display_name(p_name) -> String
config.instantiate() -> Player        # 内部走对象池 PlayerConfig.pool
config.get_scene() -> PackedScene
config.get_base_data() -> Dictionary
config.get_max_value(key) -> float
config.load_action_script(player)
```

### 2.6 配饰（Accessory）

配饰和角色走的是同一套「扫 mod 目录」逻辑，但**目录名是 `Accessory/`（没有
`Player/` 前缀）**，而且支持两种后缀：

```
mods/<mod>/
└── Accessory/
    └── Configs/
        ├── my_hat.tres        # 直接是一个 AccessoryConfig 资源
        └── my_tail.saving     # 或者 JSON（.saving 是它的历史叫法）
```

`AccessoryConfig`（`Unit/Player/Accessory/accessory_config.gd`）关键字段：

| 字段 | 说明 |
|---|---|
| `display_name` | 选配饰列表里显示的名字 |
| `index` | 排序，`-1` 排最后 |
| `type` | `Type { Dress, Spike, Tail, LineTail }`，决定用哪个脚本 |
| `texture_path` | **资源路径字符串**，不是贴图本身；setter 里直接 `load(value)` |
| `z_index` / `base_size` / `offset` / `sprite_offset` | 层级 / 缩放 / 偏移 |
| `h_frames` / `v_frames` / `fps` / `animation_speed` | 序列帧动画 |
| `need_player_color` | 跟随角色颜色（`modulate = player.color`） |
| `need_drag` / `need_x_drag` / `need_y_drag` / `need_up_drag` | 是否允许玩家拖拽调整 |
| `atk` / `atked` / `dig` / `diged` / `dash` / `jump` / `score_atk` / `score_block` / `score_ace` | 触发时机（表现用） |
| `persistent` / `start_game` | 常驻 / 开局显示 |

两个坑：

1. `type` 是**枚举序号**，不是字符串。`Dress=0 / Spike=1 / Tail=2 / LineTail=3`。
   但 `Spike` 对应的 `accessory_spike.gd` **不存在**（只有 dress / tail / linetail 三个脚本），
   选 1 会在 `getScript()` 里 `load()` 失败、`set_script(null)`。要新类型得自己加脚本。
2. `texture_path` 走 `load()`，只能加载**已导入的资源**。`user://mods/` 下的 png
   在运行时不会被导入，实测 `load("user://mods/.../hat.png")` 返回 `null`
   （`Image.load()` 却能读，说明不是文件问题，是资源系统不认），
   `texture` 会是 null —— 节点还在，只是不显示。所以：
   - 想复用内置图，就写 `res://Ass/Accessory/xxx.png`；
   - 想用自己的图，只能走 `aux_script`，自己 `Image.load()` +
     `ImageTexture.create_from_image()`，再把 `texture` 赋给配饰节点。
     内置那三个 `accessory_*.gd` 没有这条路径，别指望改 JSON 就能加载自定义 png。

想发「关卡奖励配饰」，在关卡资源的 `accessory_reward: Array[String]` 里写配饰名，
通关时 `LevelManager.game_over()` 会调 `UnlockedAccessory.unlock_accessories()`。

### 2.7 关卡（BaseLevel）

关卡资源放 `Level/Levels/`，脚本放 `Level/Scripts/<resource_name>.gd`：

```
mods/<mod>/
└── Level/
    ├── Levels/my_level.tres     # 或者 .json（BaseLevel.from_json_file）
    └── Scripts/my_level.gd      # extends MapScript，实现 run()
```

`BaseLevel` 的字段：

| 字段 | 说明 |
|---|---|
| `index` | 选关列表排序，`-1` 排最后 |
| `team` / `self_team` | `Array[PlayerData]`，敌方 / 我方阵容 |
| `max_player_count` | 队伍人数上限 |
| `singal_target_score` | 单局目标分（注意拼写是 `singal`，不是 `single`） |
| `total_target_score` | 需要赢几局才结束整场（`2` = 三局两胜；星级上限是 `2n-1`） |
| `game_mode` | `Game.GameMod { VAR, STATIC, CHANGE, SUPERCHANGE }` |
| `difficulty` | `-1` 红 / `0` 白 / `1` 橙 / `2` 蓝（`BaseLevel.difficulty_color`） |
| `accessory_reward` | 通关奖励的配饰名 |
| `special_func` | 字符串，目前**只写不用**。内置关卡里有 4 个填了它（`tutorial_1` / `tutorial_2` / `self_small` / `enemy_invis`），但唯一调用它的那行在 `BaseLevel.start()` 里是注释掉的；这些关的效果实际由 `Level/Scripts/*.gd` 的 `run()` 实现。别指望填字符串就能触发 `LevelManager` 的同名方法 |

脚本约定（`Scene/map_script.gd`）：

```gdscript
extends MapScript

func run() -> void:
    # 关卡开始时调用一次（BaseLevel.start() 里 map.map_script.run()）
    # 教程关就是这么串 await 的：await Game.await_time(1.5)、await ball.on_ball_falled …
    pass
```

三个坑：

1. **`resource_name` 决定脚本文件名**。`.tres` 的 `resource_name` 由文件名推出来
   （`_load_levels_from_dir` 里 `level.resource_name = file.get_basename()`），
   所以 `my_level.tres` 必须配 `Scripts/my_level.gd`，改名要两边一起改。
2. **JSON 关卡可以用 `"name"` 字段覆盖 `resource_name`**（`from_json()` 里
   `level.resource_name = json_data["name"]`），这时脚本名要跟 `name` 走，
   而不是跟 `.json` 文件名走。两个都写会互相打架。
3. **`BaseLevel.get_level(name)` 只查 `res://Scene/Level/Levels/`，不查 mod 目录**。
   用名字直接开局（`LevelManager.gd` 里那句 `BaseLevel.get_level("发球教程").start()`）
   对 mod 关卡无效；mod 关卡要从选关列表进（走 `get_all_levels()`），
   或者自己 `BaseLevel.get_all_levels()` 里挑出对象再 `.start()`。

---

## §3 动作脚本（ActionNode）—— Mod 开发核心

文件：`Player/Actions/<角色名>.gd`

```gdscript
extends ActionNode                                    # 走基类 AI（内置二传就是这么干的）
extends "res://Unit/Player/Actions/SubAtker.gd"       # 继承内置副攻 AI
extends "res://Unit/Player/Actions/MainAtker.gd"      # 继承内置主攻 AI
```

`extends` 后面写 `res://` 路径是合法的，这是复用内置 AI 最干净的办法。

加载链路：`instantiate()` → `apply_config()` → `load_action_script()` →
`player.get_node("ActionNode").set_script(你的脚本)`。

### 3.1 基类引用与两个生命周期陷阱

```gdscript
player      # Player，ActionNode 的父节点
ball        # Ball，= RoundManager.ball
team        # Team
team_dir    # int，己方进攻方向（1 或 -1）
```

**陷阱 A：`set_script` 后 `_ready` 不保证重触发。**
上面这几个是 `@onready`，脚本被替换后可能没初始化。稳妥写法是在 `_ready` 和
`OnStateChange` 两个入口各挂一次幂等初始化：

```gdscript
var _inited := false

func _setup() -> void:
    if _inited: return
    _inited = true
    player = $".."
    ball = RoundManager.ball
    team = player.team
    team_dir = team.team_dir

func _ready() -> void:
    _setup()
    super()

func OnStateChange(value) -> void:
    _setup()
    super(value)          # 基类按 state 开关 _process
    if NEED_PROCESS_IN_PLAYER:
        set_process(true)  # 只有确实需要在操控态跑时才开
```

**陷阱 B：`_process` 默认只在 AI 态开着。**
基类 `OnStateChange` 里是 `set_process(value == Player.State.AI)`。
玩家操控自己角色时 `state == Player`，`_process` 会被关掉。
任何需要在操控态跑的逻辑（比如画预测线），都得自己 `set_process(true)`，
放在 `super(value)` **之后**（先让基类关掉，再自己开），否则会被基类覆盖。
如果不需要操控态逻辑，就别开 —— 每帧空跑一次 `AI()` 判断是纯浪费。

### 3.2 常用 getter

```gdscript
is_on_floor() -> bool              # 在地面
is_on_wall() -> bool               # 在墙面
is_ball_in_team                    # 球在本队半场
is_ball_in_area                    # 球在自己场地侧
is_reaction_over                   # 反应计时结束
is_hit                             # 刚触球的硬直中
is_defend                          # 防守姿态（可写）
is_ball_falling                    # 球在下落
is_under_ball / is_above_ball      # 在球下方 / 上方
is_enemy_block                     # 对方在拦网
is_servicer                        # 是否当前发球者
is_in                              # 在场地内
ball_dis / ball_h_dis / ball_x_dis # 与球的直线 / 垂直 / 水平距离
can_spike                          # 能扣球
can_dash                           # 能冲刺（可写）
st_value                           # 体力 0~1（可写）
web_dis                            # 距网距离
self_ground_size                   # 半场宽度
can_skill                          # 技能就绪
```

这些全是 `player` 上的属性转发（`ActionNode` 里是 getter），改
`can_dash` / `st_value` / `is_defend` 会直接写回 `player`。

### 3.3 AI 决策入口

引擎每帧调 `AI()`（大写），它在非发球阶段调 `ai()`（小写）：

```gdscript
func AI() -> void:
    if ball.is_service:
        (ball.belonging == team) ? service() : get_service()
    elif ball.is_falled:
        move_default()
    else:
        ai()
        if player.is_hit: down_dash()
```

`ai()` 的默认实现：

```gdscript
func ai():
    if is_ball_in_team and ball.speed < 1500 or ball.belonging == team:
        self_touched()
    else:
        enemy_touched()
```

按触球次数分发的钩子：

| 钩子 | 触发时机 | 基类默认 |
|---|---|---|
| `self_blocked()` | 我方第 0 次触球 | `first_dig()` |
| `self_second()` | 我方第 1 次触球 | `ready_order_atk()` |
| `self_third()` | 我方第 2 次触球 | `is_hit` 时 `protect_akter()`，否则 `high_atk()` |
| `self_shooted()` | 我方第 3 次触球 | 反应计时结束前 `dash_target_ball()`，之后 `move_default()` |
| `enemy_blocked()` | 对方第 0 次触球 | `first_dig()` |
| `enemy_second()` | 对方第 1 次触球 | 球在己方半场 → `enemy_shooted()`，否则 `move_defend()` |
| `enemy_third()` | 对方第 2 次触球 | `dash_target_ball()` + `first_dig()` |
| `enemy_shooted()` | 对方第 3 次触球 | 鱼跃 / 弹反（`can_parry`）/ 防守姿态，最后 `first_dig()` |

分发的依据是 **`ball.hit_times`（0~3）**，不是「谁碰的球」。另外 `self_touched()`
开头还有一条：如果球属于对方（`ball.belonging != team`），走的是
「`can_block_spike` 时 `high_atk()`，否则 `can_dive` 时 `dash_target_ball()` +
`first_dig()`」，不会进上面的 match。

重写 `ai()` 却不调 `super.ai()` → 角色变成木桩，不接球也不进攻。
要么调 super，要么自己写完整决策。

### 3.4 动作与移动

```gdscript
dig(type, is_cancel = false)          # 内部走 player.dig_rpc()，会判权限 + 发包
first_dig() / second_ball()
AI_dig() / AI_atk(type = AtkType.Null) / AI_block()
high_atk(type = AtkType.Null)
ready_order_atk(buf = 0) / service() / get_service() / protect_akter(buf = 0)

move(pos)                     # 移动到 x 坐标
move_default(buf = 0)         # 回默认站位
move_defend() / move_under_ball() / move_ball()
move_ready_atk(buf = 0) / move_air_atk() / move_dash_atk_area() / move_cur()
dash(dir = Vector2(move_dir, y_dash_dir))
up_dash() / down_dash() / dash_target_ball() / dash_ball() / dash_team()
jump(force_value)             # 通常传 player.jump_force
wait(time) -> bool            # AI 反应延迟
```

`wait()` 的实现要点：同一个 `player` 上同时只允许一个等待，
第二次调用会立刻返回 `false`。别在 `_process` 里无条件 `await wait(0.5)`。

### 3.5 AI 反应时间（0.69 改动）

人机不是「每帧全知」，球每次被击打后全场人机都会重新计时：

```gdscript
const AI_REACTION_TIME := 0.6          # PlayerState 里的常量，秒
player.start_react()                   # 球被击打时触发
player.is_reaction_over                # 计时结束才为 true
player.reaction_times                  # getter，恒返回 AI_REACTION_TIME
```

0.69 之前是 `0.6 / level^0.4`（1 级 600ms、10 级 240ms），实测各级都慢半拍，
现在统一成固定 600ms。定时器按物理帧结算，实际耗时向上取整到整帧。

触发点是 **`ball.hit_times` 的 setter**：球每被击打一次（易手 / 触球都算），
`Ball.hit_times_setter()` 里 `for player in Game.players: player.start_react()`。
注意 `start_react()` 里有 `if state == State.AI` —— **玩家操控的角色不会被重置**，
所以「人机慢半拍、玩家不慢」是设计行为，不是 bug。

写 mod AI 时：`is_reaction_over` 为 false 期间**不要**去读球的实时位置做决策，
否则你的角色会比内置 AI 快半拍，难度曲线直接失效。照基类的写法等它就行。

### 3.6 技能

调用链：玩家按技能键 → `player.input()` → `action_node.skill()`。

```gdscript
func skill() -> bool:
    if not super():            # 基类转发 player.skill()，检查 can_skill 并起冷却
        return false
    # 你的技能逻辑
    return true
```

`player.skill()` 做的事：`!can_skill` 直接 false；否则 `skill_use_seq += 1`
（模仿学习靠它判断「这一帧老师放技能了没」）、置 `should_sync_skill`、
`skill_cd.start()`，返回 true。

冷却时长是 **`skill_time`，它在角色场景（`.tscn`）里，不在 `PlayerConfig` 里**：
`player.tscn` 默认 `1.0`，`Builder.tscn` 是 `8.0`，`Shooter.tscn` 是 `2.0`。
所以 mod 角色想改技能冷却，要么自带 `Player/Players/<名>.tscn` 覆盖，
要么在动作脚本里写 `player.skill_time = 3.0`。写进 `Player/Configs/*.json` 是**无效**的
（`PlayerConfig` 上没有这个字段，`apply_config()` 会静默丢掉）。

`player.input()` 里是用 `call("skill")` 调的，因为 `Shooter` / `Hunter` 的
`skill()` 含 `await` 是协程 —— 你重写时也可以写成协程，但**必须**在开头
同步调用 `super()`（否则 `can_skill` 的检查会漏掉），之后再 `await`。

### 3.7 难度开关

`on_difficult_changed(value: int)` 由基类接好，按难度打开这些开关
（数值就是 `Player.Difficult` 的序号：`Easy=0 … Apocalypse=5`）：

| 开关 | 难度 ≥ |
|---|---|
| `can_second_atk` | 1 |
| `can_block_spike` | 2 |
| `can_parry` / `can_up_dash` | 3 |
| `can_dive` | 4 |
| `can_air_dig` | 5 |

两个坑：

- **专用服务器强制满难度**：`Player.difficult` 的 setter 里有一句
  `if OS.has_feature("dedicated_server"): value = Difficult.Apocalypse`。
  也就是说服务器上跑的角色永远是 5 级，`on_difficult_changed` 收到的一定是 5，
  想让 mod 在服务器上有梯度，得自己按别的条件判断。
- 想临时抬某一项能力，直接改 `can_xxx` 会被下一次 `on_difficult_changed` 覆盖回去。
  要长期生效就在 `_ready` / `OnStateChange` 里改，或者自己存一份状态、在
  `on_difficult_changed` 里调 `super` 之后再按需打开。

### 3.8 音效（v0.67.3 新增）

```gdscript
get_audio_path(audio_name, suffix = ".wav") -> String
    # 取「脚本所在目录的上上级」+ /Audios/<name>.wav
    # 脚本在 <mod>/Player/Actions/x.gd 时 → <mod>/Player/Audios/x.wav
summon_audio(audio_name, suffix = ".wav") -> AudioStreamPlayer
play_audio(audio_name, suffix = ".wav")
```

也就是说把 wav 放到 `mods/<mod>/Player/Audios/xxx.wav`，脚本里 `play_audio("xxx")` 即可。
路径是**按脚本位置算的**，不是按 mod 根算的：脚本放在别处（比如
`<mod>/Player/Actions/sub/x.gd`）时 Audios 目录也跟着往上两级。

### 3.9 拦截点

**不要重写 `dig_rpc` / `atk_rpc`** —— 它们是 `Player` 的方法，`ActionNode` 上没有。
真正该用的是信号：

```gdscript
func _ready() -> void:
    super()
    if not player.on_player_dig.is_connected(_on_dig):
        player.on_player_dig.connect(_on_dig)
    if not RoundManager.on_round_change.is_connected(_on_round):
        RoundManager.on_round_change.connect(_on_round)

func _on_dig(type, is_cancel, angle, length) -> void:   # 注意是 4 个参数
    pass
```

### 3.10 深度学习模型会接管 AI（mod 必须知道）

`res://Unit/Player/AI/model/` 里**存在 json 权重**时，`PlayerConfig.instantiate()`
会在挂完你的动作脚本之后再挂一个 `ModelBrain` 节点，并把 `ActionNode.ai_enabled`
置 false：

```gdscript
if ModelNet.find_weight_file("res://Unit/Player/AI/model").is_empty():
    return
ai_node.ai_enabled = false          # 你的 AI() / ai() 不再被调用
player.add_child(ModelBrain)        # 决策改由模型做
```

影响：

- `ActionNode._process` 里那句 `if !ai_enabled: return` 会让 `AI()` 整段不跑，
  你在 `ai()` / `self_second()` / `enemy_third()` 里写的战术**全部失效**。
- `skill()` **仍然可用**：模型自己会在合适的时机调 `action_node.skill()`，
  职业脚本的建墙 / 拉球 / 吞噬照常生效。
- 只接管 `MODEL_TEAM_IDS` 里的队伍（当前是 `[2]`，即右队）。
- 专用服务器（`dedicated_server`）默认不挂模型，除非环境变量 `CV_DL_ROOM=1`
  （深度学习房间）。

所以做 mod AI 时，想验证自己的战术逻辑，先把 `model/` 里的权重挪走（留空目录
即回落到老 AI）。想和模型共存，就把逻辑放进 `skill()` 或信号回调，别放 `ai()`。

当前模型规格（写兼容代码时对一下）：观测 `AIUnit.OBS_DIM = 37`、
观测版本 `OBS_VERSION = 8`、动作头 `(5, 2, 6, 3, 2)` = move / jump / touch / dash / skill、
决策频率 20Hz（每 3 个物理帧）、感知延迟 `REACTION_FRAMES = 12`（200ms）。
权重的 `meta` 里 `obs_dim` / `obs_version` / `reaction_frames` 任一不匹配都会被拒载。

> `Unit/Player/AI/model/README.md` 里写的「33 维」是旧稿，代码里是
> `AIUnit.OBS_DIM = 37`、`OBS_VERSION = 8`。以代码为准。

---

## §4 Player（`Unit/Player/player.gd`）

Player 继承 `Unity`（CharacterBody2D）。

### 4.1 枚举

```gdscript
enum State { AI, Player, Empty }
enum AtkType { Null, Normal, Kill, HighPass, HighUnPass }
enum DigType { Defend, Atk, PassBall, DropBall }
enum Difficult { Easy, Normal, Hard, Nightmare, Hell, Apocalypse }
```

`DigType` 的数值就是 `FreeDig` 传进来的 `0`（= `Defend`），所以鼠标传球走的是
`dig()` 里 `if angle:` 那个分支，而不是 `Defend` 的固定方向分支。

### 4.2 核心方法

```gdscript
skill() -> bool
    # 技能入口；检查 can_skill 并启动 skill_cd

dig(type, is_cancel = false, angle = Vector2.ZERO, length = 0)
    # 核心传球。angle 非零时按自定义角度加力，否则按 type 走固定方向
    # 前置条件：Game.is_host_handler、is_in_atk_area、!is_hit、is_ball_in_area
    # 前置处理：ball_dig_rpc()（velocity *= -1 再 /= 20）
    #   Defend   -> ball.pass_ball(近网目标, final_set_force, 1.8)
    #   Atk      -> 竖直上顶（辅助进攻）
    #   PassBall -> 短传
    #   DropBall -> 吊球
    #   angle    -> ball.add_force(angle, clamp(length,0,1) * final_set_force, 0.2)

dig_rpc(type, is_cancel = false, angle = Vector2.ZERO, length = 0)
    # 玩家输入入口，!is_local 直接 return；length 先 snapped(length, 0.01) 再转发 dig()

atk(type = AtkType.Null) -> bool          # 注意：没有 angle 参数，角度走 atk_rpc(type, angle)
    # 它是协程：内部 `await on_atk_over`，返回值是「扣球是否落地生效」。
    # 直接 `player.atk()` 会报 "Trying to call an async function without await"，
    # 要么 `await player.atk(...)`，要么像基类那样走 `atk_rpc()`。
atk_rpc(type = AtkType.Null, angle = Vector2.ZERO)
    # angle 非零 -> atk_angle(angle)：atk_dir = angle，is_custom_atk_dir = true
    # 命中时 atk_add_force()：
    #   velocity *= 0.5；反向横速 /10；纵速 /10
    #   ball.add_force(atk_dir, cur_atk_value, 0.1)
    #   cur_atk_value = final_spike_force * atk_strength（atk_strength 为 0 时取原值）
    #   敌方重扣被拦截的特例：velocity = 0，cur_atk_value = 5000000，方向 (team_dir, -2)
    # 注意：atk_rpc() 自己不是协程，它只是把 atk() 的协程起在权威端，不 await。

atk_angle(angle) / atk_add_force(type) / caculate_shooot_dir(type, force)
async_atk(type = AtkType.Null, angle = Vector2.ZERO)
    # 不走 is_host_handler 判定，直接本地出球。给回放 / 客机重放用
async_dig(type, is_cancel = false, angle = Vector2.ZERO, length = 0)
    # 同上，直接 dig() + 扣 atk_area.range

jump(value) -> bool
dash(dir = Vector2(move_dir, y_dash_dir))
move(pos) / move_default() / move_ball()
input(event)                       # 按键处理
start_react() / stop_react()       # AI 反应计时
ball_dig_rpc()                     # 触球减速：velocity *= -1 再 /= 20
on_atk_enter(ball)                 # 球进入攻击区域的回调
apply_knockback(incoming_velocity, ball_belonging)   # 空中被球击中：算击退并落地
apply_knockback_remote(push)       # 客机收到权威端的击退结果，本地落地
get_vector_before(sec) / show_atk_dir(dir)
change_index(value)
get_ray_to_ground(origin, target) -> Vector2   # 从 origin 朝 target 射线打到地面的交点
```

**同步入口 vs 本地入口**：`*_rpc()` 会判 `is_local` / `is_host_handler` 并走
`ServerProcessor.sync_now()` 打包；`async_*()` 只做本地动作，不判权限、不发包。
回放 / 客机重演用后者，写 mod 的正常出球用前者。

**接扣球时缓**：`dig()` 在 `ball_dig_rpc()` **之前**记下 `ball.shooter` 和
`ball.speed`，如果来球是对面的、且 `speed >= DIG_SLOWMO_MIN_SPEED`（2000），
就调 `Game.slowmo(0.3)`。扣球侧是 `atk_add_force()` 里的「完美接球」分支
（`ball.shooter` 是对方且 `speed > 2000`），两边共用同一份 `slowmo`。
所以 mod 想在接球时加表现，接 `on_player_dig` 时**读不到**这两个值 ——
`ball_dig_rpc()` 已经把 `shooter` 清掉、速度也反弹过了（代码里专门留了注释）。

**击退**：球在空中打到人时，`Player` 进入击退态并锁住移动 / 冲刺，
**落地才恢复控制**。实现上 `input()` 并没有被拦，而是：
`_physics_process` 里把 `move_force._force` 归零（走路驱动力为 0），
`dash()` 开头 `if is_knocked_back: return`（不扣冷却）。
所以 mod 里自己改 `velocity` 或绕过 `move_force` 是能「挣脱」击退的，别这么干。
权威端算完把 `push` 放进 `ServerProcessor._pending_knockbacks` 随可靠包下发，
客机走 `apply_knockback_remote()` 落地同一份结果。
mod 只该监听 `player.on_knockback(push)` 做表现（震屏 / 特效），不要自己改速度：
两端的 `push` 必须是同一份，否则会不同步。

### 4.3 属性（选列）

```gdscript
state: State                      # 设为 Player 后由玩家接管
name_text: String                 # 头顶名字
disabled: bool                    # 禁用（冰冻 / 时停常用）
difficult: Player.Difficult       # v0.67.3 新增
color / outline_color / outline_size
st_value: float                   # 体力 0~1
st_recover_speed / st_consume_speed
set_ball_order / spike_order / first_dig_order
move_speed / jump_speed / spike_force / set_force
base_defend_size / base_atk_range / spike_size
base_dash_cd / base_dig_level / dash_level / jump_speed_factor
atk_range_consume: Dictionary[String, float]   # Set=3, Atk=4, Defend=2, PassBall=3, DropBall=3
team: Team / team_dir: int / index: int
action_node: ActionNode
atk_area: RangeArea               # area_range / max_range / percent
defend: Defend                    # value / max_value / percent / on
is_local: bool                    # 联机中非本地不跑物理
is_knocked_back: bool             # 击退中（空中被球打中）；落地自动清
can_skill: bool
final_set_force: float            # = set_force * 100000
final_spike_force: float          # 随球距、横速、高度实时变化
jump_force / driving_force
is_hit / is_defend / is_block
can_spike / can_atk / can_dash / is_dig_cd / is_atk_cd
atk_dir / atk_strength / cur_atk_type
reaction_times / is_reaction_over
score / con_score / shoot_score / block_score / ace_score
```

### 4.4 信号

```gdscript
on_state_change(value: State)
on_player_dig(type, is_cancel, angle, length)     # 4 参数
on_player_atk(type, is_custom, angle, strength)   # 4 参数；第二参是「是否自定义方向」
on_player_move() / on_player_jump(value) / on_player_dash()
on_player_defend(value: bool)
on_defend() / on_dig_defend() / on_second_ball()
on_atk_heavy() / on_atk_soft() / on_defended()
on_atk_over(on: bool)
on_atk_add_force(type: AtkType, value: BaseForce) # 扣球加力，可以改力
difficult_changed(value)                          # 难度变化（Player 自己发）
on_knockback(push: Vector2)                       # 被击退，push 是最终冲量
on_level_change(name, value) / on_index_change(value)
on_exit()
```

难度链路：`PlayerManager.difficult_changed(team_id, value)` → `Team.difficult_changed`
→ `Player.on_team_difficult_changed()` → `Player.difficult_changed` → `ActionNode.on_difficult_changed()`。
`on_difficult_changed()` 只按难度打开开关（§3.7），不会主动改变 AI 行为。

### 4.5 按键

动作名后缀 `1` / `-1` 区分两队，全局动作没有后缀。
玩家可在设置里改键，改完存在 `config.ini`，所以别在 mod 里假设固定键位。

| 动作 | 含义 |
|---|---|
| `Left1` / `Right1` / `Up1` / `Down1` | 移动 |
| `Jump1` / `Dash1` / `Defend1` / `Skill1` | 跳 / 冲刺 / 防守 / 技能 |
| `ChangePlayer1` | 切换控制角色 |
| `SoftAtk1` / `HeavyAtk1` | 轻扣 / 重扣 |
| `AtkDig1` / `DefendDig1` / `PassBall1` / `DropBall1` | 辅助进攻 / 防守传 / 短传 / 吊球 |
| `Cancel1` / `CancelDefendDig1` / `CancelAtkDig1` / `CancelPassBall1` / `CancelDropBall1` | 取消（反向） |
| `AtkLeft1` / `AtkRight1` / `AtkUp1` / `AtkDown1` | 扣球方向（摇杆 / 方向键映射，`player.input()` 里读） |
| `Serve1` | 发球 |
| `FreeAtk` / `FreeDig` | 自由出球：鼠标左键扣球 / 鼠标右键传球（§8） |
| `Stop` / `FirstPerson` / `Message` / `ChangeCameraMod` | 暂停 / 第一人称 / 消息 / 镜头模式 |

**两队动作都有独立条目**：右队（`team_dir == -1`）用的是 `xxx-1`，
所以写 mod 时别硬编码 `"Jump1"`，用 `"Jump" + team` 拼（`player.input()` 就是这么干的）。
注意这个后缀切换只在**同屏双人**（`map.is_same_screen_fight`）时发生，
联机 / 单机单人时右队角色仍然读 `xxx1`。

`project.godot` 里还有 `VUp` / `VLeft` / `VDown` / `VRight` / `test` / `ui_accept`，
这些**代码里没有任何引用**（`VirtualHand` 走的是鼠标拖拽 + `FreeAtk`），
是历史残留，别拿它们做 mod 输入。

---

## §5 球与物理

Ball 继承 `Unity`（CharacterBody2D）。**场上球的质量是 1000，不是 200，也不是
`ball.tscn` 里写的 2000**（`base_map.tscn` 覆盖了它），这条最容易算错。

### 5.1 逐帧模型

`Unity._physics_process` 每帧：

```
重力     gravity = (0, 1) * weight * G        （不在地面时；G = Game.gravity = 1000）
阻力     Resistance = -(速度方向) ⊙ (vx², vy²) * resistance     ← 分量各自相乘
摩擦     friction = 仅 Player 有：恒为 (-sign(vx), 0) * 200000；球为 (0, 0)
合力     all_force = gravity + Resistance + friction + Σ force_arr
加速度   accelration = all_force / weight
速度     velocity += accelration * delta      （横速反向时会归零）
位移     move_and_collide(velocity * delta)
```

| 属性 | 值 / 说明 |
|---|---|
| `velocity` | Vector2，直接改它最直观 |
| `weight` | 场上恒为 **1000**。三层覆盖：`Unity` 默认 200 → `ball.tscn` 2000 → `base_map.tscn` 的 Ball 节点 1000。**别写死 200 或 2000**，读 `ball.weight`；`orin_weight` 存初值 |
| `G` | = `Game.gravity` = 1000；置 0 可让球无视重力 |
| `resistance` | 1 |
| `bound` | 碰撞反弹系数 |
| `force_arr` | `Array[BaseForce]`，传球 / 扣球产生的力 |
| `stop` | true 时 `all_force` 归零（速度不变，位置还会按当前速度走） |
| `is_local` | 联机时只控制本地球。**客机不跑 `coll()`**（见 §5.4） |
| `async_position` | 客机收到的权威坐标，逐帧插值靠近；距离 > 600px 直接吸附 |
| `is_knocked_back` | 被击退中。落地（`is_on_floor()`）自动清掉 |

**力（BaseForce）**：`force = value * dir`（`dir` 在 `add()` 里被归一化）。
`time` 是作用时长，`-1` 表示常驻，`> 0` 到时自动 `kill()`。
计时**按物理帧累计**（`Unit._physics_process` → `_tick_force_timers` → `force.tick(delta)`），
不是 `SceneTreeTimer`。所以暂停 / 时缓期间力不会提前过期，但也不受
`Game.time_scale` 缩放之外的额外影响 —— 它跟着物理帧走。
`time_left` / `time_percent` 都是按这份累计值算的，写预测时要和它对齐。

对象池：`BaseForce.pool` 按 `pool_name` 分类，每个池上限 `POOL_LIMIT = 256`，
`kill()` 时回收。`clear_force()` 走的是逐条 `kill()`，别手动 `pool.append`。

`force_arr` 里可能有 `PerpendicularForce`（主攻旋球用），它的方向依赖实时速度，
`force` getter 每次算：`get_normal_toward_origin(位置, 速度) * value * (1 - time_percent)`。
注意 `get_normal_toward_origin()` 返回的是 `Vector2(-vy, vx)`，**没有归一化**，
长度等于当前速度；而且球几乎竖直下落（与 `(0,1)` 夹角 < 30°）时直接返回 `ZERO`。
所以同样的 `value`，球越快侧向力越大。

### 5.2 控制球

```gdscript
ball.add_force(dir, value, time, type = "BaseForce") -> BaseForce
ball.clear_force()                       # 遍历 duplicate() 逐条 kill()，安全
ball.velocity = ...
ball.G = 0.0                             # 悬停
ball.pass_ball(x, y, ft, f, is_cancel = false)
ball.caculate_x() -> float               # 引擎自带的落点 x 预测（步长 0.016）
ball.update_target_pos()
Game.slowmo(time = 0.3)                  # 时缓 0.4 倍速，按真实时间结束；接扣球 / 完美接球共用
```

`caculate_x()` 的内部步长是 **0.016**，而真实物理步长是 1/60 ≈ 0.0167。
自己写预测时按 1/60 积分才能和真实轨迹对齐。

### 5.3 球的常用状态

```gdscript
disable: bool          # true = 发球预备（球贴发球者，不参与物理）
is_service: bool       # 发球阶段
hit_times: int         # 本回合触球次数 0~3
belonging: Team        # 当前控球队（每次易手 hit_times 先归零再 +1）
is_falled: bool
atker / shooter / last_shooter / last_blocker: Player
servicer: Player
state: Ball.State      # Server / Block / Touched / Shoot / Dig
randf: float           # 碰撞时刷新的随机因子
speed                  # |velocity|
web_dis / ground_dis
is_in / is_out / is_above_web / is_under_web
target_position: Sprite2D  # 落点指示器（不是落点本身，读它的 global_position.x）
is_target_in / target_team
can_ace / is_in_async / pending_force
```

### 5.4 触球与碰撞

球员触球 → `coll()` → `atker = player` → `belonging` 变化 → `hit_times += 1`。
所以**检测 `hit_times` 变化 = 有人触球**（队友击球、对手救球、拦网都算）。
落地 → `ball_falled(team)` → 计分 → `RoundManager.next_round(team)`。

信号：`on_shoot`、`on_ball_falled(team)`、`on_collide(player)`、`on_hit_times_change(v)`、
`on_atker_change(p)`、`on_disable_changed`、`colled`、`on_defend_service`。

### 5.5 联机分工（0.69 起）

球的物理和碰撞**只在权威端跑**：

| 端 | 跑不跑 `_physics_process` 的位移 | 跑不跑 `coll()` |
|---|---|---|
| 单机 / 主机 / 专用服务器 | 跑 | 跑 |
| 客机 | 只做 `async_position` 插值 | **不跑** |

所以 mod 里任何「球撞到东西」的副作用（音效、震屏、清 buff、击退、地面闪光、
扣球时缓）都不能只写在 `coll()` 里 —— 客机根本不会执行到。正确做法：

```gdscript
if Game.is_host_handler:
    ServerProcessor._pending_xxx = 值      # 权威端入队
# 客机在 ServerProcessor 里读这个字段自己播
```

现成的例子（名字都是 `ServerProcessor` 的字段，打包时读一次就清空）：

| 字段 | 对应包键 | 用途 |
|---|---|---|
| `_pending_ball_coll` | `ballColl` | 球高速撞墙的震屏 |
| `_pending_ball_show_speed` | `showSpeed` | 球速数字 |
| `_pending_knockbacks` | `knockbacks` | 击退冲量（数组，一包可带多个） |
| `_pending_hit_effect` | `hitEffect` | 击球特效（`value` / `color` / `pos`） |
| `_pending_atk_effect` | `atkEffect` | 扣球特效（`pos` / `color`） |
| `_pending_shake_camera` | `shakeCamera` | 震屏强度 |
| `_pending_buff_effects` | `buffEffects` | buff 触发表现（数组，逐条 `get_replay()`） |
| `ball.pending_clear_force` | `clearForce` | 碰撞后清力 |
| `ball.pending_clear_buffs` | `clearBuffs` | 碰撞后清 buff |
| `ball.pending_ground_flash` | `groundFlash` | 落地时地面 / 出界线闪光（`1` 界内 / `-1` 出界） |
| `Game.time_scale` | `timeScale` | 时缓 |

这些字段都是「打包时读一次就清空」，所以**同一帧只能塞一次**：
一帧里连发两次 `show_hit_effect()`，客机只会看到最后一次。
要发多条就用数组型字段（`_pending_knockbacks` / `_pending_buff_effects`）。

`ServerProcessor._pending_message` 目前是**死字段**（只声明、没人写、也不进包），
别拿它做广播。要发提示就用 `GameCanvs.player_message.send_message()`（只在本机显示），
或自己按上面的模式加一个 pending 字段 + 打包 + 解包三段。

客机位置同步走 `async_position`：30Hz 的包逐帧 `lerp` 靠近，
距离超过 600px 直接吸附，避免卡顿和「瞬移」。

---

## §6 全局单例（autoload）

### 6.1 Game（`Game/Game.gd`）

```gdscript
Game.map: BaseMap                 # 当前地图
Game.camera: Camera
Game.teams: Dictionary[int, Team] # 1 / 2
Game.players: Array[Player]
Game.cur_player / cur_player_2p   # 当前操控角色（赋值即切换控制）
Game.gravity: float               # 1000
Game.web_height: float            # = map.web_height
Game.time_scale: float            # 写入会同步到 Engine.time_scale
Game.is_stop: bool
Game.is_host_handler              # 联机时是否本机权威
Game.is_online / is_room_host / is_in_room
Game.game_mod: GameMod            # VAR / STATIC / CHANGE / SUPERCHANGE
Game.is_game_started / is_in_title
Game.version: String              # 当前版本，0.69.4。联机握手 / 回放头 / 房间标签都用它
```

方法：`start_game(level_state = "Stage", mode = GameMod.VAR)`、
`start_default_game(level_state = "Stage") -> BaseMap`、`start_one_half_game()`、
`send_message(text)`、`show_hit_effect(value, color)`、`show_atk_effect(pos, color)`、
`await_time(time)`、`wait_game(time)`、`loading(time)`、`shake_camera(value)`、
`slowmo(time = 0.3)`（0.4 倍速，按真实时间结束，可重入）、
`back_title()`、`game_over()`、`get_player(team_id, player_id)`、`reload_node(node)`。

信号：`on_start_game`、`on_cur_player_change(player)`、`game_started`、`game_ended`、
`is_game_started_changed`、`map_changed`、`delay_changed`。

> `Game` 继承自 `GameFlow`（`Game/GameFlow.gd`，`class_name GameFlow`），所以
> `map` / `camera` / `players` / `cur_player` / `time_scale` / `is_host_handler` /
> `on_start_game` / `on_cur_player_change` / `map_changed` 这些其实定义在
> `GameFlow` 上，通过 `Game.xxx` 一样访问，**不要**再去找一个叫 `GameFlow` 的单例
> （autoload 里没有它）。`in_replay_session` / `replay_session_changed` 也在
> `GameFlow` 上，回放相关的 mod 会用到。

### 6.2 RoundManager

```gdscript
RoundManager.ball
RoundManager.team1 / team2
RoundManager.servicer                 # 赋值会触发 reset_ball()
RoundManager.is_serving
RoundManager.can_score_change
RoundManager.reset_ball()
RoundManager.next_round(win_team)
```

信号：`on_round_change()`、`ball_changed(ball)`、`on_ball_coll()`、`servicer_changed(p)`。

### 6.3 GameCanvs

```gdscript
GameCanvs.state                       # HOME / FIGHT / MENU / GAMESTART / GAMEOVER /
                                      # ROOMHALL / TEAMSET / ACCESSORY
GameCanvs.is_mirror                   # 自己在右半场
GameCanvs.FirstPerson
GameCanvs.ShowBallHitEffect
GameCanvs.player_message              # PlayerMessageLabel
GameCanvs.fight_control / setting / menu / card_control
```

**弹提示消息**（v0.67.3 的两种写法都可用）：

```gdscript
GameCanvs.player_message.send_message("文字", Color.YELLOW)          # 简单
GameCanvs.player_message.send_message_async("文字", "名字", Color.YELLOW)
GameCanvs.player_message.player_message_box.add_child(label)          # 要自定义样式时
```

### 6.4 SoundManager

```gdscript
SoundManager.error / normal / message / de_normal / hover / press
SoundManager.change_1 / change_2 / dash / shockwave / claw / violence
SoundManager.ice / hunter / builder / shooter / shootered / eater      # 都是 AudioStreamPlayer
SoundManager.play_audio(audio_name)
SoundManager.get_volume(bus_name) / set_volume(bus_name, value)
SoundManager.play_bgm() / pre_bgm()
```

用法：`SoundManager.ice.play()`。

`play_audio(audio_name)` 走 `get_node("%" + audio_name)`，也就是**节点唯一名**，
所以只认上面列出来的那些（`"ice"` / `"press"` / `"error"` …），传别的名字会直接报错。
想放自己的音效请用 `ActionNode.play_audio()`（§3.8），不要往 `SoundManager` 里塞。

### 6.5 LevelManager

```gdscript
LevelManager.state: String            # Stage / Train / Online ...
LevelManager.load_new_player(team_index, player_name, player_data = null, is_saving = false) -> Player
LevelManager.load_new_players(team_index, names)
LevelManager.load_default_team(team_index)      # 默认塞 SecondAtker / SubAtker / MainAtker
LevelManager.clear_player()
LevelManager.load_defalut_level() / load_saving_level() / load_self_default_level()
LevelManager.cur_level / all_star / used_star / remaining_star
```

`LevelManager.TeamIndex { Null, Self, Enemy }`，所以自己方传 `1`，敌方传 `2`。

### 6.6 其他

| 单例 | 用途 |
|---|---|
| `PlayerManager` | 键位 / 难度（`SelfDifficulty`、`EnemyDifficulty`、`AutoDefend`、`save_all` / `load_all`） |
| `ConfigManager` | 配置读写，信号 `on_config_loaded` |
| `Command` / `ServerProcessor` / `Client` / `Local` / `SteamClient` | 联机与命令系统，mod 一般不用 |

### 6.7 MouseNode（`Scene/mouse_node.gd`）

类 **`MouseNode`**，挂在 `Game.map/MouseNode`，直接通过 `Game.map.mouse_node` 拿。

```gdscript
Game.map.mouse_node.is_active_mode: bool    # F2 是否已开启
Game.map.mouse_node.mouse_sprite: Sprite2D  # 鼠标指示器（世界坐标）
Game.map.mouse_node.line_2d: Line2D         # 角色到指示器的连线
enter_mode() / exit_mode() / toggle_mode()
```

### 6.8 ModLoader（`Game/ModLoader.gd`）

`class_name ModLoader`，`extends RefCounted`，**全静态**，不需要实例化。
0.69 起所有 mod 目录解析都走它，别再自己拼 `user://mods/<名>/`。

```gdscript
ModLoader.MODS_ROOT = "user://mods/"
ModLoader.MAX_SEARCH_DEPTH = 4
ModLoader.DESCRIPTION_KEYS = ["description", "descript", "desc"]
ModLoader.README_NAMES = ["README.md", "readme.md", "Readme.md", "README.MD", "readme.MD"]

ModLoader.find_config_root(dir_path) -> String      # BFS 找最近的 config.json，找不到返回 ""
ModLoader.read_config(root) -> Dictionary           # 坏 JSON / 不存在 → {}
ModLoader.display_name(root, config = {}) -> String # mod_name 优先，否则目录名 lstrip("_")
ModLoader.description(config) -> String
ModLoader.read_readme(root) -> String
ModLoader.feature_summary(config) -> String         # "辅助功能：…"，纯资源 Mod 返回 ""
ModLoader.is_enabled(folder_name) -> bool           # 不以 "_" 开头
ModLoader.flatten(folder_path) -> String            # 提平嵌套目录（落盘，不是虚拟化）
ModLoader.list_enabled_roots() -> Array[String]
ModLoader.apply_aux_features()                      # 幂等：先 reset 再按目录顺序 apply
ModLoader.reset_aux_features()
ModLoader.uninstall(root) -> bool                   # 删除前钩子：reset → uninstall() → 释放
```

用在自己扫描目录的代码里：

```gdscript
for mod_root in ModLoader.list_enabled_roots():
    var path := mod_root.path_join("Player/Configs/MyHero.tres")
    if ResourceLoader.exists(path):
        ...
```

已接入 `ModLoader` 的地方：`PlayerConfig`（角色配置 / 动作脚本 / 角色场景）、
`AccessoryConfig`（配饰）、`BaseLevel`（关卡资源 / 关卡脚本）、`ModBox` / `ModPanel`
（列表、开关、删除）。

`flatten()` 是**真改磁盘**：把嵌套根的内容上移一层再删空壳。之所以不做成
「扫描时虚拟化」，是因为停用只改最外层目录名，嵌套会让停用失效（§1.4）。
同名冲突时它返回原嵌套路径且不做任何移动，不会把 Mod 移坏。

---

## §7 Tool（`Tool/Tool.gd`，静态类）

```gdscript
Tool.m = 1000.0          # 质量（静态变量，全局共享，改之前想清楚）
Tool.g = 1000.0          # 重力
Tool.dt = 0.1            # 积分步长 —— 注意：是 0.1，不是 1/60

Tool.calculate_pass_ball(cur_x, cur_y, target_x, target_y, v, G) -> Vector2
    # 解抛物线方程，返回从 (cur) 打到 (target) 所需的**单位方向向量**；
    # 无解 / 目标就在原点附近时返回 ZERO。这是唯一和游戏物理对得上的函数。

Tool.boost_phase(pos, vel, angle, F, t_boost) -> Array   # [末端位置, 末端速度]
Tool.coast_phase(pos, vel, target_y) -> Vector2          # 滑行到 target_y 的落点
Tool.simulate(angle, x0, y0, xt, yt, F, t_boost) -> Vector2   # 上面两段拼起来
Tool.calculate_error(final_pos, xt, yt) -> float
Tool.calculate_thrust_direction(x0, y0, xt, yt, F, t_boost = 0.2,
        search_precision = 0.1, max_iterations = 50) -> Vector2
    # 200 步粗搜 + 黄金分割细搜，返回**单位方向向量**（不是角度）。
    # 每次调用要跑 200+ 次 simulate，别放进每帧循环里。
```

三点要注意：

1. 这一整套 `boost_phase` / `coast_phase` / `simulate` 用的是**自己写的**阻力模型
   （`-v * |v| / m`）和 `dt = 0.1` 的粗步长，和 `Ball` 的实际积分（1/60、
   系数是 `resistance`）不是同一套。拿来给 AI 估算方向够用，**不要**拿它的
   落点去对齐 `ball.caculate_x()`。
2. 真正和游戏一致的落点预测是 `ball.caculate_x()`：1000 步、`TIME_STEP = 0.016`、
   带重力 + 阻力 + 持续力（用 `time_left`，不是 `time`）。
3. `Tool.m` / `Tool.g` / `Tool.dt` 是 **static var**，任何 mod 改了都会影响
   之后所有调用方（包括内置 AI）。要用别的参数就自己算，别改这三个。

---

## §8 自由出球（F2 鼠标模式）

这套接口从 v0.67.3 起定型，旧文档的 `MouseController` / `Click` / `Select` 全部作废。

### 8.1 操作

| 操作 | 效果 |
|---|---|
| **F2** | 开关鼠标模式（`is_active_mode`）。开启后鼠标被捕获，用指示器代替光标 |
| **ESC** | 退出鼠标模式 |
| 移动鼠标 | 移动 `mouse_sprite.global_position` |
| **鼠标左键** | 自由扣球：动作 `FreeAtk` → `player.atk_rpc(AtkType.Null, vec)` |
| **鼠标右键** | 自由传球：动作 `FreeDig` → `player.dig_rpc(0, 0, vec, vec.length() * 0.0008)` |

其中 `vec = mouse_sprite.global_position - (player.global_position as Vector2i)`。

判断「这次是不是鼠标传球」：

```gdscript
Input.is_action_just_pressed("FreeDig")
```

**必须在事件同一帧内判断，`await` 之后就失效了。**

### 8.2 两条出球路径的实际参数

**右键传球**（`dig` 的 angle 分支）：

```gdscript
length = snapped(vec.length() * 0.0008, 0.01)      # 在 dig_rpc 里做
ball_dig_rpc()                                     # velocity *= -1 再 /= 20
ball.add_force(vec, clamp(length, 0, 1) * final_set_force, 0.2)   # 归一化在 add_force 里
```

`length` 是**鼠标离角色的距离**（像素 × 0.0008），所以拉得越远传得越用力；
`clamp` 到 1 之后就不再变强（约 1250px 封顶）。

**左键扣球**（`atk_add_force`）：

```gdscript
if 完美接球（ball.shooter 是对面的人 and ball.speed > 2000）:
    ball.velocity = 0；ball.clear_force()
    cur_atk_value = 5000000；atk_dir = Vector2(team_dir, -2)；Game.slowmo(0.3)
else:
    ball.velocity *= 0.5
    if ball.velocity.x * team_dir < 0: ball.velocity.x /= 10
    ball.velocity.y /= 10
    cur_atk_value = final_spike_force * atk_strength   # atk_strength 为 0 时取 final_spike_force
    if !is_custom_atk_dir: atk_dir = caculate_shooot_dir(type, cur_atk_value)
ball.add_force(atk_dir, cur_atk_value, 0.1)
```

`atk_strength` 不是外部传的，而是 **getter**：
`pow(clamp(atk_dir.length(), 0, 1), 2)`。所以自定义方向时它就是
`pow(clamp(vec.length(), 0, 1), 2)` —— 鼠标拉得越远扣得越重（上限 1）。
`add_force()` 里会把方向归一化，长度只体现在这个力度系数上。
`atk_angle()` 在 `await atk()` 返回后会把 `atk_dir` 清回 `Vector2.ZERO`，
所以 `on_player_atk` 的第四个参数要在回调里立刻取，不能存起来晚点读。

主攻系还会在命中后追加一个侧向力（`MainAtker.wrap_force`），
用 `PerpendicularForce` 让球拐弯；做预测时得把它一起算进去。

### 8.3 取鼠标位置

F2 模式下 `get_global_mouse_position()` 不可靠（鼠标被捕获），一律用：

```gdscript
var mn = Game.map.mouse_node
if mn and mn.is_active_mode:
    var target: Vector2 = mn.mouse_sprite.global_position
```

### 8.4 自己画预测线要注意的

- 预测只在**当前操控角色**上才有意义：`Game.cur_player == player`
- `_process` 需要自己打开（§3.1 陷阱 B）
- 积分步长用 **1/60**，和真实物理一致；引擎自带的 `caculate_x()` 用 0.016，会系统性偏一点
- 冲量持续帧数用**整数**算（`roundi(force_time / STEP)`）。
  浮点累加 `t += 1/60` 六次得到 `0.0999999... < 0.1`，会多施加一帧冲量，
  长距离飞行时落点能偏出上百像素
- 力的时长按 `BaseForce.tick(delta)` 累计，`time_percent = _elapsed / _timer_duration`，
  自己复刻时用同一个式子，不要用 `Time.get_ticks_msec()`

---

## §9 实例：Tactics（三个角色 + 双色球路预览）

这一节讲「角色 mod」的完整分层写法，源码就是 Tactics 的结构
（三个角色壳 + 一个生命周期适配器 + 一个纯逻辑预测模块）。

> 仓库里**可以直接安装**的示例是 `docs/mod-example/`（辅助功能 mod，见 §9.5）。
> `Tactics/` 本身没有随仓库提交，想复现就按下面的目录自己建。

### 9.1 目录与模块职责

```
Tactics/
├── config.json                  # mod_name = "Tactics"
└── Player/
    ├── Configs/T_S.json         # 属性对齐内置二传
    │         T_MB.json          # 属性对齐内置副攻
    │         T_OH.json          # 属性对齐内置主攻
    └── Actions/
        ├── T_S.gd               # 角色壳：extends 基类 action_node
        ├── T_MB.gd              # 角色壳：extends 内置 SubAtker
        ├── T_OH.gd              # 角色壳：extends 内置 MainAtker
        ├── t_hook.gd            # 生命周期适配器：幂等初始化 + 强制 _process 常驻
        └── t_preview.gd         # 球路预测与绘制（纯逻辑，不关心是谁）
```

分三层是为了让「角色差异」和「球路逻辑」互不干扰：

| 模块 | 干什么 | 不干什么 |
|---|---|---|
| `T_*.gd` | 指定继承哪个内置 AI、显示名、有没有旋球 | 不含任何物理计算 |
| `t_hook.gd` | 修正 `set_script` 后的引用、`set_process(true)`、每帧驱动 | 不含轨迹逻辑 |
| `t_preview.gd` | 判定模式、复刻出球参数、积分出两条线 | 不关心角色是谁 |

三个角色壳各 40 行左右，共享模块用路径加载（`load(base_dir + "/t_preview.gd")`），
这样新增第四个角色只要再复制一个壳。

### 9.2 继承内置 AI 的写法

```gdscript
# T_MB.gd —— 继承内置副攻
extends "res://Unit/Player/Actions/SubAtker.gd"

const DISPLAY_NAME := "T·MB"
const HAS_MAGNUS := false

var _hook = null

func _setup() -> void:
    var base_dir: String = get_script().resource_path.get_base_dir()
    var hook_script = load(base_dir + "/t_hook.gd")
    if hook_script == null:
        return
    _hook = hook_script.new()
    _hook.setup(self, DISPLAY_NAME, HAS_MAGNUS)

func _ready() -> void:
    if _hook == null:
        _setup()
    super()
    set_process(true)          # super 里关掉了，这里再开

func OnStateChange(value) -> void:
    if _hook == null:
        _setup()
    set_process(true)          # 不转 super，否则操控态会被关掉

func _process(delta: float) -> void:
    if _hook != null:
        _hook.tick()
    super(delta)

func _exit_tree() -> void:
    if _hook != null:
        _hook.dispose()
        _hook = null
```

内置主攻 / 副攻的 AI 差别可以直接继承过来：

| 角色 | extends | 继承到的行为 |
|---|---|---|
| T·S | 基类 `action_node.gd` | 内置二传没有专属脚本，走基类状态机 |
| T·MB | `Actions/SubAtker.gd` | `self_second()` 快攻跑位、`enemy_touched()` 预判拦网 |
| T·OH | `Actions/MainAtker.gd` | `player_atk_add_force()` 扣球偏转 + 侧向旋球 |

### 9.3 画两条线

`Line2D` 挂在角色节点下，`top_level = true` 让 `points` 直接当世界坐标用，
配合 `z_index` 抬高到最上层：

```gdscript
var line := Line2D.new()
line.top_level = true
line.z_index = 120
line.z_as_relative = false
line.width = 6.0
line.default_color = Color(1.0, 0.42, 0.10)     # 左键扣球：橙
player.add_child(line)
```

两条线分别是橙色（宽，扣球）和青色（窄，传球），
起点取 `player.global_position`，积分到落地（局部 `y >= 0`）为止。

### 9.4 实测数据

在真实游戏环境里跑自动化验收，92 项全过。
预测轨迹与引擎实际物理逐帧比对，30 帧（0.5 秒）内的最大偏差：

| 角色 | 传球 | 扣球 |
|---|---|---|
| T·S | 0.00003 px | 0.00002 px |
| T·MB | 0.00003 px | 0.00012 px |
| T·OH | 0.00003 px | 0.96 px |

T·OH 扣球那 0.96 px 来自侧向力：`PerpendicularForce` 的衰减按物理帧累计
（`time_percent`），预览是按固定帧数近似，在约 1000 px 的飞行距离上差不到 1 px。

### 9.5 实例二：辅助功能 Mod（`docs/mod-example/`）

这个例子**不含任何角色资源**，只演示 0.69 新增的三块能力，装完立刻能看到效果：

```
docs/mod-example/
├── config.json          # 元数据 + keybinds + chat + aux_script
├── README.md            # 描述面板正文（Markdown）
└── example_helper.gd    # aux_script 指向的脚本
```

`config.json`：

```json
{
  "mod_name": "辅助功能示例",
  "description": "自定义按键 + 聊天面板 + 自带脚本的完整例子",
  "keybinds": [
    { "action": "ModExampleChat", "keys": ["F7"] },
    { "action": "ModExampleQuick", "keys": ["Ctrl+F7"] }
  ],
  "chat": {
    "max_lines": 100,
    "max_length": 200,
    "font_size": 16,
    "width": 460,
    "height": 280
  },
  "aux_script": "example_helper.gd"
}
```

`example_helper.gd` 的关键点：

```gdscript
extends Node                       # 会被挂到 GameCanvs 下

const ACTION_CHAT := "ModExampleChat"    # 必须和 keybinds 里的 action 一致

func apply(mod_root: String) -> void:
    set_meta("mod_root", mod_root)
    # 挂 HUD、连信号、开输入处理都写在这里
    set_process_unhandled_input(true)

func reset() -> void:
    # 撤销 apply() 里挂的一切，否则停用后 HUD 会留在屏幕上
    set_process_unhandled_input(false)

func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed(ACTION_CHAT):
        var canvas := get_parent()
        var chat: Variant = canvas.get("player_message") if canvas else null
        if chat and chat.has_method("vis_change"):
            chat.call("vis_change")
        get_viewport().set_input_as_handled()
```

两个约定值得抄：

- 用 `_unhandled_input` 而不是 `_input`：输入框正在打字时不该抢键。
- 按键的 **action 名**由 `keybinds` 建，脚本只负责响应，不要自己 `InputMap.add_action()`。

把整个目录压成 zip（套不套一层都行）→ 设置 → Mod → 添加，就能看到：
列表里出现条目和小字、装完弹出描述面板（README 已排版）、`F7` 开关聊天面板。

---

## §10 陷阱与排查

### 致命

1. **重写 `dig_rpc` / `atk_rpc`** → 传球扣球抛球全废。`ActionNode` 上没有这两个方法，
   `super.dig_rpc()` 调不到。要拦截就接 `on_player_dig` / `on_player_atk` 信号。

2. **重写 `ai()` 却不调 `super.ai()`** → 角色变木桩。

3. **脚本撞安全黑名单**（子串匹配）→ 整个动作脚本被拒，角色退回默认 AI。
   注释里的 `execute` 也算。

4. **`_process` 在操控态被关掉** → 玩家操控时你写的逻辑一帧都不跑。
   在 `OnStateChange` 里 `super(value)` 之后自己再 `set_process(true)`（§3.1）。

5. **`set_script` 后 `@onready` 引用可能是 null** → `_ready` 不保证重触发，
   在 `_ready` 和 `OnStateChange` 两处都做幂等初始化。

6. **`ball.G` 置 0 后忘了还原** → 球永远不落地。在 `_exit_tree()` 里兜底恢复。

7. **`aux_script` 用了 Windows 保留名**（`aux.gd` / `con.gd` / `nul.gd` / `prn.gd`）
   → `FileAccess.open()` 直接失败，脚本永远加载不上，日志只有一行
   `Mod 辅助脚本加载失败`。换个文件名就好。

8. **`aux_script` 的 `reset()` 没写干净** → 每次改任意 Mod 的开关都会
   `reset_aux_features()` 再重建，HUD / 信号会叠两层甚至泄漏。
   `apply()` 里挂的东西必须在 `reset()` 里逐项撤销。

9. **`aux_script` 在 `user://` 建的文件没清** → 玩家删了 Mod，配置文件 / 缓存
   还留在 `user://` 里，重新装一次就接着用旧数据（改过的设置「自己回来了」）。
   写 `uninstall(mod_root)` 清掉（§1.7）。

### 常见

10. 改了 JSON 不生效 → 删掉 `Player/Configs/<名>.tres`
11. 球的质量当成 200（`Unity` 默认）或 2000（`ball.tscn`）→ 场上实际是 1000，所有力学计算都会错
12. 预测线用浮点比较 `t < force_time` → 多一帧冲量，落点偏几百像素；用整数步数
13. 用 `weight` 的默认值算球 → 同上
14. 预测步长用 0.016（`caculate_x` 的值）→ 和真实物理（1/60）对不上
15. 自己写 `for f in force_arr: f.kill()` → `kill()` 会 `erase` 当前元素，相邻的会被跳过。
    要么用 `clear_force()`，要么先 `force_arr.duplicate()`
16. `Input.is_action_just_pressed` 在 `await` 之后失效 → 判断放在 await 之前
17. 联机下只动本地球 → 先判 `ball.is_local`
18. `index` 写进 JSON 不会作用到 Player → `apply_config` 跳过它
19. mod 角色的名字不对 → 内部名（文件名）和 `display_name` 是两回事，见 §2.4
20. Mod 目录套了两层 → 停用只改最外层，等于没停。重新装一次会自动提平，或手动 `flatten()`
21. 改了 `config.json` 但描述没变 → 点一下条目重开描述面板；列表小字要重进设置页
22. 表格在描述面板里整块不见 → `[table=N]` 的 cell 数没对齐（§1.9）
23. README 太长卡住 → 不要自己截断，交给 `ModDescribePanel` 分页（§1.9）
24. `player.atk()` 直接调用 → 它是协程，会报 "Trying to call an async function
    without await"。要么 `await player.atk(...)`，要么用 `atk_rpc()`
25. 拿 `Tool.simulate()` 的落点去对齐 `ball.caculate_x()` → 两套积分模型不同
    （`Tool.dt = 0.1` + 自写阻力 vs 1/60 + `resistance`），对不上
26. 以为改 `Player.difficult` 能在专用服务器上生效 → setter 里强制
    `Difficult.Apocalypse`（§3.7）
27. 把角色配置放进 `Player/Configs/sub/` → `Player/Configs/` 不递归，扫不到
28. 想用 `Player/Configs/*.json` 改技能冷却 → `skill_time` 在角色 `.tscn` 上，
    配置里没有这个字段（§3.6）
29. 配饰 `texture_path` 指向 `user://mods/.../x.png` → `load()` 返回 null，
    节点在但不显示（§2.6）

### 排查顺序

```
1. 看 user://logs/godot.log 有没有「危险代码，已拒绝加载」/「辅助脚本加载失败」/ Parse Error
2. 确认 mod 文件夹名没有 _ 前缀；用 ModLoader.list_enabled_roots() 打印实际扫到的根
3. 确认角色配置名和动作脚本名完全一致（含大小写），且都按内部名命名
4. 删掉自动生成的 .tres 再进游戏
5. 在 _ready / apply() 里 print 一行，确认脚本真的被挂上了
6. 确认 player.action_node.get_script().resource_path 指向你的 mod
7. 辅助功能不生效 → 手动 ModLoader.apply_aux_features() 一次，看是否被后面的 Mod 覆盖
```

---

*本文所有接口均取自 0.69.4 明文工程，并用真实游戏环境 + `tools/mod_probe.tscn` 跑过验证。*
*发现与游戏不符的地方，以 `logs/godot.log` 的报错为准。*
