# Project Spellbreaker（《断法者》v0.6）

一款使用 **Godot 4.4 (GDScript)** 开发的 2D 横版跑轰 Boss Rush 动作游戏原型：融合《洛克人》高速跑轰手感与《魔兽世界》团本战斗机制（三色读条、压哨断法、击晕递减、多层充能冲锋、冲锋撞柱、踩圈符文塔、能量连线拉断、3 流派轻度构筑、普通/英雄/史诗难度分级、可视化试炼大厅、本地战绩存档、程序化粒子与动态分层 BGM），并**彻底取消“接触掉血”**，全部替换为清晰的主动攻击判定与空间预警。

> 策划文档：[docs/GDD_v0.2.md](docs/GDD_v0.2.md)（融合定稿） | [docs/GDD_v0.1.md](docs/GDD_v0.1.md)（初版原型记录）

## v0.6 核心特性
- **屏幕顶部 Boss 主施法条镜像（`CombatHUD`）**：
  - 在顶部 Boss 血条与破防条正下方实时镜像大号施法条（含 `! / S / X` 三色徽章、0.1s 倒计时与 **0.35s 白色压哨刻度线**），即使 Boss 瞬移到高台或屏幕边缘也能一眼捕获断法时机。
- **三色交互式训练木桩房（`[0]` 键 / 大厅快捷按钮）**：
  - 配备 3 个永生自动回血训练木桩（左台青金可踢断、右台紫条引导需击晕、地面红条不可打断）+ 双高台 + 圣殿立柱，方便随时测试 3 流派 DPS 循环、压哨踢断与眩晕 DR。
- **程序化战斗粒子爆发（`CombatVfx`）与动态分层 BGM（`BgmSynth`）**：
  - 零外部资源依赖：打断碎条、压哨金爆、破防双环、受击火花、立柱撞碎、踩圈与连线拉断全部配备高对比几何碎片与扩散冲击波。
  - 4 档无缝预烘焙合成器循环（`0=大厅 / 1=战斗 P1 / 2=Boss P2 / 3=Boss P3 高潮`）随 Boss 阶段自动升阶，支持 `M` 键或暂停菜单静音。
- **双瞄准模式 & 手柄震动反馈**：
  - 支持 `F` 键或暂停菜单实时切换 **8 向经典跑轰瞄准** 与 **360° 鼠标自由瞄准**；打断、破防、撞柱与受击接入差异化手柄震动。
- **可视化 Boss Rush 试炼大厅 + 本地战绩存档（`SaveManager`）+ `Esc` 暂停菜单**：
  - 完整 1 精英 + 3 差异化团本 Boss（艾尔德 / 瓦尔克 / 拉格）+ 4 战全连战；按 `Boss × 难度` 持久化最高评级、最快时间、峰值 DPS 与无伤徽章。
- **GitHub Actions CI 自动化守护**：每次 push / PR 自动在 Godot 4.4.1 headless 下运行全套冒烟与单元测试。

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
| 切训练房 / 试炼 / 难度 / 流派 / 瞄准 / 静音 / 重开 | `0`，`1`–`5`，`Tab`，`B`，`F`，`M`，`R` | `Start` 重开 |

## 运行 Headless 自动化测试（Godot 4.4）

```bash
# 试炼场冒烟测试（16 项断言：物理层、精英战、艾尔德转场与破防）
godot --headless --path . res://tests/smoke_test.tscn

# 核心机制与 v0.6 全套单元/集成测试（18 组测试：含 VFX/BGM、木桩房、存档、大厅、暂停、3流派、3机制与全 Boss 链路）
godot --headless --path . res://tests/unit_tests.tscn
```

## 目录结构
- `.github/workflows/godot-tests.yml` — Godot 4.4.1 Headless CI 工作流
- `docs/` — 策划文档（`GDD_v0.2.md`、`GDD_v0.1.md`）
- `scenes/main/` — `main_menu.tscn`（试炼大厅）、`arena.tscn`（战斗与训练竞技场）
- `scripts/core/` — 事件总线、顿帧/震屏、音效/BGM 合成器、`CombatVfx`、`CombatStats`、`DifficultyConfig`、`TalentBuild`、`SaveManager`
- `scripts/resources/` — `SpellData` 数据资源定义
- `scripts/components/` — 可复用战斗组件（Health / Stagger / CastBar / StatusEffect / ChargeAbility / Hitbox / Hurtbox）
- `scripts/mechanics/` — 团本通用机制组件（`SoakTower`、`ArenaPillar`、`TetherLink`）
- `scripts/player/` — 主角控制器（8向/360°瞄准、多层充能、3流派、连锁闪电与震动）
- `scripts/bosses/` — 训练木桩、巡逻兵、艾尔德、瓦尔克、拉格、虚空魔典、祈祷祭司、自爆火灵
- `scripts/ui/` — 试炼大厅 `MainMenuController`、`PauseOverlay`、世界空间与顶部镜像三色读条、`CombatHUD`
- `tests/` — Headless 冒烟测试与单元/集成测试套件
