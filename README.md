# Project Spellbreaker（《断法者》v1.0 — Official Release）

> **在线浏览器直接试玩（GitHub Pages）**：https://sung1011.github.io/spellbreaker_godot/
>
> **发行包下载（Web / Windows / Linux）**：https://github.com/sung1011/spellbreaker_godot/releases
>
> 策划文档：[docs/GDD_v0.2.md](docs/GDD_v0.2.md)（融合定稿） | [docs/GDD_v0.1.md](docs/GDD_v0.1.md)（初版原型记录）

一款使用 **Godot 4.4 (GDScript)** 开发的 2D 横版跑轰 Boss Rush 动作游戏：融合《洛克人》高速跑轰手感与《魔兽世界》团本战斗机制（5 大差异化团本 Boss + 全 6 战终极连战、大秘境每日/自定义词缀挑战、WarcraftLogs 风格死亡复盘、2 槽 `.tres` 圣物构筑、全键位自定义改键、三色读条、压哨断法、击晕递减、多层充能冲锋、WebGL2 2D Shader 与连断音阶反馈），并**彻底取消“接触掉血”**。

## v1.0 核心特性
- **大秘境每日 / 自定义词缀挑战（`[V]` 或大厅顶部切换）**：
  - 内置 4 大经典词缀：**残暴**（Boss HP +25% / 伤害 +15%）、**易爆**（定时生成可踢断/点掉的 `ExplosiveOrb` 易爆火球）、**火山**（脚下定时喷发熔岩柱预警）、**重伤**（血量低于 80% 持续流血至抬满），支持按日期种子生成的「今日双词缀」与四词缀地狱模式。
- **WarcraftLogs / Details! 风格战斗日志与死因复盘**：
  - 战败时自动弹出 **「死因复盘 // DEATH RECAP」**，按时间戳精准列出最近 4 条承伤来源、漏断法术与机制失误；通关时展示 **「团本战斗复盘 // COMBAT LOG」** 汇总断法命中率、压哨/漏断统计与大秘境词缀达成。
- **一键自动化发版流水线（`.github/workflows/release.yml`）**：
  - 推送 `v*.*.*` Tag 自动执行全套 43 项 Headless 测试 → 打包 Web (HTML5) / Windows x64 / Linux x64 归档 → 自动发布 GitHub Release 并同步更新 GitHub Pages。
- **完整团本内容、构筑与手感基建（v0.1–v0.95）**：
  - **5 大差异化 Boss + 全 6 战 Boss Rush（`[1]`–`[7]`）**：精英巡逻兵、虚空织法者·艾尔德、大裁判官·瓦尔克、炎魔唤法者·拉格、双子魔导·索尔与露娜、终极守关 Boss 5《大断法审判长·奥术奇点》（3 阶段 + 双镜像 + 光墙踩圈 + P3 软狂暴倒计时）。
  - **2 槽 `.tres` 圣物构筑（`[Q]`/`[E]`）** + **3 流派（`[B]`）** + **3 档难度含全 Boss 史诗变体（`[Tab]`）** + **7 项核心键位自定义改键（`Esc`）** + **0.14s 输入缓冲 & WebGL2 Shader** + **Okabe-Ito 色盲配色 & 3 步实操教学（`[T]`）**。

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
| 大厅选关 / 圣物 / 词缀 / 教学 / 木桩 | `1`–`7`，`Q / E`，`V`，`T`，`0` | — |
| 难度 / 流派 / 瞄准 / BGM 静音 / 重开 | `Tab`，`B`，`F`，`M`，`R` | `Start` 重开 |

## 运行 Headless 自动化测试（Godot 4.4）

```bash
# 试炼场冒烟测试（16 项断言：物理层、精英战、艾尔德转场与破防）
godot --headless --path . res://tests/smoke_test.tscn

# 全套机制与 v1.0 单元/集成测试（27 组测试：含大秘境 4 词缀/每日种子、死因复盘日志、Boss 5、6 圣物、改键与全 Boss 史诗变体）
godot --headless --path . res://tests/unit_tests.tscn
```

## 目录结构
- `.github/workflows/` — Headless CI 测试、GitHub Pages 在线部署与 Tag 自动 Release 流水线
- `assets/fonts/` — 精简版思源黑体 Web 中文字库（`spellbreaker_ui.otf`）
- `shaders/` — WebGL2 兼容 2D Shader（`combat_entity.gdshader`、`telegraph_scan.gdshader`）
- `export_presets.cfg` — Web (HTML5) / Windows / Linux 多平台导出预设
- `data/encounters/` — 7 份 `.tres` 数据驱动试炼配置（含 Boss 5 奥术奇点与全 6 战连战）
- `data/relics/` — 6 份 `.tres` 圣物/雕文构筑配置（`RelicData`）
- `docs/` — 策划文档（`GDD_v0.2.md`、`GDD_v0.1.md`）
- `scenes/main/` — `main_menu.tscn`（4+3 试炼大厅 + 圣物与词缀切换）、`arena.tscn`（战斗/教学/训练竞技场）
- `scripts/core/` — 事件总线、顿帧/慢动作/缩放/连断、大秘境词缀（`AffixConfig`）、改键管理（`KeybindManager`）、SFX/BGM 合成器、`CombatVfx`、`CombatStats`（含死亡复盘日志）、`SaveManager`
- `scripts/resources/` — `SpellData`、`EncounterConfig`、`RelicData`
- `scripts/components/` — 可复用战斗组件（Health / Stagger / CastBar / StatusEffect / ChargeAbility / Hitbox / Hurtbox）
- `scripts/mechanics/` — 团本与词缀机制（`SoakTower`、`ArenaPillar`、`TetherLink`、`ExplosiveOrb`、`TutorialController`）
- `scripts/player/` — 主角控制器（0.14s 缓冲、6 枚圣物特效、飘动披风、多层充能、3 流派与震动）
- `scripts/bosses/` — 训练木桩、巡逻兵、艾尔德、瓦尔克、拉格、双子索尔与露娜、大断法审判长奥术奇点、镜像分身、魔典、祭司、火灵
- `scripts/ui/` — 试炼大厅 `MainMenuController`、暂停/改键/无障碍面板 `PauseOverlay`、世界空间与顶部镜像三色读条、`CombatHUD`（含死亡与战斗复盘面板）
- `tests/` — Headless 冒烟测试与单元/集成测试套件（共 43 项通过）
