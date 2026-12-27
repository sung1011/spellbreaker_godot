# Project Spellbreaker — 持续优化日志 (Optimization Log)

本日志按里程碑记录 `sung1011/spellbreaker_godot` 在质检基建、Web 真机巡检、数值平衡仿真与手感/可读性精修各轮次中的**量化改动与验证结果**（基于 `v2.1` 主干持续迭代至 `v2.2.0`）。

---

## Round 1 — 质检基建门禁 + Web 真机实测缺陷修复（Milestone 1 & 2）

### 1.1 自动化质检基建（100% 缺字扫描 + 零容忍 SCRIPT ERROR 门禁）
- 新增 [`tools/rebuild_font.py`](../tools/rebuild_font.py)：基于 `NotoSansCJKsc-Bold` 扫描 `scripts/**/*.gd`、`scenes/**/*.tscn`、`data/**/*.tres` 与 `project.godot`，自动重建精简 Web 中文字库 `assets/fonts/spellbreaker_ui.otf`。
- 新增 [`tools/check_font_coverage.py`](../tools/check_font_coverage.py)：纯 Python 零外部依赖 OpenType `cmap`（Format 4 / 12）校验器，强制断言 100% 字符覆盖，缺 1 字即失败。
- 新增 [`tools/run_strict_tests.sh`](../tools/run_strict_tests.sh)：串联字库覆盖门禁、`godot --import`、`smoke_test.tscn`、`unit_tests.tscn`（以及后续 `balance_audit.tscn`），对任意 `SCRIPT ERROR:`、`Parse Error:`、`Compile Error:`、`ASSERTION FAILED:` 或 `[FAIL]` 零容忍阻断。
- 已接入全部 3 条 GitHub Actions 流水线：[`.github/workflows/godot-tests.yml`](../.github/workflows/godot-tests.yml)、[`.github/workflows/deploy-playable.yml`](../.github/workflows/deploy-playable.yml)、[`.github/workflows/release.yml`](../.github/workflows/release.yml)。

### 1.2 Web (HTML5) 真机浏览器巡检发现与修复
对 GitHub Pages 现网（`v2.1`）执行真机无头浏览器巡检与截图审查，确认 0 条 JS/WASM/WebGL 控制台报错与 0 个网络请求失败，并定位修复以下 **4 项高优先视觉与交互缺陷**：

| 编号 | 缺陷现象（实测截图确认） | 根因定位 | 修复方案与量化结果 |
| :--- | :--- | :--- | :--- |
| **BUG-01 (严重)** | 标题页、战役地图、试炼大厅、军械库、HUD 与 Boss 3 出现大量汉字方框豆腐块 (`□□□`) | `v1.1 → v2.1` 新增 133 个界面汉字但未重编 `spellbreaker_ui.otf` | 重建字库并加入 CI 门禁：**缺失字形 133 → 0**（736/736 100% 覆盖） |
| **BUG-02 (高)** | 主界面按钮与顶部导航栏鼠标悬停高亮正常，但单次左键点击无法触发跳转 | `MainMenuController` 继承 `Control`，左键事件被控件消费未传至 `_unhandled_input()` | 将鼠标左键逻辑迁至 `scripts/ui/main_menu.gd` 的 `_gui_input(event)` 并使用 `get_local_mouse_position()` + `accept_event()` |
| **BUG-03 (中)** | 1) DBM 警报条截断产生悬空左括号 `◆ 青金木桩 ( (青金踢断)`；2) 玩家周身方向威胁箭头在 3200px 卷轴战役地图偏移 | 1) `display_name.left(6)` 粗暴截断；2) `CanvasLayer` 直接使用 `_player.global_position` 世界坐标 | 新增 `_short_enemy_name()` 清理括号并规范截断；通过 `get_viewport().get_canvas_transform()` 转换为屏幕坐标并做视口边界钳制 |
| **BUG-04 (低)** | 1) 新手教学 Step 1 文案称「绿色目标区」但框体偏青色，Step 4 文案仍写 `1-6`；2) 训练房木桩底部标签紧贴冲锋槽且缺少常驻快捷栏提示 | 视觉配色/版本文案滞后于 `v2.1` | 1) Step 1 改高饱和翡翠绿 `Color(0.16, 0.96, 0.40)`，文案更新为 `1-7`；2) 木桩标签下移至 `half.y + 24.0`，训练房底部新增常驻快捷键提示条 |

### 1.3 Round 1 门禁验收结果
- `check_font_coverage.py`：**736 / 736 (100.0%)**
- `smoke_test.tscn`：**16 / 16 PASS**
- `unit_tests.tscn`：**31 / 31 PASS**
- `SCRIPT ERROR` / `Parse Error`：**0**

---

## Round 2 — Headless 战斗数值平衡仿真与调优（Milestone 3）

### 2.1 自动化数值仿真套件
- 新增 [`tests/balance_audit.tscn`](../tests/balance_audit.tscn) + [`tests/balance_audit.gd`](../tests/balance_audit.gd)，已接入 [`tools/run_strict_tests.sh`](../tools/run_strict_tests.sh) 与全部 GitHub Actions CI 流水线（每次提交强制运行）。
- 覆盖四大维度：**3 流派 × 6 圣物 DPS/削韧矩阵（18 组合）**、**5 Boss × 3 难度 TTK 与血量递增曲线**、**史诗难度读条节奏与踢断/击晕 CD 死锁审计**、**大秘境 4 词缀公平性与防秒杀校验**。

### 2.2 仿真暴露并修复的 4 项数值/机制失衡

| 维度 | 调优前实测问题 | 调优改动 | 调优后量化验收 |
| :--- | :--- | :--- | :--- |
| **3 流派 DPS 差距** | 奥术炮台流 `0.80` 射速 × `1.20` 弹伤 = `1.50x` 主武输出，领先断法/冰控约 **+38%～+40%** | 炮台 `shoot_interval_mult: 0.80 → 0.90`（保留 +20% 弹伤与 85% 移读）；断法新增踢断伤 `+35%`、连锁闪电 `30→48` 伤/`20` 削韧；冰控震荡波伤 `+45%` | 断法 **117.4 ST / 129.5 双目标** · 炮台 **128.8 ST** · 冰控 **110.5 ST / 35.8 削韧/秒**；三流派单体极差收敛至 **1.17x**（职责边界清晰） |
| **6 圣物收益平衡** | `03_breaker_seal`（碎韧圣印）仅给单技能 `+45%` 削韧，实战综合 DPS 收益仅 **+1.0%**，远逊其余进攻圣物（+7%～+12%） | `RelicData` 扩展向后兼容字段 `shockwave_damage_mult`；碎韧圣印调整为**击晕波削韧 +85% 且伤害 +45%** | 4 进攻圣物全面均衡：碎韧圣印 **+6.5%**（冰控 +10.0%）、时序回流 **+7.1%**、残影爆破 **+8.0%**、高压核心 **+12.3%**；2 续航圣物（虹吸 +12 HP / 守护 +10 HP）均可稳健对抗重伤流血（1.25 HP/s） |
| **Boss 读条 CD 死锁** | 1) Boss 5 奇点 P1/P3 连续两次青金《奇点裁决》，史诗下最小间隔仅 **2.28s < 4.0s 踢断 CD**；2) Boss 4 双子 P2 露娜连续两次紫条，间隔 **3.44s < 7.0s 击晕 CD** | 重排奇点 P1/P3 与双子 P2 技能循环并补全奇点 `_on_interrupted_penalty`（1.55s 喘息） | 史诗全 5 Boss 全部阶段 **0 死锁**：最小青金读条窗口 **1.28s**（≥1.05s）、最小连续踢断间隔 **6.89s**（≥4.0s）、最小连续击晕间隔 **7.42s**（≥7.0s） |
| **5 Boss 血量 & TTK** | `v1.2` 引入过载穿透重炮后玩家有效输出提升 ~28%，旧血量（680–1100）在普通难度仅 ~9–13s 即击杀，阶段机制来不及展开 | 校准 5 Boss 基础血量：`1050 / 1150 / 1280 / 1480 / 1750`；奇点 P3 软狂暴计时校准为 `26s(史诗)/30s(普通-英雄)` | 按 58 DPS 实战均值，普通 **18.1s–30.2s**、英雄 **23.5s–39.2s**、史诗 **29.0s–48.3s**；史诗+残暴奇点 P3（1050 HP → 18.1s）可在 26s 狂暴前稳健斩杀 |

---

## Round 3 — 团本可读性、阶段练习直跳与音画混音精修（Milestone 4 / v2.2.0）

### 3.1 单挑 Boss `P2 / P3` 阶段练习直跳
- 在 [`scripts/main/arena_controller.gd`](../scripts/main/arena_controller.gd) 新增 `practice_jump_phase()`（快捷键 **`[P]`**），并在 [`scripts/ui/pause_overlay.gd`](../scripts/ui/pause_overlay.gd) 新增第 3 项 **`阶段练习：直跳 P2 / P3`**（12 行面板布局重排，完整适配 720p 零裁切）。
- 支持 2 阶段 Boss（虚空 / 拉格 / 双子：`P1 → P2`）与 3 阶段 Boss（瓦尔克 / 奇点：`P1 → P2 → P3`），跳转时自动回满玩家血量、冲锋层数与踢断/击晕 CD。
- 自动激活 `CombatStats.practice_phase_jump_used` 保护标记：HUD 右上角展示 `★ 阶段练习模式（不计纪录）` 徽章，通关后**跳过覆写 `SaveManager` 正式速通/无伤/评级存档**。

### 3.2 5 位 Boss 差异化转场视觉演出与危险方向提示
- 升级 `ArenaController._on_arena_phase_changed()`：为全部 5 位 Boss 配置专属 P2 / P3 主题横幅标题、战术提示副标、专属色相全屏微闪与光柱爆发（虚空紫 / 熔岩橙 / 圣殿金与绯红 / 日月紫金 / 奇点青与坍缩红）。
- 升级 `CombatHUD` DBM 实时追踪与周身屏幕空间威胁箭头：对大秘境 `ExplosiveOrb`（易爆火球）单独高亮琥珀金 `快踢/点爆!` 预警并附加方向指引。

### 3.3 SFX / BGM 混音层级与动态压限
- [`scripts/core/bgm_synth.gd`](../scripts/core/bgm_synth.gd) 新增 `duck(amount_db, duration)` 侧链闪避（平滑释放回 `BASE_VOLUME_DB`），在成功断法（-5.5 dB）、压哨断法（-7.5 dB）、Boss 转阶段（-6.5 dB）与击杀通关（-8.0 dB）瞬间自动压低 BGM，令关键提示音清晰穿透。
- [`scripts/core/sfx_synth.gd`](../scripts/core/sfx_synth.gd) 新增 `get_headroom_trim_db()` 动态复音压限（同时发声 >2 轨时每轨平滑衰减 -1.6 dB，上限 -6.0 dB），杜绝 WebAudio 高密连射+连锁闪电+震荡波叠加削波爆音。

### 3.4 最终全量门禁验收（v2.2.0）
- `check_font_coverage.py`：**100% 覆盖（0 缺字）**
- `smoke_test.tscn`：**16 / 16 PASS**
- `unit_tests.tscn`：**32 / 32 PASS**（新增 `v2.2` 阶段直跳、纪录防作弊、BGM 闪避、SFX 压限、DBM 净名与主菜单单击测试）
- `balance_audit.tscn`：**17 / 17 PASS**
- `SCRIPT ERROR` / `Parse Error`：**0**
