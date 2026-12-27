# Project Spellbreaker（《断法者》v2.2.0 — Official Release）

> **在线浏览器直接试玩（GitHub Pages）**：https://sung1011.github.io/spellbreaker_godot/
>
> **发行包下载（Web / Windows / Linux）**：https://github.com/sung1011/spellbreaker_godot/releases
>
> 文档：[docs/OPTIMIZATION_LOG.md](docs/OPTIMIZATION_LOG.md)（v2.2 量化优化日志） | [docs/GDD_v0.2.md](docs/GDD_v0.2.md)（融合定稿）

一款使用 **Godot 4.4 (GDScript)** 开发的 2D 横版跑轰团本动作游戏：融合《洛克人 X》高速跑轰手感与《魔兽世界》团本战斗机制（5 幕横版卷轴战役 + 5 大差异化 Boss + 全 6 战终极连战、Blender 3D 特效序列帧与 28 张切线法线贴图实时 2D 光照、大秘境每日/自定义词缀、WarcraftLogs 风格死亡复盘、2 槽 `.tres` 圣物构筑、全键位自定义改键、极限闪避、过载穿透重炮、单挑 Boss `P2/P3` 阶段练习直跳），并**彻底取消“接触掉血”**。

## v2.2.0 核心升级与特性
- **严格自动化质检门禁（`tools/run_strict_tests.sh`）**：
  - CI 与本地强制执行 **100% 中文字库缺字扫描（`tools/check_font_coverage.py`）** + **零容忍 `SCRIPT ERROR` / `Parse Error` 门禁** + **65 项全套 Headless 测试（Smoke 16 + Unit/Integration 32 + Balance Audit 17）**。
- **Headless 战斗数值平衡仿真与精调（`tests/balance_audit.tscn`）**：
  - 3 流派单体输出差距收敛至 **1.17x**（断法强双目标清场、炮台强持续枪伤、冰控强破防削韧）；碎韧圣印升级为击晕波削韧 `+85%` 且伤害 `+45%`；彻底消除史诗难度双子 P2 紫条击晕 CD 死锁与奇点 P1/P3 青金踢断 CD 死锁；5 位 Boss 血量校准至 18s–48s 爽快 TTK 区间。
- **单挑 Boss `P2/P3` 阶段直跳练习（`[P]` 或暂停菜单）**：
  - 支持在任意单挑 Boss 战中一键直跳 P2 / P3 练习高难转场机制，自动回满玩家状态并开启「不计正式纪录」保护标记。
- **音画与可读性精修**：
  - 升级 5 位 Boss 差异化转场横幅与主题闪光；完善 DBM 易爆球警报与屏幕空间方向威胁箭头；新增 BGM 关键时刻侧链闪避（断法 / 转场 / 击杀）与 SFX 复音动态压限防削波；修复主界面鼠标单击响应与全界面 100% 中文字形覆盖。
- **完整团本、战役与商业化表现基建（v0.1–v2.1）**：
  - 5 幕 3200px 横版卷轴战役 + 治疗圣坛 + Boss 雾门 + 2.5D 视差前景 + 6 首 Boss 专属哥特主题 BGM + 21 种程序化 Foley 音效 + 5 大 Boss 史诗专属变体 + 3 步实操教学（`[T]`）+ 免疫死亡训练房（`[0]`）。

## 操作说明

| 功能 | 键盘 / 鼠标（可在 `Esc` 自由改键） | 手柄 |
| :--- | :--- | :--- |
| 移动 / 瞄准方向 | `A / D / W / S` 或方向键（`F` 切 360° 鼠标瞄准） | 左摇杆 / 十字键 |
| 跳跃 / 下穿平台 | `Space`（`S + Space` 下穿平台） | `A` |
| 主武器射击 / 穿透重炮 | `J` 或 鼠标左键（7 连射/断法/极限闪避自动装填） | `X` 或 `RT` |
| 冲锋 / 极限闪避 | `Shift` 或 `K`（2–3 层充能） | `B` 或 `RB` |
| 打断踢（断青金条） | `L` 或 鼠标右键 | `Y` 或 `LB` |
| 读条击晕波（断紫条） | `U` 或 `Q` | `LT` |
| 阶段练习直跳 P2 / P3 | `P` 或 `Esc` 暂停菜单（单挑 Boss 战） | — |
| 暂停 / 改键 / 帮助 / 全屏 | `Esc` / `H` / `F11` | — |
| 大厅选关 / 圣物 / 词缀 / 教学 / 木桩 | `1`–`7`，`Q / E`，`V`，`T`，`0` | — |
| 难度 / 流派 / 瞄准 / BGM 静音 / 重开 | `Tab`，`B`，`F`，`M`，`R` | `Start` 重开 |

## 运行全套严格质检门禁（Godot 4.4）

```bash
# 一键运行：100% 中文字库覆盖扫描 + Import + 冒烟测试(16) + 单元集成测试(32) + 数值平衡审计(17) + 零 SCRIPT ERROR 门禁
bash tools/run_strict_tests.sh

# 新增界面中文文案后重编 Web 精简字库
/usr/bin/python3 tools/rebuild_font.py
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
