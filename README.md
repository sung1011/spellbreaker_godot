# Project Spellbreaker（《断法者》v0.8 — Demo Release Candidate）

> **在线浏览器直接试玩（GitHub Pages）**：https://sung1011.github.io/spellbreaker_godot/
>
> 策划文档：[docs/GDD_v0.2.md](docs/GDD_v0.2.md)（融合定稿） | [docs/GDD_v0.1.md](docs/GDD_v0.1.md)（初版原型记录）

一款使用 **Godot 4.4 (GDScript)** 开发的 2D 横版跑轰 Boss Rush 动作游戏原型：融合《洛克人》高速跑轰手感与《魔兽世界》团本战斗机制（三色读条、压哨断法、击晕递减、多层充能冲锋、冲锋撞柱、踩圈符文塔、能量连线拉断、双子共享血池、3 流派轻度构筑、普通/英雄/史诗专属变体、`.tres` 数据驱动大厅、3 步实操新手教学、色盲无障碍高对比配色、本地存档与多平台导出预设），并**彻底取消“接触掉血”**。

## v0.8 核心特性
- **3 步实操新手引导（`[T]` / 大厅「新手教学」）**：
  - `TutorialController` 引导玩家在 60 秒内掌握三大铁律：**第 1 步** 冲锋穿身体验“零接触伤害” -> **第 2 步** `L` / 右键打断青金条 -> **第 3 步** `U` / `Q` 击晕波打断紫条，完成后自动写入持久化完成标记。
- **无障碍与完整设置持久化（`Esc` 暂停与设置面板）**：
  - **色盲高对比读条配色（Okabe-Ito）**：一键切换青金/紫/红读条至色觉无障碍蓝/橙/洋红高对比配色（同步作用于世界空间读条与顶部 Boss 主施法条）。
  - **镜头震动开关**、**音效（SFX）与 BGM 独立静音**、**8 向 / 360° 鼠标瞄准持久化**：全部写入 `user://spellbreaker_records.json`，启动时自动同步恢复。
- **多平台构建导出预设（`export_presets.cfg`）**：
  - 内置 `Web (HTML5)`、`Windows Desktop`、`Linux` 3 套标准导出配置，自动排除 `tests/*`，可直接通过 Godot 4.4 编辑器或 CLI 导出 Demo 包。
- **完整团本 Boss 阵容与视听基建（v0.1–v0.7）**：
  - 6 场 `.tres` 数据驱动试炼（精英巡逻兵、虚空织法者·艾尔德、圣焰审判官·瓦尔克、熔炉呼焰者·拉格、双子魔导·索尔与露娜、全 5 战 Boss Rush 连战）+ 永生三色木桩训练房（`[0]`）。
  - 普通 / 英雄 / 史诗 3 档难度（史诗含全 4 Boss 专属隐藏机制变体）、3 流派构筑（断法大师 / 移动炮台 / 冰霜控制）、程序化几何粒子（`CombatVfx`）、4 档动态分层 BGM（`BgmSynth`）、手柄震动与 GitHub Actions CI。

## 操作说明

| 功能 | 键盘 / 鼠标 | 手柄 |
| :--- | :--- | :--- |
| 移动 / 瞄准方向 | `A / D / W / S` 或方向键（`F` 切 360° 鼠标瞄准） | 左摇杆 / 十字键 |
| 跳跃 / 下穿平台 | `Space`（`S + Space` 下穿平台） | `A` |
| 主武器射击 | `J` 或 鼠标左键 | `X` 或 `RT` |
| 冲锋（2–3 层充能） | `Shift` 或 `K` | `B` 或 `RB` |
| 打断踢（断青金条） | `L` 或 鼠标右键 | `Y` 或 `LB` |
| 读条击晕波（断紫条） | `U` 或 `Q` | `LT` |
| 暂停 / 无障碍设置 / 返回大厅 | `Esc` | — |
| 新手教学 / 训练房 / 试炼 | `T`，`0`，`1`–`6` | — |
| 难度 / 流派 / 瞄准 / BGM 静音 / 重开 | `Tab`，`B`，`F`，`M`，`R` | `Start` 重开 |

## 运行 Headless 自动化测试（Godot 4.4）

```bash
# 试炼场冒烟测试（16 项断言：物理层、精英战、艾尔德转场与破防）
godot --headless --path . res://tests/smoke_test.tscn

# 全套机制与 v0.8 单元/集成测试（22 组测试：含 3 步新手教学、色盲配色/震屏/静音持久化、导出预设、双子共享血池与史诗变体）
godot --headless --path . res://tests/unit_tests.tscn
```

## 目录结构
- `.github/workflows/godot-tests.yml` — Godot 4.4.1 Headless CI 工作流
- `export_presets.cfg` — Web (HTML5) / Windows / Linux 多平台导出预设
- `data/encounters/` — 6 份 `.tres` 数据驱动试炼配置（`EncounterConfig`）
- `docs/` — 策划文档（`GDD_v0.2.md`、`GDD_v0.1.md`）
- `scenes/main/` — `main_menu.tscn`（3×2 试炼大厅 + 新手教学入口）、`arena.tscn`（战斗/教学/训练竞技场）
- `scripts/core/` — 事件总线、顿帧/震屏、SFX/BGM 合成器、`CombatVfx`、`CombatStats`、`DifficultyConfig`、`TalentBuild`、`SaveManager`
- `scripts/resources/` — `SpellData`（含 Okabe-Ito 色盲高对比色板）、`EncounterConfig`
- `scripts/components/` — 可复用战斗组件（Health / Stagger / CastBar / StatusEffect / ChargeAbility / Hitbox / Hurtbox）
- `scripts/mechanics/` — 团本机制与教学组件（`SoakTower`、`ArenaPillar`、`TetherLink`、`TutorialController`）
- `scripts/player/` — 主角控制器（8向/360°瞄准、多层充能、3流派、连锁闪电与震动）
- `scripts/bosses/` — 训练木桩、巡逻兵、艾尔德、瓦尔克、拉格、双子索尔与露娜、虚空魔典、祈祷祭司、自爆火灵
- `scripts/ui/` — 试炼大厅 `MainMenuController`、暂停与无障碍设置面板 `PauseOverlay`、世界空间与顶部镜像三色读条、`CombatHUD`
- `tests/` — Headless 冒烟测试与单元/集成测试套件（共 38 项通过）
