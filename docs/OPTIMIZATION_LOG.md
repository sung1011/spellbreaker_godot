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
