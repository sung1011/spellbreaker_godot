# Project Spellbreaker（《断法者》v0.95 — Ultimate Boss 5, Relics & Keybinds）

> **在线浏览器直接试玩（GitHub Pages）**：https://sung1011.github.io/spellbreaker_godot/
>
> 策划文档：[docs/GDD_v0.2.md](docs/GDD_v0.2.md)（融合定稿） | [docs/GDD_v0.1.md](docs/GDD_v0.1.md)（初版原型记录）

一款使用 **Godot 4.4 (GDScript)** 开发的 2D 横版跑轰 Boss Rush 动作游戏原型：融合《洛克人》高速跑轰手感与《魔兽世界》团本战斗机制（5 大差异化团本 Boss + 全 6 战终极连战、2 槽 `.tres` 圣物构筑、全键位自定义改键、三色读条、压哨断法、击晕递减、多层充能冲锋、冲锋撞柱、踩圈符文塔、能量连线拉断、双子共享血池、WebGL2 2D Shader 与连断音阶反馈），并**彻底取消“接触掉血”**。

## v0.95 核心特性
- **Boss 5《大断法审判长·奥术奇点》（终极 3 阶段守关战）& 全 6 战 Boss Rush（`[7]`）**：
  - **P1（100%–65%）**：瞬移锚点 + 青金条【奇点裁决】+ 红条【扫荡光墙】+ 镜像分身。
  - **P2（65%–30%）**：升起高台 + 律法联动（`SoakTower` 踩圈符文塔 + 纵横双光墙 + 左右双镜像同步读青金/紫条，击破镜像可对 Boss 造成额外破韧）。
  - **P3（≤30%）**：开启 **25s 软狂暴倒计时**（史诗难度 20s + 挂载奇点牵引线），全施法加速考核极限 DPS 与压哨连断！
- **2 槽 `.tres` 圣物 / 雕文构筑系统（大厅 `[Q]` / `[E]` 或点击切换）**：
  - 内置 6 枚数据驱动圣物（`data/relics/*.tres`）：**压哨虹吸**（压哨回 12 HP）、**残影爆破**（冲锋落点 28 伤 AoE）、**碎韧圣印**（击晕波破韧 +45%）、**时序回流**（断法返还击晕 2.5s CD）、**高压核心**（≥75% 血量武器 +20% 伤害）、**机制守护**（踩圈/撞柱/拉线成功回 10 HP），自动持久化保存。
- **全键位自定义改键（`Esc` → 「自定义键位设置」）**：
  - 支持对移动、跳跃、射击、冲锋、打断踢、击晕波 7 项核心键位一键监听改键、持久化保存与恢复默认，战斗 HUD 技能栏与底部提示条实时同步显示最新自定义按键。
- **动作手感、Shader 与无障碍基建（v0.1–v0.9）**：
  - 0.14s 技能预输入缓冲、5 节物理能量披风、WebGL2 2D Shader（受击闪白 / 破防金色电弧 / 预警扫描线）、连断音阶与 Boss 击杀 0.42s 终结慢动作、Okabe-Ito 色盲配色、3 步新手教学（`[T]`）、三色木桩房（`[0]`）与全自动 GitHub Pages 部署。

## 操作说明

| 功能 | 键盘 / 鼠标（可在 `Esc` 自由改键） | 手柄 |
| :--- | :--- | :--- |
| 移动 / 瞄准方向 | `A / D / W / S` 或方向键（`F` 切 360° 鼠标瞄准） | 左摇杆 / 十字键 |
| 跳跃 / 下穿平台 | `Space`（`S + Space` 下穿平台） | `A` |
| 主武器射击 | `J` 或 鼠标左键 | `X` 或 `RT` |
| 冲锋（2–3 层充能） | `Shift` 或 `K` | `B` 或 `RB` |
| 打断踢（断青金条） | `L` 或 鼠标右键 | `Y` 或 `LB` |
| 读条击晕波（断紫条） | `U` 或 `Q` | `LT` |
| 暂停 / 改键 / 无障碍 / 全屏 | `Esc` / `F11` | — |
| 大厅选关 / 圣物 / 教学 / 木桩 | `1`–`7`，`Q / E`，`T`，`0` | — |
| 难度 / 流派 / 瞄准 / BGM 静音 / 重开 | `Tab`，`B`，`F`，`M`，`R` | `Start` 重开 |

## 运行 Headless 自动化测试（Godot 4.4）

```bash
# 试炼场冒烟测试（16 项断言：物理层、精英战、艾尔德转场与破防）
godot --headless --path . res://tests/smoke_test.tscn

# 全套机制与 v0.95 单元/集成测试（25 组测试：含 Boss 5 三阶段/镜像/软狂暴、6 枚圣物、自定义改键、0.14s 缓冲、Shader 与全 Boss 史诗变体）
godot --headless --path . res://tests/unit_tests.tscn
```

## 目录结构
- `.github/workflows/` — Godot 4.4.1 Headless 测试与 GitHub Pages / 三平台自动构建发布工作流
- `assets/fonts/` — 精简版思源黑体 Web 中文字库（`spellbreaker_ui.otf`）
- `shaders/` — WebGL2 兼容 2D Shader（`combat_entity.gdshader`、`telegraph_scan.gdshader`）
- `export_presets.cfg` — Web (HTML5) / Windows / Linux 多平台导出预设
- `data/encounters/` — 7 份 `.tres` 数据驱动试炼配置（含 Boss 5 奥术奇点与全 6 战连战）
- `data/relics/` — 6 份 `.tres` 圣物/雕文构筑配置（`RelicData`）
- `docs/` — 策划文档（`GDD_v0.2.md`、`GDD_v0.1.md`）
- `scenes/main/` — `main_menu.tscn`（4+3 试炼大厅 + 2 槽圣物）、`arena.tscn`（战斗/教学/训练竞技场）
- `scripts/core/` — 事件总线、顿帧/慢动作/缩放/连断、改键管理（`KeybindManager`）、SFX/BGM 合成器、`CombatVfx`、`CombatStats`、`SaveManager`
- `scripts/resources/` — `SpellData`、`EncounterConfig`、`RelicData`
- `scripts/components/` — 可复用战斗组件（Health / Stagger / CastBar / StatusEffect / ChargeAbility / Hitbox / Hurtbox）
- `scripts/mechanics/` — 团本机制与教学组件（`SoakTower`、`ArenaPillar`、`TetherLink`、`TutorialController`）
- `scripts/player/` — 主角控制器（0.14s 缓冲、6 枚圣物特效、飘动披风、多层充能、3 流派与震动）
- `scripts/bosses/` — 训练木桩、巡逻兵、艾尔德、瓦尔克、拉格、双子索尔与露娜、大断法审判长奥术奇点、镜像分身、魔典、祭司、火灵
- `scripts/ui/` — 试炼大厅 `MainMenuController`、暂停/改键/无障碍面板 `PauseOverlay`、世界空间与顶部镜像三色读条、`CombatHUD`
- `tests/` — Headless 冒烟测试与单元/集成测试套件（共 41 项通过）
