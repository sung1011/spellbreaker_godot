# Project Spellbreaker（《断法者》v0.5）

一款使用 **Godot 4.4 (GDScript)** 开发的 2D 横版跑轰 Boss Rush 动作游戏原型：融合《洛克人》高速跑轰手感与《魔兽世界》团本战斗机制（三色读条、压哨断法、击晕递减、多层充能冲锋、冲锋撞柱、踩圈符文塔、能量连线拉断、3 流派轻度构筑、普通/英雄/史诗难度分级、可视化试炼大厅与本地战绩存档），并**彻底取消“接触掉血”**，全部替换为清晰的主动攻击判定与空间预警。

> 策划文档：[docs/GDD_v0.2.md](docs/GDD_v0.2.md)（融合定稿） | [docs/GDD_v0.1.md](docs/GDD_v0.1.md)（初版原型记录）

## v0.5 核心特性
- **可视化 Boss Rush 试炼大厅（主入口 `main_menu.tscn`）**：
  - 打开即进入暗黑圣殿风试炼大厅，支持键鼠与方向键完整导航；集中配置 **3 档难度**、**3 大流派** 与 **5 张试炼卡片**，实时展示当前难度下的**最佳评级、最快通关时间、峰值 DPS 与零受击无伤徽章**。
- **本地战绩与偏好持久化（`SaveManager`）**：
  - 自动写入 `user://spellbreaker_records.json`，按 `Boss × 难度` 独立存档且永不降级历史最佳纪录；通关横幅自动标注 `★新最佳评级 / ★新速通纪录 / ★无伤徽章解锁`。
- **战斗内 `Esc` 暂停菜单（`PauseOverlay`）**：
  - 随时暂停/继续、重开当前试炼、切换难度或流派、一键返回试炼大厅。
- **彻底无接触伤害 + 三色读条 + 压哨断法**：
  - **青金条（可打断）**：`L` / 右键踢断 → 强顿帧、碎条、**冲锋充能 +1**、削韧、**3s +25% 增伤**。
  - **紫条（需硬控击晕）**：免疫踢断，需用《奥术震荡波》强行击晕打断。
  - **红条（不可打断）**：通过跳跃、充能冲锋规避或引撞立柱。
  - **压哨刻度线（末尾 0.35s）**：压哨断法升级为 **4s +35% 增伤** + 额外削韧。
- **3 流派轻度天赋构筑（`B` 键实时切换）**：
  - **狂暴断法流（Breaker）**：3 层冲锋、3.0s 踢断、每次断法触发**连锁破法闪电**。
  - **奥术炮台流（Turret）**：射速 +25%、单发伤害 +20%、读条震荡波时保持 **85% 移动速度**。
  - **冰霜控场流（Frost）**：震荡波 5.0s CD、270px 大范围、削韧 +50%、击晕 2.4s。
- **4 战 Boss Rush 阵容 + 3 套团本通用机制组件**：
  - `[1]` **精英《奥术巡逻兵》**（三色入门）
  - `[2]` **Boss 1《虚空织法者·艾尔德》**（双阶段激光 / 虹吸 / 高台魔典）
  - `[3]` **Boss 2《大裁判官·瓦尔克》**（3 阶段：`ArenaPillar` 冲锋撞柱自晕 / 祭司+紫条双控 / `SoakTower` 踩圈塔）
  - `[4]` **Boss 3《炎魔唤法者·拉格》**（2 阶段：熔岩火圈 / 烈焰新星 / `TetherLink` 灼热连线拉断 / 自爆火灵）
  - `[5]` **全 4 战 Boss Rush 连战**
- **GitHub Actions CI 自动化守护**：每次 push / PR 自动在 Godot 4.4.1 headless 下运行全套冒烟与单元测试。

## 操作说明

| 功能 | 键盘 / 鼠标 | 手柄 |
| :--- | :--- | :--- |
| 移动 / 瞄准方向 | `A / D / W / S` 或方向键 | 左摇杆 / 十字键 |
| 跳跃 / 下穿平台 | `Space`（`S + Space` 下穿平台） | `A` |
| 主武器射击 | `J` 或 鼠标左键 | `X` 或 `RT` |
| 冲锋（2–3 层充能） | `Shift` 或 `K` | `B` 或 `RB` |
| 打断踢（断青金条） | `L` 或 鼠标右键 | `Y` 或 `LB` |
| 读条击晕波（断紫条） | `U` 或 `Q` | `LT` |
| 暂停 / 返回大厅 | `Esc` | — |
| 快捷切试炼 / 难度 / 流派 / 重开 | `1`–`5`，`Tab`，`B`，`R` | `Start` 重开 |

## 运行 Headless 自动化测试（Godot 4.4）

```bash
# 试炼场冒烟测试（16 项断言：物理层、精英战、艾尔德转场与破防）
godot --headless --path . res://tests/smoke_test.tscn

# 核心机制与 v0.5 全套单元/集成测试（16 组测试：含存档持久化、试炼大厅、暂停菜单、3流派、3机制与全 Boss 链路）
godot --headless --path . res://tests/unit_tests.tscn
```

## 目录结构
- `.github/workflows/godot-tests.yml` — Godot 4.4.1 Headless CI 工作流
- `docs/` — 策划文档（`GDD_v0.2.md`、`GDD_v0.1.md`）
- `scenes/main/` — `main_menu.tscn`（试炼大厅）、`arena.tscn`（战斗竞技场）
- `scripts/core/` — 事件总线、顿帧/震屏、程序化音效、`CombatStats`、`DifficultyConfig`、`TalentBuild`、`SaveManager`
- `scripts/resources/` — `SpellData` 数据资源定义
- `scripts/components/` — 可复用战斗组件（Health / Stagger / CastBar / StatusEffect / ChargeAbility / Hitbox / Hurtbox）
- `scripts/mechanics/` — 团本通用机制组件（`SoakTower`、`ArenaPillar`、`TetherLink`）
- `scripts/player/` — 主角控制器（跑轰、多层充能、3 流派、狂暴断法连锁闪电）
- `scripts/bosses/` — 巡逻兵、艾尔德、瓦尔克、拉格、虚空魔典、祈祷祭司、自爆火灵
- `scripts/ui/` — 试炼大厅 `MainMenuController`、`PauseOverlay`、世界空间三色读条、`CombatHUD`
- `tests/` — Headless 冒烟测试与单元/集成测试套件
