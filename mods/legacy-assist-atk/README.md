# 还原老版辅助进攻（LegacyAssistAtk）

把 v0.69.1 辅助进攻的出球方式，还原成 v0.54.1 的算法。**不动游戏原文件，装 mod 即可。**

## 老版 vs 新版的差异

v0.54.1（`Unity/Player/player.gd` 的 `dig()`）：

```gdscript
"Atk":
    ball.pass_ball(team_dir * 300, 0, 0.2, final_dig_force / 1.5, is_cancel)
```

v0.69.1（`Unit/Player/player.gd` 的 `dig()`）：

```gdscript
DigType.Atk:
    var buf = -1 if is_cancel else 1
    ball.add_force(Vector2(team_dir * buf, -3), final_set_force / 1.65, 0.2)
```

老版是**先定落点、再解方向**（`Tool.calculate_pass_ball`），落点稳定；新版是**写死方向**，落点随起球位置浮动。实测三种起球状态下，新版落点比老版近 25% ~ 96%，偏后上 200 时几乎原地落下。

## 本 mod 做了什么

在 `on_player_dig` 信号里，只处理 `DigType.Atk`：

1. **摘掉新版那一脚力**：新版先 `add_force` 再发信号，所以信号里 `force_arr` 上有它。按方向、量级、时长三项匹配移除。
2. **按老版公式加力**：复刻 `pass_ball` 内部两步——`vel = f*ft/weight`，`dir = Tool.calculate_pass_ball(...)`，目标点 `(team_dir*300, 0)`，力度 `dig_force*100000/1.5`。
3. `is_cancel` 时 `dir.x` 取反，与老版 `pass_ball` 一致。

**没有重写任何代码逻辑**：`Tool.calculate_pass_ball` 两版实现逐字相同，直接调用；`add_force` 也是原方法。新写的只有"摘力"那十几行，因为新版多出来的那一步无法从外部取消。

### 等价性验证

用逐帧复刻的物理循环（1/60 步长，含阻力项）跑了两条路径，5 种起球状态 × 取消/不取消 = 10 组：

| 起点 | 老版落点 | mod 落点 | 误差 |
|---|---|---|---|
| (0, 0) | 206.74 | 206.74 | 0.0000 |
| (-100, -100) | 181.32 | 181.32 | 0.0000 |
| (-200, -200) | 163.12 | 163.12 | 0.0000 |
| (120, -60) | 248.17 | 248.17 | 0.0000 |
| (-50, -300) | 217.69 | 217.69 | 0.0000 |

10 组全部 0 误差。验证脚本：`D:\dsh-data\apk-lift\cybervolley\scripts\verify_mod.py`。

## 文件结构

```
LegacyAssistAtk/
├── config.json                          # mod_name 必须是 LegacyAssistAtk
├── README.md
└── Player/
    ├── Configs/LegacyAssist.json        # 角色配置（选人界面出现的新角色）
    └── Actions/LegacyAssistAtk.gd       # 动作脚本（hook 在这里）
```

## 安装

1. 把 `LegacyAssistAtk` 整个文件夹压成 zip（zip 内第一层必须是 `LegacyAssistAtk/`，不能是裸文件）。
2. 游戏内：设置 → 添加 Mod → 选这个 zip。
3. 进选人界面，会出现一个叫 `LegacyAssist` 的角色，用它试辅助进攻。

## 已知限制

- **只对直接调用 `on_player_dig` 的路径生效**。AI 的辅助进攻不经过这个信号（AI 用 `dig_rpc` 在别处触发），所以 AI 仍走新版逻辑。
- **鼠标自由出球（F2 模式）不受影响**：带 `angle` 的分支在 mod 里被显式跳过。
- 每次出手会多产生一个已被移除的 `BaseForce` 对象，对象池自动回收，不影响性能。
- 联机时 `pending_force` 会被改写两次（新版一次、老版一次），两端各自本地复算，行为仍一致。
- **联机时只有 host 生效**：客户端 `dig()` 直接 return，信号不发出。
- **力度已调到 1.65（与原版 v0.54.1 的 1.5 不同）**：为了让出手更快。落点几乎不变（205 vs 207），但球速曲线和老版不同，见下。

## 当前手感（FORCE_DIV = 1.65）

| 指标 | 老版原版 (1.5) | 当前 mod (1.65) | 新版 (1.65 + 固定方向) |
|---|---|---|---|
| 出球角 | 68.8° | **62.6°** | 71.6° |
| 冲量末速度 | 456 | **412** | 398 |
| 顶点速度 | 214 | **246** | 172 |
| 落点 (0,0) | 207 | **205** | 154 |
| 落点 (−100,−100) | 181 | **181** | 79 |

也就是说：**落点仍然是老版的稳定行为**，但球被打得更平、更快（顶点速度比老版高 15%）。

## 调参说明

想把球速完全拉回新版水平，但接受落点变近，把 `FORCE_DIV` 改成 **1.75** 左右；
想严格还原老版 v0.54.1 的手感，改回 **1.5**。

## 调参

改 `Player/Actions/LegacyAssistAtk.gd` 顶部常量：

| 常量 | 默认 | 作用 |
|---|---|---|
| `TARGET_DIST` | 300.0 | 老版定点距离，调大传更远 |
| `FORCE_DIV` | **1.65** | 力度除数。1.5 = 严格还原老版；越小力度越大；越大越平越快 |
| `DIG_FORCE` | 100.0 | 老版 `dig_force` 默认值，对应新版 `set_force` |
