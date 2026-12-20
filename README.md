# Project Spellbreaker（《断法者》v0.9 — Juice & Readability）

> **在线浏览器直接试玩（GitHub Pages）**：https://sung1011.github.io/spellbreaker_godot/
>
> 策划文档：[docs/GDD_v0.2.md](docs/GDD_v0.2.md)（融合定稿） | [docs/GDD_v0.1.md](docs/GDD_v0.1.md)（初版原型记录）

一款使用 **Godot 4.4 (GDScript)** 开发的 2D 横版跑轰 Boss Rush 动作游戏原型：融合《洛克人》高速跑轰手感与《魔兽世界》团本战斗机制（三色读条、压哨断法、击晕递减、多层充能冲锋、冲锋撞柱、踩圈符文塔、能量连线拉断、双子共享血池、3 流派轻度构筑、普通/英雄/史诗专属变体、`.tres` 数据驱动大厅、3 步实操新手教学、色盲无障碍高对比配色、程序化 2D Shader 与连断音阶反馈），并**彻底取消“接触掉血”**。

## v0.9 核心特性（手感与视听跃升）
- **0.14s 技能输入缓冲与角色动态演出**：
  - 冲锋 / 打断踢 / 击晕波全面支持 `0.14s` 动作预输入队列（配合土狼时间 + 跳跃缓冲），彻底消除高 APM 团本战卡手。
  - 主角新增 **5 节物理飘动披风**、起跳/落地挤压拉伸、二段跳喷射光环与带护目镜残影。
- **程序化 WebGL2 兼容 2D Shader 与爆炸感反馈**：
  - 新增 `shaders/combat_entity.gdshader`（受击闪白、破防金色电弧、三色读条能量脉冲）与 `shaders/telegraph_scan.gdshader`（随倒计时加速的斜向危险预警扫描线）。
  - **连断音阶递升 + 压哨特写缩放 + 屏边晕影闪光 + Boss 击杀 0.42s 终结慢动作**：连续打断自动累积 `连断 xN` 音高递升与徽章，压哨打断与主 Boss 击杀触发镜头微缩放、晶振和弦与屏边闪光。
- **网页端与手柄无缝适配**：
  - 内置 236 KB 思源黑体精简中文字库（`assets/fonts/spellbreaker_ui.otf`），自动识别键鼠 ↔ 手柄实时切换 HUD 键位图标，支持 `F11` / 按钮一键全屏与网页首次交互音效激活提示。
- **完整团本内容与发行基建（v0.1–v0.8）**：
  - 6 场 `.tres` 数据驱动试炼（精英、艾尔德、瓦尔克、拉格、双子索尔与露娜、全 5 战 Boss Rush）+ 3 步实操新手教学（`[T]`）+ 永生三色木桩房（`[0]`）。
  - 普通 / 英雄 / 史诗 3 档难度（全 4 Boss 史诗专属变体）、3 流派构筑、Okabe-Ito 色盲配色、SFX/BGM 独立静音持久化、多平台 `export_presets.cfg` 与 GitHub Actions 自动测试部署。

## 操作说明

| 功能 | 键盘 / 鼠标 | 手柄 |
| :--- | :--- | :--- |
| 移动 / 瞄准方向 | `A / D / W / S` 或方向键（`F` 切 360° 鼠标瞄准） | 左摇杆 / 十字键 |
| 跳跃 / 下穿平台 | `Space`（`S + Space` 下穿平台） | `A` |
| 主武器射击 | `J` 或 鼠标左键 | `X` 或 `RT` |
| 冲锋（2–3 层充能） | `Shift` 或 `K` | `B` 或 `RB` |
| 打断踢（断青金条） | `L` 或 鼠标右键 | `Y` 或 `LB` |
| 读条击晕波（断紫条） | `U` 或 `Q` | `LT` |
| 暂停 / 无障碍设置 / 全屏 | `Esc` / `F11` | — |
| 新手教学 / 训练房 / 试炼 | `T`，`0`，`1`–`6` | — |
| 难度 / 流派 / 瞄准 / BGM 静音 / 重开 | `Tab`，`B`，`F`，`M`，`R` | `Start` 重开 |

## 运行 Headless 自动化测试（Godot 4.4）

```bash
# 试炼场冒烟测试（16 项断言：物理层、精英战、艾尔德转场与破防）
godot --headless --path . res://tests/smoke_test.tscn

# 全套机制与 v0.9 单元/集成测试（23 组测试：含 0.14s 输入缓冲、Shader 加载、连断音阶/慢动作、3 步教学、色盲配色与全 Boss 史诗变体）
godot --headless --path . res://tests/unit_tests.tscn
```

## 目录结构
- `.github/workflows/` — Godot 4.4.1 Headless 测试与 GitHub Pages / 三平台自动构建发布工作流
- `assets/fonts/` — 精简版思源黑体 Web 中文字库（`spellbreaker_ui.otf`）
- `shaders/` — WebGL2 兼容 2D Shader（`combat_entity.gdshader`、`telegraph_scan.gdshader`）
- `export_presets.cfg` — Web (HTML5) / Windows / Linux 多平台导出预设
- `data/encounters/` — 6 份 `.tres` 数据驱动试炼配置（`EncounterConfig`）
- `docs/` — 策划文档（`GDD_v0.2.md`、`GDD_v0.1.md`）
- `scenes/main/` — `main_menu.tscn`（3×2 试炼大厅 + 新手教学与全屏入口）、`arena.tscn`（战斗/教学/训练竞技场）
- `scripts/core/` — 事件总线、顿帧/慢动作/震屏/缩放/连断、SFX/BGM 合成器、`CombatVfx`、`CombatStats`、`DifficultyConfig`、`TalentBuild`、`SaveManager`
- `scripts/resources/` — `SpellData`（含 Okabe-Ito 色盲高对比色板）、`EncounterConfig`
- `scripts/components/` — 可复用战斗组件（Health / Stagger / CastBar / StatusEffect / ChargeAbility / Hitbox / Hurtbox）
- `scripts/mechanics/` — 团本机制与教学组件（`SoakTower`、`ArenaPillar`、`TetherLink`、`TutorialController`）
- `scripts/player/` — 主角控制器（0.14s 缓冲、飘动披风、8向/360°瞄准、多层充能、3流派与震动）
- `scripts/bosses/` — 训练木桩、巡逻兵、艾尔德、瓦尔克、拉格、双子索尔与露娜、虚空魔典、祈祷祭司、自爆火灵
- `scripts/ui/` — 试炼大厅 `MainMenuController`、暂停与无障碍设置面板 `PauseOverlay`、世界空间与顶部镜像三色读条、`CombatHUD`（屏边闪光 + 键鼠/手柄自动切换）
- `tests/` — Headless 冒烟测试与单元/集成测试套件（共 39 项通过）
