# Project Spellbreaker（《断法者》v0.7）

一款使用 **Godot 4.4 (GDScript)** 开发的 2D 横版跑轰 Boss Rush 动作游戏原型：融合《洛克人》高速跑轰手感与《魔兽世界》团本战斗机制（三色读条、压哨断法、击晕递减、多层充能冲锋、冲锋撞柱、踩圈符文塔、能量连线拉断、双子共享血池、3 流派轻度构筑、普通/英雄/史诗专属变体、`.tres` 数据驱动大厅、本地战绩存档、程序化粒子与动态分层 BGM），并**彻底取消“接触掉血”**。

> 策划文档：[docs/GDD_v0.2.md](docs/GDD_v0.2.md)（融合定稿） | [docs/GDD_v0.1.md](docs/GDD_v0.1.md)（初版原型记录）

## v0.7 核心特性
- **Boss 4《双子魔导·索尔与露娜》（共享血池双子团本战）**：
  - 地面烈阳魔导 **索尔**（青金可踢断【日冕齐射】+ 红条【日蚀光柱】）与高台月蚀魔导 **露娜**（紫条需击晕【月蚀共鸣 / 月蚀新星】）共享一条总血条与破防条，击打任意一人均实时同步扣除总血量与韧性。
  - P2（≤50% HP）进入**日月共振**：两人同步读青金条 + 紫条，史诗难度下更会叠加 `TetherLink` 三线压迫！
- **史诗难度（Mythic）专属隐藏机制变体**：
  - **Boss 1 艾尔德**：P2 同步召唤**左右双虚空魔典**（双倒计时灭团陨石，考验连环冲锋断法）。
  - **Boss 2 瓦尔克**：同步生成**双制裁符文塔** + P3 触发**左右外沿圣火缩圈**。
  - **Boss 3 拉格**：熔岩火圈升级为**五连火圈** + P2 召唤**双自爆火灵夹击**。
  - **Boss 4 双子魔导**：P2 双读条同步挂载星界连线。
- **`.tres` 数据驱动架构与 3×2 试炼大厅**：
  - 所有 6 场试炼（1 精英 + 4 差异化 Boss + 全 5 战 Boss Rush 连战）由 `data/encounters/*.tres`（`EncounterConfig`）驱动；在史诗难度下，大厅卡片实时高亮各 Boss 的史诗专属机制说明。
- **完整战斗与视听基建**：
  - 顶部 Boss 主施法条镜像（含 0.35s 压哨刻度）、三色永生训练木桩房（`[0]`）、程序化几何粒子（`CombatVfx`）、4 档动态分层 BGM（`BgmSynth`，`[M]` 静音）、8 向/360° 鼠标瞄准切换（`[F]`）、手柄震动、`Esc` 暂停菜单、本地战绩持久化（`SaveManager`）与 GitHub Actions CI。

## 操作说明

| 功能 | 键盘 / 鼠标 | 手柄 |
| :--- | :--- | :--- |
| 移动 / 瞄准方向 | `A / D / W / S` 或方向键（`F` 切 360° 鼠标瞄准） | 左摇杆 / 十字键 |
| 跳跃 / 下穿平台 | `Space`（`S + Space` 下穿平台） | `A` |
| 主武器射击 | `J` 或 鼠标左键 | `X` 或 `RT` |
| 冲锋（2–3 层充能） | `Shift` 或 `K` | `B` 或 `RB` |
| 打断踢（断青金条） | `L` 或 鼠标右键 | `Y` 或 `LB` |
| 读条击晕波（断紫条） | `U` 或 `Q` | `LT` |
| 暂停 / 返回大厅 | `Esc` | — |
| 训练房 / 试炼 / 难度 / 流派 / 瞄准 / 静音 / 重开 | `0`，`1`–`6`，`Tab`，`B`，`F`，`M`，`R` | `Start` 重开 |

## 运行 Headless 自动化测试（Godot 4.4）

```bash
# 试炼场冒烟测试（16 项断言：物理层、精英战、艾尔德转场与破防）
godot --headless --path . res://tests/smoke_test.tscn

# 全套机制与 v0.7 单元/集成测试（20 组测试：含双子共享血池、全 Boss 史诗变体、.tres 加载、VFX/BGM、存档与全 Boss 链路）
godot --headless --path . res://tests/unit_tests.tscn
```

## 目录结构
- `.github/workflows/godot-tests.yml` — Godot 4.4.1 Headless CI 工作流
- `data/encounters/` — 6 份 `.tres` 数据驱动试炼配置（`EncounterConfig`）
- `docs/` — 策划文档（`GDD_v0.2.md`、`GDD_v0.1.md`）
- `scenes/main/` — `main_menu.tscn`（3×2 试炼大厅）、`arena.tscn`（战斗与训练竞技场）
- `scripts/core/` — 事件总线、顿帧/震屏、音效/BGM 合成器、`CombatVfx`、`CombatStats`、`DifficultyConfig`、`TalentBuild`、`SaveManager`
- `scripts/resources/` — `SpellData`、`EncounterConfig`
- `scripts/components/` — 可复用战斗组件（Health / Stagger / CastBar / StatusEffect / ChargeAbility / Hitbox / Hurtbox）
- `scripts/mechanics/` — 团本通用机制组件（`SoakTower`、`ArenaPillar`、`TetherLink`）
- `scripts/player/` — 主角控制器（8向/360°瞄准、多层充能、3流派、连锁闪电与震动）
- `scripts/bosses/` — 训练木桩、巡逻兵、艾尔德、瓦尔克、拉格、双子索尔与露娜、虚空魔典、祈祷祭司、自爆火灵
- `scripts/ui/` — 试炼大厅 `MainMenuController`、`PauseOverlay`、世界空间与顶部镜像三色读条、`CombatHUD`
- `tests/` — Headless 冒烟测试与单元/集成测试套件（共 36 项通过）
