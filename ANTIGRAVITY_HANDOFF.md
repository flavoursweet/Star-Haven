# Antigravity → Codex 交接更新 · 第四版优化版

2026-12-16 ｜ 本地工程 `D:\洛克王国\Windbell02` ｜ 分支 `main` ｜ 提交命名：`第四版优化版`（接续 `8a41fdb 第四版优化`）

请从本次 `第四版优化版` 提交接手后续开发（可用 `git log -1 --oneline --grep=第四版优化版` 与 `git diff --stat 8a41fdb HEAD` 查看完整变更）。原 Codex 6A–6D 及更早交接记录保留在下方。

## 一、本轮新增与改动汇总

1. **主角专属星灵「王奇奇」（`kind = 0`）与城镇绿色豆芽团迁号（`14`）**
   - `tools/make_pets.py`、`tools/town_lod.py`、`tools/visitor_portraits.gd`、`assets/models/pets/pet_0.glb` / `pet_0_far.glb`、`assets/portraits/spirit_0.png`：主角专属星灵正式实装为 **「王奇奇」**（参考迪莫造型的白/蓝/金星光小猫，光系 `light`）。
   - 原城镇草坪野生绿色豆芽团模型迁移为 `assets/models/pets/pet_14.glb` / `pet_14_far.glb`（配套 `.import`），与主角专属 `0` 分离。
   - `core/battle_data.gd`、`core/battle_engine.gd`、`world/battle_stage.gd`、`tools/test_growth5.gd`：新增 `light` 属性、`王奇奇` 数值与专属技能 **`星喵光弹`**（`bud`，威力 `150` · 吸血 · 特效 `starlight_meow`），保留旧存档兼容与初始锁定。

2. **新角色「小剑」与专属星灵「剑羽狼」（`kind = 15`）**
   - `tools/make_npcs.py`、`assets/models/npcs/npc_4.glb`：新增剑羽少侠 **小剑** 模型并放置于风铃小镇广场东侧（头顶悬浮牌与交互触发）。
   - `tools/make_extra_pets.py`、`tools/town_lod.py`、`tools/visitor_portraits.gd`、`assets/models/pets/pet_15.glb` / `pet_15_far.glb`、`assets/portraits/spirit_15.png`：新增专属星灵 **「剑羽狼」**（`kind = 15`，剑系 `blade`，Lv.10）。
   - `core/battle_data.gd`、`core/battle_engine.gd`、`world/battle_stage.gd`、`town.gd`、`festival.gd`、`island.gd`：配置被动「剑心澄明」与专属技能 **`苍羽剑舞`**（`sword_plume`，威力 `165` · 破防 · 特效 `sword_feather_slash`），支持在城镇与小剑对话切磋（`preview_duel(15)`）。

3. **自由探索改造（去导览 / 去自动寻路 / 纯图标背包）**
   - `ui.gd`、`ui/town_pages.gd`、`island.gd`：移除「小镇导览」与左上角「主线」条，取消 NPC 对话中的目的地自动寻路引导按钮（保留自由探索对话提示），清理旧导览与主线入口。
   - `ui/town_pages.gd`：「旅行背包 → 随身行囊」改为基于 `ui/item_icons.gd` 的可视化道具图标网格展示（药水、星灵球、经验果、技能书、体验券），点击图标查看用途说明或直接使用经验果/技能书。

4. **HUD 布局调整与「星灵仓库 / 星灵图鉴」重构**
   - **HUD 按钮互换**：`ui/town_pages.gd` 将「旅行背包」移至右上角 `(995, 25)` 紧邻「星灵仓库」；`ui.gd` 将右上按钮更名为「星灵仓库」，将 `mute`（「音效 开/关」）移至左上角「风铃小镇」信息框下方 `(26, 130)`。
   - **「星灵仓库」默认视图**（`ui.gd` `collection(0)`、`ui/training.gd`）：点击「星灵仓库」默认直接展示已拥有的个体星灵（出战队伍优先，其次仓库，6 只/页支持翻页），用大号 **`Lv.%d`** 徽章突出等级，附带「首发 / 出战 / 仓库」状态与「管理详情」入口；`ui/training.gd` 列表标题同步统一为「星灵仓库」。
   - **统一极简「星灵图鉴」**（`ui.gd` `collection(1)` 与 `codex_detail(pid)`）：取消「风铃初始 / 群岛生态 / 专属搭档」分区标签，所有星灵（`BattleDataRef.ROSTER_IDS` 共 11 只）以统一星灵姿态在 4×3 网格内仅展示**图片 + 名字**；未捕获星灵使用 CanvasItem 灰度着色器渲染为**黑白**；点击任意卡片进入详情弹窗查看属性、特性、代表技能与「试演切磋」。

## 二、已验证结果（提交前最新实测）

- **自动化回归测试（最后一次代码修改后全部通过，0 失败）**：
  - `res://tools/test_world5.gd`：`CHECKS 269 FAILED 0`
  - `res://tools/test_town_life.gd`：`TOWN_LIFE 37 FAILED 0`
  - `res://tools/test_regions.gd`：`REGIONS 77 FAILED 0`
  - `res://tools/test_growth5.gd`：`GROWTH 193 FAILED 0`
  - `res://tools/test_story6.gd`：`STORY 32 FAILED 0`
- **OpenGL 3.3 桌面实机渲染与 UI 验证**：
  - 验证 HUD 位置互换、星灵仓库等级徽章、统一星灵图鉴（未捕获黑白 + 点击详情），确认无报错与遮挡；桌面主窗口启动并正常退出（退出码 `0`）。

## 三、Codex 接手注意

- `core/battle_data.gd` 中的 `ROSTER_IDS = [0, 1, 2, 3, 8, 9, 10, 11, 12, 13, 15]` 已含王奇奇（`0`）与剑羽狼（`15`），`14` 保留给城镇草坪豆芽团占位模型，新增星灵请继续避开 `0..15` 已用编号。
- 原 6E–6H 后续剧情、正式数值平衡、Web 导出与手机真机触控适配尚未开始；如需调整 `ui.gd` 中图鉴/仓库调用契约，注意保持 `game.book()` / `game.close_book()` 与 `game.training.roster()` 的兼容（`test_world5.gd` 与 `test_growth5.gd` 依赖）。

---

# Codex → Antigravity 交接更新 · 第四版优化（6A–6D）

本轮提交名为「第四版优化」，在 main 的 c106db7 第五版之后。请用 `git log -1 --oneline --grep=第四版优化` 定位，勿回退到 fabf9af。详情见 [第六阶段记录](docs/phase6.md)。

**并行开发注意**　当前本地另有王奇奇、豆芽团 ID 14、模型、头像、动画和战斗特效的未提交改动。本次仅提交 Codex 的 6A–6D 与界面优化。三个共同编辑的文件 core/battle_data.gd、town.gd 和 ui.gd 已逐段拆分。接手前检查 `git status --short` 和 `git diff`，保留现有工作。当前进度停在 6D，6E–6H 尚未开始。

- **6A**　战斗经验乘 1.65，调低 3、5 级敌人强度，胜利或捕获给 3–8 金币。战后全队满血，战败不扣钱，图鉴试演不发奖励。
- **6B–6D**　固定女主，居民分支对话和角色立绘。诊所改为药店老板，门外仍是小奇。左上主线按钮自动寻路。小敏委托、桃桃兔、领工钱、小莹送货、镇东彩票店、交收条均已接通。主线无需购票。任务和彩票数据存于 friends.cfg 的 story6 节，旧档保留已有进度并从小敏开始。
- **最新界面约定**　固定服务放在人物立绘上方。领奖时使用可点击的图标与数量，点图标看用途。core/story6.gd 的 REWARDS 同时驱动结算与展示。ui/item_icons.gd 统一绘制经验果、星灵球、两类药水、技能书、金币、经验、体验券，商店、背包和战斗栏共用。入口见 ui/town_pages.gd 和 ui/training.gd。
- **验证范围**　6A–6D 五组测试 594 项通过，图标与服务布局更新后重跑剧情、成长和小镇 248 项通过。桌面 OpenGL 截图脚本 tools/preview6.gd 已跑通。以上为开发工作区记录，未做新版 Web 导出和手机实测。

---

# Codex → Antigravity 交接更新 · 第五版（5A–5F）

2026-12-16 · D:\洛克王国\Windbell02 · main · c106db7 第五版

本次从 fabf9af 第四版升级，提交涉及 33 个文件。接手前运行 `git status --short --branch` 和 `git diff --stat fabf9af c106db7`。本交接文档是工作区更新，第四版及更早记录保留在下方。冲突处以第五版代码和本节为准。

[玩法与数值模拟](docs/phase5/README.md) · [试玩路线](玩法说明.txt) · [战斗](docs/phase5/battle.png) · [捕获](docs/phase5/result.png) · [队伍](docs/phase5/team.png) · [技能](docs/phase5/detail.png) · [商店](docs/phase5/shop.png)

## 版本变化

- 5A 数值与模拟。core/battle_data.gd 管理种族、被动、技能和成长曲线。一级到十六级累计 880 经验，十六级后继续成长。取消属性克制，属性仍用于演出。只有实际参战个体得经验。
- 5B 个体与存档。core/growth.gd 的 pets 按 uid 存个体，team 最多三个 uid，首位为首发。kind 是物种编号，friends 是历史图鉴，不能用来推断持有数量或野生可见性。旧档首次覆盖前保留 user://friends_before_growth.cfg。保留 StarlingIsles30 用户目录、访客 4–7 和已收服物种。
- 5C 战斗。core/battle_engine.gd 通过 begin、execute_turn、switch_to 和 item_turn 推进。普攻与防守占指令 0、1，另有四格技能。保留五星能，无 PP。主动换宠每回合一次，原星灵支付两能，不占行动，倒下后免费。敌方行动预告锁定，换宠重新估伤。island.gd 负责结算与存档，world/battle_stage.gd 负责演出。图鉴试演无消耗、无捕获和收益。
- 5D 培养。三档品质垃圾、普通、金色固定，生成概率 50%、40%、10%。在 2、5、8、11、14 级判定领悟，连续失败两次后保底。技能永久保存，支持换装、补习及兼容技能书。ui/training.gd 管理队伍、仓库和服务。
- 5E 捕获。打赢不再自动收服。野外用球后成功才揭晓品质，等级随机降低，补算领悟。获胜或收服后 20 秒刷新，允许同种多只。沿用九个野生点位，8–13 暂无远景轻模。
- 5F 经济。小敏卖球、药水、经验果、技能书；小莹负责补习和送研；小翔提供可重复跑腿；小奇负责收费治疗与救济。战后保留生命，两种药水每场合计限三次。全队倒下扣费后回诊所。

## 验收与接续

Godot 4.8 GL Compatibility。tools 下 test_world5、test_town_life、test_regions、test_growth5 分别通过 269、37、77、179 项，共 562 项。旧版外部 check.gd 的自动收服断言已过时，本版使用 test_world5.gd。sim5.gd 模拟了 900 场战斗及 10000 次捕获后的生成。preview5.gd 使用隔离测试档，需设置 WINDBELL_QA_DIR。

已导出 D:\洛克王国\Windbell02_web，验证桌面 OpenGL 演出及网页资源 HTTP 响应。第五版尚未验证 iPhone 真机帧率与触控。局域网地址随网络变化，浏览器存档按站点隔离。

待用户确认后再启动 5G。当前金色豆芽团与「风铃初绽」临时代替主角专属星灵，接入新模型时需兼容已有个体、锁定和技能记录。5H 为四位 NPC 市井挣钱剧情与对话 CG，5I 为首领和整章平衡。保留第四版音乐、战斗演出、点击移动、键盘和触屏摇杆。下载额外软件或大型资源须先征得用户同意。

---

# Antigravity → Codex 交接更新 · 第四版

2026-12-16 ｜ 本地工程 `D:\洛克王国\Windbell02` ｜ 当前基线 `fabf9af 第四版`（分支 `main`） ｜ 上一版 `48ab608 简化版`

请从 `fabf9af` 接手开发；本次同步已提交全部 `52` 个版本文件至 `fabf9af`，仅本文档处于本地最新编辑状态。查看本版完整差异可用 `git diff --stat 48ab608 fabf9af`。

## 一、第四版新增与重构内容

1. **音频系统与战斗开场/结算演出**
   - 新增 `core/bgm_manager.gd`，接入小镇无缝循环 BGM（`assets/audio/windbell_village_bgm.wav`）与战斗 BGM（`assets/audio/windbell_battle_bgm.wav`）。
   - `world/battle_stage.gd` 与 `island.gd` 新增主角抛背包召唤星灵开场（`play_intro_summon()` / `_play_duel_intro()`）及胜负结算演出（`play_victory_pose()` / `play_defeat_pose()`）。
   - 修复 `world/battle_stage.gd` `play_intro_summon()` 与 `play_victory_pose()` 中误用 `.chain().set_parallel(true)` 导致己方星灵落地后仍停在半空的问题，改为顺序 `.parallel()` 链式补间，己方稳定落回 `FIGHTER_LOCAL = Vector3(-4.6, 0.08, 0.2)`。

2. **4 位独立形象 NPC 与货币/悬浮交互重构**
   - `tools/make_npcs.py` 生成 4 位分体人物模型 `assets/models/npcs/npc_0..3.glb`（小莹女、小奇女、小敏女、小翔男），并在 `festival.gd`（`npc_char()`）、`town.gd`、`world/town_rooms.gd` 统一替换。
   - `core/town_journal.gd`、`world/town_life.gd`、`ui/town_pages.gd`、`ui.gd`、`island.gd` 清理旧版繁琐委托与掉落，顶部世界地图行新增 **金币 / 星币**（默认 `0 / 0`），NPC 与设施统一使用头顶悬浮牌子（`town_signs`）。

3. **6 只不同体型与风格的新星灵（`pet_8`～`pet_13`）及风铃小镇实景投放**
   - **注意 ID 保留段**：`0..3` 为初始星灵，`4..7` 已被 `town_life.gd` `VISITORS` 及 `spirit_4..7.png` 占用，本次新星灵编号为 **`8..13`**。
   - **Blender 模型与 2D 头像**：
     - `tools/make_extra_pets.py` 导出 `assets/models/pets/pet_8..13.glb`。
     - `tools/visitor_portraits.gd` 同步烘焙 `assets/portraits/spirit_8..13.png`。
     - `festival.gd` 在 `pet()` 中加入 `"Trunk"` 骨骼追踪，并在 `animate_pets()` 补充 `8..13` 的长鼻、大耳、锦鲤摆尾/水波环、长颈鹿抬头、灵狐双尾、水母伞盖呼吸缩放与触手摆动动画。
   - **数值与占位技能组**（`core/battle_data.gd` `ROSTER_IDS`、`EXTRA_PETS`、`ENEMIES`）：
     - `8` **咚咚象**（草·大象，`HP 112 / ATK 18 / DEF 20 / SPD 9`）— 特性：森岩厚甲；站位：风车坡草坪 `(-12.5, 0.0, -13.5)`
     - `9` **澜尾鱼**（水·锦鲤+水波环，`HP 84 / ATK 19 / DEF 13 / SPD 21`）— 特性：顺流游姿；站位：睡莲池水面 `(-16.1, 0.24, 9.6)`
     - `10` **星斑鹿**（花·高挑长颈鹿，`HP 92 / ATK 20 / DEF 14 / SPD 17`）— 特性：高瞻花影；站位：花影小园旁广场 `(-4.2, 0.0, 12.6)`
     - `11` **炽岩龟**（火·火山晶石龟，`HP 108 / ATK 17 / DEF 22 / SPD 8`）— 特性：熔核甲壳；站位：东南暖阳路口 `(14.8, 0.0, 13.4)`
     - `12` **琉璃狐**（花·紫粉双尾灵狐，`HP 80 / ATK 22 / DEF 12 / SPD 21`）— 特性：星尾幻影；站位：喷泉北侧广场 `(2.8, 0.0, -5.8)`
     - `13` **铃伞水母**（水·发光水母，`HP 98 / ATK 17 / DEF 16 / SPD 15`）— 特性：潮汐微光；站位：睡莲池水面 `(-19.2, 0.28, 8.2)`
   - **图鉴、徽章、小镇唯一捕获与导览**（`ui.gd`、`ui/town_pages.gd`、`island.gd`）：
     - `ui.gd` 新增 `pet_name(k)`，`badge()` 对 `k >= 4` 使用属性色圆环＋烘焙头像渲染；`collection(tab_idx := 0)` 拆分为 **「风铃初始 (4)」** 与 **「群岛新星灵 (6)」**（3×2 卡片带 **「试演切磋」/「再次切磋」** → `island.gd` `preview_duel(pid)`）。
     - `island.gd` 保留 `wild[1..3]` 与 `ui.tags[0..2]` 向后兼容，新增 `WILD_IDS = [1, 2, 3, 8, 9, 10, 11, 12, 13]`、`wild_map` 与 `ui.pet_tags`；支持所有 9 只城镇星灵唯一收服（`k not in friends` 即隐藏）及池边开战判定（`[9, 13]` 寻路近战判定 `reach_d = 3.35`，`E` 键 `4.2`），`restore()` 允许恢复 `[1, 2, 3, 8, 9, 10, 11, 12, 13]`，`town_guide()` 底部提供全部 9 只寻路按钮。

## 二、已验证结果（均在最终代码编辑后实测通过）

- `CHECKS 269 FAILED 0`（`D:\洛克王国\Windbell02-协作文档\第二版\check.gd`）
- `TOWN_LIFE 37 FAILED 0`（`res://tools/test_town_life.gd`）
- `REGIONS 77 FAILED 0`（`res://tools/test_regions.gd`）
- OpenGL 3.3 实机测试：
  - `QA_EXTRA_PETS 52 FAILED 0`（验证 6 只新星灵回合演算、骨骼驱动、图鉴与双人对战舞台渲染）
  - `QA_TOWN_ALL_PETS 37 FAILED 0`（验证全镇 9 只星灵分布、睡莲池寻路触发战斗与收服唯一消失）
- Windows 桌面实机试玩窗口启动运行并退出（退出码 `0`）。

## 三、Codex 接手开发注意事项

- **占位技能待定稿**：`EXTRA_PETS` 当前 4 个技能均先沿用已有粒子/演出技能 ID（`leaf_tap`、`aqua_pop`、`pom_hop`、`spark_peck` 等），待用户确定正式技能设计与数值后可直接在 `core/battle_data.gd` 调整并扩展 `world/battle_stage.gd` 新特效。
- **远景 LOD 注意**：`pet_8..13` 暂未生成 `_far.glb` 轻模，请勿对 `8..13` 调用 `town.gd` 中的 `register_pet_lod()`。
- **兼容性契约**：不要破坏 `wild[1..3]`、`ui.tags[0..2]` 以及 `check.gd` 第 77–81 行对桃桃兔（`1`）4 回合必胜的测试约束；`GL Compatibility` 下严禁使用 `discard` 或 `instance uniform`。
- **外部资源规则**：如需重新导出 Web 包，请确认目标 `D:\洛克王国\Windbell02_web` 并遵守所有大型下载须先经用户确认且优先放 D 盘的要求。

---

# Codex → Antigravity 交接更新 · 风铃小镇简化版

2026-12-16 ｜ 本地工程 D:\洛克王国\Windbell02 ｜ 当前基线 48ab608 简化版 ｜ 上一版 7550532 第三版

请从当前工作区接手。本文下方是早期交接记录，版本、地图和性能数据以本节及实际代码为准。用 git diff --stat 7550532 48ab608 查看本轮 85 个文件的变更。开始修改前先用 git status --short 核对其他协作者的新增文件。

## 本轮已完成

- town.gd、shaders/lanes.gdshader、island.gd 调整街道、绿植和镜头遮挡。装饰住宅由 21 栋减为 8 栋。保留研究所、诊所、钟楼室内和原有任务、访客、背包、战斗及存档。
- ui.gd 的小镇导览增加追球草坪和花影小园。地点索引 8、9 对应 world/town_life.gd 的互动编号 13、14。world/leisure.gd 负责抛球和观蝶，移动可取消，无消耗。探索点 wb25_07 更新为追球草坪，存档 ID 保持不变。
- island.gd 中 request_teleport、_crossfade、_activate_region 负责切换区域。world/continent_builder.gd 的 load_region 按区替换地标，周围地形分块加载，风铃小镇缓存隐藏。world/exploration_manager.gd 的 update_area 只实例化附近探索物，远处记录的 node 可能为空。室内与战斗通过 set_outside_paused 隐藏外景。
- core/quality_manager.gd 为触屏网页默认低画质，按帧率调节 3D 分辨率。ui/minimap_view.gd 缓存静态底图。远处星灵使用轻量 3D 模型，近处保留分体动作。保持 GL Compatibility、点击移动、PC 键盘及触屏摇杆。
- 重建轻量模型时先用 Blender 运行 tools/town.py 并传入 -- --lite，然后执行 tools/town_lod.py，最后用 Godot --headless --import 导入。原高精度模型仍需保留。

## 验收和后续注意事项

[完整性能对比和七张截图](docs/town4/README.md) · [试玩说明](玩法说明.txt)

- 基础回归 271 项、tools/test_town_life.gd 43 项、tools/test_regions.gd 77 项均通过。桌面 OpenGL 固定低画质入口每帧绘制调用 828 → 272，图元数 557584 → 162082。
- Web 已导出到 D:\洛克王国\Windbell02_web。电脑浏览器已验证进入小镇、导览、寻路及抛球。局域网预览地址 http://192.168.10.13:8088/ 依赖主机地址和服务状态。iPhone 17 Safari 真机帧率、发热与多点触控仍待验证。请优先复测入口、广场、集市和南门。
- 交接时 assets/audio/windbell_village_bgm.wav 及导入元数据已在提交中，assets/audio/windbell_battle_bgm.wav 仍未跟踪，请保留。音乐播放接入不属于本轮已验收功能。
- 本轮未改战斗数值或技能构筑。新增下载仍需先征得用户同意，优先放 D 盘。

---

# 《星灵群岛 · 风铃小镇》Antigravity → Codex 开发交接文档

> **交接日期**：2026-12-16  
> **交接方**：Antigravity  
> **接手方**：Codex  
> **目标工程**：`D:\洛克王国\Windbell02`（分支 `main`，**当前工作区修改已保存但未提交 Git**）

---

## 1. 当前工程版本

### 1.1 工程与工具环境
- **活动工程目录**：`D:\洛克王国\Windbell02`
- **禁止修改的备份/快照目录**：
  - `D:\洛克王国\Windbell30`（旧快捷方式 `风铃小镇 0.3.lnk` 指向此目录）
  - `D:\洛克王国\Windbell25`
  - `D:\洛克王国\Windbell02_v0.2_backup`
- **引擎与工具路径**：
  - Godot 4.8：`D:\洛克王国\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`（精确版本 `4.8.stable.official.6b1d9928d`）
  - Blender 5.3.1：`D:\blender.exe`
  - Godot Web 导出模板（仅解压 Web 模板，已通过目录联接挂载到 Godot 默认目录，不占 C 盘空间）：
    - 实际路径：`D:\洛克王国\export_templates\4.8.stable`（原始压缩包：`D:\洛克王国\export_templates\Godot_v4.8-stable_export_templates.tpz`）
    - 目录联接：`C:\Users\41633\AppData\Roaming\Godot\export_templates\4.8.stable` → `D:\洛克王国\export_templates\4.8.stable`
  - WebGL 2 导出产物目录（工程外，不入 Git）：`D:\洛克王国\Windbell02_web\`（含 `index.html`、`index.wasm`、`index.pck`、`index.js`、`serve.js`）
- **存档路径**：`%APPDATA%\StarlingIsles30\friends.cfg`（`project.godot` 配置 `custom_user_dir_name="StarlingIsles30"`）
- **渲染后端**：`GL Compatibility`（OpenGL 3.3 / WebGL 2，严禁引入 Forward+ 独占特性）

### 1.2 Git 提交记录（分支 `main`）
```text
84fec02 第二版战斗重制   ← 4只Blender原创分体星灵 + 左右对称童话战斗庭院 + 慢节奏逐段演出与打击反馈
d354027 第二版优化       ← 风铃小镇V3细节精修 + 初版战斗数值/4技能体系 + 场景防闪烁根治
ffa5e6d 第二版           ← Codex 此前提交的基准版本
516dd8f 第一版           ← 初始大世界骨架版本
```

### 1.3 尚未提交的修改（位于 `84fec02` 之上，按要求暂不提交）
**已修改（Modified）**：
- `island.gd`：新增 `WASD`/方向键 + `Shift` 加速 + 沿墙滑行移动、走近自动拾取与 `E/F/Space` 快捷交互；抬高默认舒适俯角至 `pitch=0.36, zoom=11.4`；扩展野生星灵头标可见距离 `10m → 22m`；接入 `ui.joystick` 触控事件与 Web 端实时 FPS 刷新。
- `town.gd`：风铃小镇减密优化（精简挡视野的内街树 `17 → 10`、外圈密树墙 `46 → 26`、主干道遮挡路灯 `8 → 6` 与冗余花箱）。
- `ui.gd`：接入 `res://assets/fonts/noto_sc_medium.otf` 开源中文字体（解决 Web/手机端中文空白问题）；接入左下角自适应虚拟摇杆与触控模式任务条自动避让；更新电脑/手机双端操作提示条与 Web FPS 显示。
- `core/quality_manager.gd`：收紧 `Tier.LOW`（`render_scale=0.80, chunk_radius=1, grass_density=0.25, lod_bias=1.8`），并将手机/触屏 Web 默认画质设为 `Tier.LOW`。
- `project.godot`：启用 `textures/vram_compression/import_etc2_astc=true`（WebGL 2 导出强制要求）。

**新增未跟踪（Untracked）**：
- `ui/virtual_joystick.gd`（及 `.gd.uid`）：手机/平板自适应半透明虚拟摇杆（类名 `StarlingJoystick`，避免与 Godot 4.8 原生 `VirtualJoystick` 重名）。
- `assets/fonts/noto_sc_medium.otf`（及 `.import`）：从本机已安装的 SIL OFL 开源字库拷贝的中文字体（8.11 MB）。
- `export_presets.cfg`：单线程 WebGL 2 导出预设（含手机一键全屏横屏脚本、视口防滚动与横屏重算适配）。
- `docs/handoff_screenshots/*.png`：9 张最新实机验证截图（见文末清单）。
- `ANTIGRAVITY_HANDOFF.md`：本交接文档。

---

## 2. 宠物设计

### 2.1 正式内容 vs 临时占位内容区分

| 类别 | 当前状态 | 说明 |
| :--- | :---: | :--- |
| **初始 4 只星灵的 3D 分体模型**（`pet_0..3.glb`） | **正式原型（可继续精细化）** | 已由 Blender 5.3.1 原创分体雕刻建模（独立轮廓 + 光泽动漫眼 + 可动肢/翼/耳/尾），彻底取代旧版代码拼球，城镇与战斗全局生效。 |
| **4 只星灵四维属性、4 主动技能 + 1 专属被动数据框架**（`core/battle_data.gd`） | **正式架构（数值需继续调平）** | 数据驱动结构已定型；但用户实机反馈**野外 2 号（泡泡鲸）与 3 号（铃羽雀）当前数值偏难**，下一阶段需下调难度曲线并配合编队换宠/成长系统。 |
| **主角模型**（`art.gd` `explorer()`） | **临时占位** | 仍为 GDScript 基础球体/圆柱拼接，用户已明确指出整体美术不够精致，后续需用 Blender 重制主角。 |
| **宠物图标徽章**（`ui.gd` `badge()`） | **临时占位** | 仍为 `CanvasItem` 矢量代码简笔画，后续可替换为新模型渲染头像。 |
| **4 只之外的大世界生态星灵** | **尚未制作** | 目前仅 4 只初始星灵（ID `0..3`），大世界其余区域尚未投放新生态宠物。 |

### 2.2 已设计的 4 只星灵详表（Blender 模型 + 动画 + 数值 + 技能构筑）

- **生成脚本**：`tools/make_pets.py`（输出 `assets/models/pets/pet_0.glb` ~ `pet_3.glb`）
- **专属着色器**：`shaders/pet_toon.gdshader`（柔和卡通高光 `diffuse_toon / specular_toon` + 边缘光 + 独立 `hit_flash` 受击白闪 + `aura_glow` 施法/觉醒光晕；**严禁使用 `discard` 或 `instance uniform`**，防止 GL Compatibility 闪屏）
- **程序化分体待机动画**（`festival.gd` `animate_pets()` & `blink()`）：自动驱动 `EyeL/EyeR` 眨眼、耳/芽/鳍/翼/尾/气泡节点实时律动。

| ID | 名称 | 属性 | 模型与分体结构（Blender） | 动态部件 | 四维 (HP/ATK/DEF/SPD) | 专属被动 | 4 个主动技能（0费+1能 / 0费+2能先手 / 2费招牌 / 3费战术终结） |
| :-: | :--- | :-: | :--- | :--- | :---: | :--- | :--- |
| `0` | **豆芽团** | 草 (`grass`) | 10 部件（3256 顶 / 3624 面）：梨形身躯、10 片层叠叶披风、头顶双芽与金花、卷曲藤蔓尾 | `SproutTop` 摇摆、`Tail` 摆动、`ArmL/R` 轻挥、`EyeL/R` 眨眼 | `82 / 16 / 14 / 14` | **光合生机**：回合末未灼烧自动回 4 血 | ① **飞叶轻击** (威20,+1能)<br>② **藤蔓守护** (盾20,反伤8,+2能,先手)<br>③ **萌芽连击** (威24,回14,耗2能)<br>④ **缠绕重压** (威26,破盾`1.65×`,缠绕2回合,耗3能) |
| `1` | **桃桃兔** | 花 (`flower`) | 11 部件（3917 顶 / 4352 面）：收腰兔身、独立圆头、长拱垂耳与星饰、红白颈结、绒球尾 | `EarL/R` 异相摇动、`Tail` 轻颤、`EyeL/R` 眨眼 | `78 / 17 / 13 / 16` | **甜心轻步**：速度高于对手时额外 +4 伤 | ① **绒球连跳** (威19,+1能)<br>② **花瓣圆盾** (盾19,净化1负面,+2能,先手)<br>③ **缤纷花舞** (威22,回15,破防2回合,耗2能)<br>④ **魅影星踢** (威30,对异常增伤`35%`,耗3能) |
| `2` | **泡泡鲸** | 水 (`water`) | 7 部件（2024 顶 / 2288 面）：流线悬浮幼鲸身、展翅胸鳍、月牙尾鳍、头顶漂浮气泡冠 | `FinL/R` 划水、`Tail` 摆尾、`Bubbles` 上浮旋转、`EyeL/R` 眨眼 | `96 / 18 / 16 / 12` | **深海浮泡**：每次获盾额外回 6 血 | ① **水弹冲击** (威19,+1能)<br>② **泡沫壁垒** (盾24,防升2回合,+2能,先手)<br>③ **碧波浪涌** (威26,净化自身,耗2能)<br>④ **深渊潮汐** (威32,降攻2回合,耗3能) |
| `3` | **铃羽雀** | 火 (`fire`) | 9 部件（2616 顶 / 2936 面）：流线雀身、尖喙、三羽焰冠、双侧 5 羽分层火翼、三羽扇尾、金铃胸饰 | `WingL/R` 高频振翅、`Tail` 扇动、`Head` 轻点、`EyeL/R` 眨眼 | `86 / 21 / 12 / 20` | **炽羽燃心**：攻击灼烧目标终伤提升 25% | ① **火花啄击** (威18,灼烧1回合,+1能)<br>② **焰幕振翅** (盾18,攻升2回合,+2能,先手)<br>③ **炽羽强袭** (威27,灼烧2回合,耗2能)<br>④ **星焰陨落** (威32,引爆灼烧+12,耗3能) |

### 2.3 宠物设计思路
- **轮廓一眼辨识**：4 只星灵覆盖“双足萌灵 / 竖耳灵兽 / 悬浮水生 / 展翅飞禽”四种完全不同的剪影，彻底消除同质化。
- **技能槽位肌肉记忆**：所有宠物严格统一 4 槽位功能节奏（1 槽普攻攒能、2 槽高优先度护盾攒 2 能、3 槽 2 费核心续航/功能技、4 槽 3 费高策略终结/破盾技），后续新增宠物沿用此结构即可快速平衡。
- **节点兼容契约**：`festival.gd` 的 `pet(parent, kind)` 保持 `child 0 = 地面阴影`，`child 1 = body 容器`（内嵌 `PetModel`），并把 `pet_kind` / `pet_rig` 存入 metadata，完全兼容既有 `island.gd`、`town.gd` 与 `crown()` 动画。

---

## 3. 战斗系统

### 3.1 核心规则与机制（`core/battle_engine.gd`、`core/battle_data.gd`）
- **1v1 策略回合制**（后续规划扩展至 3~4 宠编队与战中换宠）。
- **星能系统**：`MAX_ENERGY = 5`，开局 `0` 能量；1 槽 `+1`、2 槽 `+2`、3 槽 `-2`、4 槽 `-3`。
- **出手顺序**：先比优先度（所有 `guard` / `charge` 技能优先度 `+1`，普通攻击 `0`），同优先度比 `SPD`，同速我方优先。
- **属性克制循环**：`草 > 水 > 火 > 草`（克制 `1.35×`，抵抗 `0.75×`），`花` 系中性 `1.0×`。
- **伤害公式**（`BattleEngine.estimate_damage()`）：
  ```text
  atk_eff = atk * (1.25 if atk_up) * (0.78 if atk_down)
  def_eff = def * (1.25 if def_up) * (0.75 if def_down)
  bonus   = (debuff_bonus if target_has_debuff else 1.0) * (1.25 if ember_heart and burn else 1.0)
  raw     = power * (atk_eff / (def_eff + 14.0)) * 1.65 * type_mult * bonus * (1.15 if enemy_phase2)
  flat    = +4.0 if (nimble_step and attacker.spd > defender.spd)
  dmg     = max(1, round(raw + flat))
  ```
- **护盾与破盾**：护盾上限 `45`，优先吸收伤害；带 `shield_mult`（如 `bramble_crush` 的 `1.65×`）对护盾造成倍率削减，击碎护盾时溢出比例按原伤害转入生命值并触发 `broke_shield = true` 破盾反馈。
- **6 种状态效果**：`burn`（回合末 -7 HP）、`bind`（回合末 -7 HP）、`atk_up`（+25% 攻）、`def_up`（+25% 防）、`atk_down`（-22% 攻）、`def_down`（-25% 防）。
- **特殊效果**：反伤 `thorns`、净化 `cleanse`、灼烧引爆 `detonate_burn`（消耗灼烧额外 +12 伤）、回合末被动回血 `photosynthesis`（+4 HP）、获盾回血 `deep_bubble`（+6 HP）。

### 3.2 对手 AI 与难度配置（`BattleData.ENEMIES`）
对手按确定性循环脚本 `pattern[turn % pattern.size()]` 行动，并在顶部意图面板提前预告下回合招式、属性、预计伤害与重击预警：
1. **ID 1 桃桃兔（入门切磋 · HP 62）**：轻击 → 旋风重踢（heavy） → 轻击 → 花瓣旋舞（+6 回血）。
2. **ID 2 泡泡鲸（策略进阶 · HP 94）**：水弹 → 泡沫壁垒（24 盾 + 被动回 6） → 高压激流（heavy 26 威） → 潮汐浸润（破防 2 回合）。
3. **ID 3 铃羽雀（高难试炼 · HP 118）**：火花啄击（灼烧） → 蓄焰展翅（攻升 + 12 盾） → 烈焰俯冲（heavy 33 威） → 星羽乱舞（灼烧）；**血量 ≤ 50% 触发二阶段「炽羽觉醒」**（净化自身负面 + 18 盾 + 3 回合攻升 + 1.15× 增伤）。

> **重要平衡已知问题**：用户实机游玩反馈泡泡鲸与铃羽雀对当前单宠无成长无换宠流程**过于困难**；同时 `check.gd` 第 77–81 行断言豆芽团（0）对桃桃兔（1）按 `[0, 1, 2, 0]` 出招必胜，调平数值时请保持桃桃兔 4 回合可胜契约。

### 3.3 慢节奏逐段演出与打击反馈（`island.gd` `_play_turn_beats()` + `world/battle_stage.gd` + `ui.gd`）
- `BattleEngine.execute_turn()` 返回完整 `beats` 数组与每步的 `snap`（中间血量/护盾/状态快照），彻底告别旧版 0.3 秒瞬间结算：
  1. **招式横幅 + 蓄力前摇（0.36s）**：顶部居中弹出属性色边框招式横幅，施法者压低后撤蓄力，脚下魔法阵放大旋转，星尘向体内汇聚，镜头轻推施法者。
  2. **定制 3D 技能特效飞行（0.52 ~ 0.68s）**：按招式跨越 9.2m 中央跑道演出。
  3. **命中瞬间打击反馈（0.50s 呼吸间隔）**：
     - **Hit-Stop 顿帧**：普通 62ms / 重击·克制·破盾 95ms；
     - **Hit-Flash 纯白/暖金/冰蓝受击闪光**：独立克隆的 `pet_toon.gdshader` 材质脉冲；
     - **弹性击退 + 挤压变形 + 后仰**：目标向后弹飞 `0.82~1.32m` 并弹性复位；
     - **3D 冲击波光环 + 元素碎屑爆发 + 分级震屏 + 合成打击/破盾/护盾音效**（`island.gd` `sfx_impact()`）；
     - **延迟扣血 + 白色残影血条缓降**（`ui.gd` `ghost_me / ghost_them`）+ 大号弹跳飘字。
  4. **Headless 快速路径**：`DisplayServer.get_name() == "headless"` 时自动跳过异步 `await`，保证 `check.gd` 1 秒跑完。

### 3.4 战斗界面与操作
- 顶部左/右双星灵信息卡（头像、名称、属性胶囊、HP 数值、实心血条 + 白色残影条 + 青色护盾叠条、攻防速四维、实时状态胶囊）。
- 顶部中央对手意图预警条（重击/蓄力高亮珊瑚暖色提示），其下方为动态招式/觉醒横幅。
- 底部战术指令坞（战斗播报、专属被动提示、5 格星能槽、4 个配色技能按钮、左下「撤退」按钮；演出期间自动锁定防误触，随时点「撤退」可安全中断协程返回城镇）。

---

## 4. 战斗场景美术

### 4.1 构图与美术风格（用户明确要求：左右对称 + 宠物占比较小 + 洛克王国感）
- **整体风格**：日系童话奇幻 + 欧式白石金饰花园，与风铃小镇及星辉城堡统一调色盘。
- **左右对称大视野舞台**：
  - 舞台坐标：`ARENA_POS = Vector3(0.0, 96.0, 118.0)`，面朝正北 `-Z`，正中无遮挡直望真实 3D **星辉城堡**（战斗时临时拉远 `env.fog_depth_begin = 240.0`，退出恢复 `120.0`）。
  - 宽阔法术走廊：我方站位 `X = -4.6, Z = 0.2`，敌方站位 `X = +4.6, Z = 0.2`（间距 **9.2 米**），助威主角站位左翼 `(-7.45, 0.04, 1.55)`。
  - **缩小宠物占比**：`PET_SCALE = 1.12`，机位退至 `ARENA_POS + Vector3(0, 4.35, 14.8)`（`fov = 44.0`），宠物画面高度占比约 **18% ~ 20%**，为中央飞行法术与大型爆发特效留出宽阔空间。

### 4.2 场景模型、材质、灯光与特效路径
- **场地建模脚本**：`tools/make_battle_arena.py` → `assets/models/windbell/battle_arena.glb`（34,732 顶 / 8,176 面，单图元 1 Draw Call；含 `30m×22m` 绿茵露台、`18.4m×10.4m` 椭圆大理石对战庭院、左右金环法阵与星盘、左右对称欧式双拱门与蓝紫尖顶花柱、已顶点焊接光滑着色的左右对称樱花树与橡树、低矮石栏花坛与远景浮空晶岛）。
- **防 Z-fighting 约定**：所有地面石板/金环/星纹均强制保留 `≥ 20mm` 垂直层差，经 18 帧逐帧亮度检测 `max_lum_jump = 0.00022`（零闪烁）。
- **材质与灯光**：
  - 场地复用 `shaders/painted.gdshader`（**已彻底移除 `instance uniform` 与 `discard`**，恢复完整硬件 Early-Z 并杜绝闪屏）；
  - 昼夜联动：`BattleStage.set_dusk(u)` 同步驱动场地着色器、宠物着色器及 3 盏庭院暖金补光灯，配合两侧 4 根半透明星辉光柱与 22 颗后弧漂浮星尘（避开南侧镜头锥区）。
- **定制 3D 技能特效**（全部在 `world/battle_stage.gd` `play_skill_animation()` 中实现，纯程序 Mesh + Tween，WebGL 2 零粒子兼容风险）：
  - 草系：旋转飞叶斩 / 破土 6 根荆棘藤蔓柱 + 翠绿束缚能量环；
  - 花系：跃空星轨连踢（含施法者跨场弧线突进与后空翻回位）/ 14 片花瓣旋风；
  - 水系：双螺旋水弹流 / 3 道推进式巨浪光环 + 冲天水柱喷泉；
  - 火系：7 连炽羽火矢 / 高空召唤「星焰陨落」炽热双层陨石 + 彗尾星芒；
  - 护盾/蓄力/二阶段：3D 半透明护盾穹顶（`shield_p/e`）+ 双层扩环 + 觉醒火环爆发。

---

## 5. 风铃小镇

### 5.1 已完成场景与建筑（`town.gd`、`tools/town.py`）
- **核心地标（8 个导览停靠点 `STOPS`）**：金铃广场喷泉（动态水柱 + `rills.gdshader` 岸边水沫）、星灵研究所、爪印诊所、晨光钟楼、果香集市（含红白水果摊 + 青白花茶摊 `market_tea.glb` 双变体）、花房温室与睡莲池（`pond_shore.glb` 木栈道/叠石/芦苇/荷花/池畔风灯，荷叶已抬离水面 15mm 杜绝共面闪）、风车坡（风车主体复用大世界模型）、南门石拱与风灯彩旗。
- **V3 建筑与景观精修**：所有民居（`herb/cider/ink`）与研究所/诊所补齐了窗台花箱、木百叶条、藤蔓、屋檐纹饰与门头差异化；树冠焊接平滑着色；石板路 `lanes.gdshader` 扩展了集市石坪与睡莲池畔小径。
- **视野与减密优化（本轮未提交改动）**：
  - 默认视角抬高至 `pitch = 0.36 (20.6°), zoom = 11.4m`；
  - 清理主街遮挡路灯与拥挤内街/外围树冠，视野开阔度显著提升；
  - 镜头遮挡改用**即时干净隐藏 + `0.18s` 恢复滞回防抖**（`island.gd` `prop_hide_hold`），彻底根治点阵半透明闪屏与边缘抽搐。

### 5.2 探索内容与交互功能
- **15 个小镇手记探索点（`wb25_00` ~ `wb25_14`）** + **18 个大世界示范带探索点（共 33 个）**：含宝箱、星辉晶簇、雕刻观景石碑（`stele.glb`），支持点击自动前往及走近自动拾取（`world/exploration_manager.gd`）。
- **风灯节支线**：收集 3 枚风铃 → 点亮风车旁星星路牌 → 获得宠物星冠并解锁昼夜自由切换。
- **7 只散步居民星灵 + 5 位漫游村民 + 3 只小镇可对战野生星灵**（野生星灵挑战头标可见距离已扩至 `22m`），以及睡莲池昼夜随机生态事件（蝴蝶/泡泡/萤火虫）。
- **双端交互控制（本轮新增）**：
  - **电脑端**：`WASD` / 方向键相机相对自由移动（带沿墙滑行）、`Shift` 加速、`E/F/Space` 就近互动、右键旋转、滚轮缩放、左键点击交互/远距自动寻路、`M` 打开世界地图、`Esc` 关闭弹窗或视角复位。
  - **手机/平板端**：检测到触屏或首次触摸屏幕后自动显示左下角半透明虚拟摇杆（`StarlingJoystick`），任务卡片自动上移避让；支持**左手摇杆移动 + 右半屏单指旋转 + 双指缩放**同步多点触控；Web 导出内置「一键全屏横屏」浮动引导条。

---

## 6. 技术交接

### 6.1 本阶段（`ffa5e6d` 之后）新增与修改文件清单

| 状态 | 文件路径 | 职责说明 |
| :--- | :--- | :--- |
| 新增 (`84fec02`) | `tools/make_pets.py` | Blender 5.3.1 4 只原创分体可动星灵生成脚本 |
| 新增 (`84fec02`) | `assets/models/pets/pet_0..3.glb` | 已导入的 4 只星灵分体 GLB |
| 新增 (`84fec02`) | `shaders/pet_toon.gdshader` | 宠物柔边卡通着色器（含 `hit_flash` / `aura_glow` / `dusk`） |
| 新增 (`d354027`/`84fec02`) | `tools/make_battle_arena.py` | Blender 5.3.1 左右对称童话战斗庭院生成脚本 |
| 新增 (`d354027`/`84fec02`) | `assets/models/windbell/battle_arena.glb` | 单图元对称战斗庭院 GLB |
| 新增 (`d354027`) | `assets/models/windbell/{market_tea,pond_shore,stele}.glb` | 小镇精修补强模型（由 `tools/town.py` 生成） |
| 新增 (`d354027`) | `core/battle_data.gd` | 四维属性、克制表、状态定义、4 星灵技能与 3 阶敌人配置 |
| 新增 (`d354027`/`84fec02`) | `core/battle_engine.gd` | 纯逻辑回合制引擎（输出 `events` 与分步演出 `beats`/`snap`） |
| 新增 (`d354027`/`84fec02`) | `world/battle_stage.gd` | 3D 战斗舞台、镜头动态、定制技能特效与打击反馈 |
| 新增 (未提交) | `ui/virtual_joystick.gd` | 手机/平板多点触控虚拟摇杆（`class_name StarlingJoystick`） |
| 新增 (未提交) | `assets/fonts/noto_sc_medium.otf` | 打包开源 CJK 字体（防 Web/手机端中文缺失） |
| 新增 (未提交) | `export_presets.cfg` | 单线程 WebGL 2 导出配置 + 手机一键全屏横屏脚本 |
| 新增 (未提交) | `docs/handoff_screenshots/*.png` | 9 张最新实机参考截图 |
| 修改 | `island.gd`, `ui.gd`, `town.gd`, `festival.gd`, `core/quality_manager.gd`, `world/exploration_manager.gd`, `project.godot`, `tools/town.py`, `shaders/{painted,lanes,rills}.gdshader` | 串联新宠物、新战斗演出、防闪烁、WASD/摇杆、小镇减密、Web 字体与 ETC2 导出 |

### 6.2 关键代码接口与数据契约
- `BattleData` (`core/battle_data.gd`)：
  - `get_pet(pet_id: int) -> Dictionary`、`get_enemy_cfg(pet_id: int) -> Dictionary`、`get_type_info(type_id: String)`、`get_type_mult(atk_type, def_type) -> float`
- `BattleEngine` (`core/battle_engine.gd`)：
  - `start(player_pet_id: int, enemy_pet_id: int)`
  - `can_cast(skill_idx: int) -> bool`
  - `get_enemy_intent() -> Dictionary`
  - `execute_turn(skill_idx: int) -> {ok, events, beats, pre_snap, summary}`
- `BattleStage` (`world/battle_stage.gd`)：
  - `open(parent, art, chosen_id, opponent_id, has_crown, dusk)` / `close()`
  - `play_anticipation(art, side, element, heavy)`
  - `play_skill_animation(art, side, skill_id, element, kind, heavy) -> float`（返回精确命中延迟秒数）
  - `play_hit_impact(art, target_side, element, hp_dmg, broke_shield, blocked, mult, heavy)`
  - `play_phase2_nova(art)` / `sync_shields(p_shield, e_shield)` / `update(camera, elapsed, dt)`
- `StarlingJoystick` (`ui/virtual_joystick.gd`)：
  - `handle_touch_event(e: InputEvent) -> bool`、`output: Vector2`（`+X` 右，`+Y` 前）、`reset()`
- `island.gd`（保持 `check.gd` 契约）：
  - `act(index)`：Headless 同步完结，实机走 `_play_turn_beats(res, my_seq)` 异步逐段演出；
  - `move_hero(dt)`：优先响应 `_read_manual_input()`（WASD + 虚拟摇杆）并支持 `_step_manual_move()` 沿墙滑行，无手动输入时继续执行 `route` 自动寻路。

### 6.3 资源生成、导入与 Web 导出命令
```powershell
# 1. 重新生成 4 只分体星灵 GLB
& "D:\blender.exe" --background --factory-startup --python "D:\洛克王国\Windbell02\tools\make_pets.py"

# 2. 重新生成左右对称战斗庭院 GLB
& "D:\blender.exe" --background --factory-startup --python "D:\洛克王国\Windbell02\tools\make_battle_arena.py"

# 3. 重新生成风铃小镇全套建筑/植被/池畔 GLB
& "D:\blender.exe" --background --factory-startup --python "D:\洛克王国\Windbell02\tools\town.py"

# 4. Godot 4.8 无头导入资源
& "D:\洛克王国\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "D:\洛克王国\Windbell02" --import

# 5. 导出单线程 WebGL 2 网页版（到工程外 D:\洛克王国\Windbell02_web）
& "D:\洛克王国\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "D:\洛克王国\Windbell02" --export-release "Web" "D:\洛克王国\Windbell02_web\index.html"

# 6. 启动手机局域网预览服务（默认 0.0.0.0:8088）
node "D:\洛克王国\Windbell02_web\serve.js"
```

### 6.4 最新实测结果（2026-12-16 实测）
- **271 项核心回归**（`D:\洛克王国\Windbell02-协作文档\第二版\check.gd`）：**`CHECKS 271 FAILED 0`**
- **战斗数值/机制专项测试**（`test_battle_balance.gd`）：**`BATTLE_TESTS 9 FAILED 0`**
- **WASD 与虚拟摇杆专项验证**（`qa_controls_v2.gd`）：前移 `4.62m`、默认视角 `pitch=0.36, zoom=11.40`、虚拟摇杆多点触控与截图全部通过。
- **战斗场防闪烁验证**：18 帧逐帧亮度跳变 `max_lum_jump = 0.00022`（零 Z-fighting）。
- **桌面性能（RTX 4060 Laptop · OpenGL 3.3 Compatibility，`perf.gd`）**：
  - 启动耗时 `1599 ms`
  - `tier 0`：`6.95 ms` · **`819` Draw Calls** · `589,150` primitives
  - `tier 1`：`6.95 ms` · `1573` Draw Calls · `2,443,750` primitives
  - `tier 2`：`6.95 ms` · `1987` Draw Calls · `4,055,290` primitives
- **WebGL 2 导出体积**：`index.wasm` `30.53 MB` + `index.pck` `15.43 MB`（合计未压缩 `~46.3 MB`），本机局域网 HTTP 200 与 `application/wasm` 校验通过。

### 6.5 已知问题与风险点
1. **前期野外战斗难度偏高 & 可打野怪太少**：目前大世界未投放野怪，仅风铃小镇内 3 只野生宠；泡泡鲸（94 血+24 盾+回血）与铃羽雀（118 血+蓄力 50+ 伤+二阶段 18 盾）在无换宠、无升级的情况下挫败感强，需尽快调低曲线并实装编队换宠与等级成长。
2. **手机 WebGL 2 性能预算偏紧**：`tier 0` 仍有 `819 Draw Calls / 58.9 万面`，且 `noto_sc_medium.otf`（8.11 MB）直接打包进 `.pck`；后续面向正式上线建议对中文字体做子集化（可从 8MB 压至 ~300KB），并对手机 `tier 0` 进一步合批/裁剪远景绘制调用至 `< 300 DC`。
3. **iOS Safari 无法 JS 强制横屏**：仅能通过引导关闭竖屏锁定后物理横握适配（安卓已支持一键全屏横屏）。
4. **室内场景与实体经济系统尚未开发**：研究所、诊所、钟楼、城堡均仍为外观壳；宝箱/采集奖励目前仅弹文字提示，未进入背包/商店/养成闭环。
5. **主角模型与出镇后的大世界美术仍偏简陋**：主角仍为代码几何体拼接，星露小镇/星辉城堡/其他生态区建筑仍为较早占位级模型。
6. **旧快捷方式陷阱**：`D:\洛克王国\风铃小镇 0.3.lnk` 指向旧快照 `Windbell30`，调试请直接运行 `D:\洛克王国\Windbell02\project.godot`。

---

## 7. 设计约定

### 7.1 用户已确认的核心需求与偏好
- **画面与风格**：日系卡通渲染 + 欧式童话魔法世界 + 温馨治愈风格；**拒绝简陋几何体拼接**，优先用 Blender 制作精细原创模型。
- **战斗呈现（本轮明确拍板）**：
  - **左右对称**的洛克王国式宽阔战斗场景；
  - 宠物在画面中**占比偏小（~18%–22%）**，把中央舞台让给技能特效；
  - **放慢攻击节奏**，逐段播放招式横幅、差异化 3D 技能特效与扎实打击反馈（顿帧、白闪、击退、残影血条、分级音效）。
- **操作方式（用户最新确认变更）**：
  - 电脑端改为 **`WASD` 自由移动为主**（搭配右键转视角、滚轮缩放、左键/`E` 互动，并保留自动寻路与 `check.gd` 兼容）；
  - 手机/平板端自动切换 **左下角虚拟摇杆 + 右屏拖动转视角 + 双指缩放 + 横屏全屏游玩**。
- **技术与协作红线**：
  - 保持 **Godot 4.8 + GDScript + Blender 5.3.1 + GL Compatibility (WebGL 2)**；
  - 任何新增软件或大型资源下载前**必须先经用户确认，优先存放 D 盘**；
  - 保留既有备份目录与 `check.gd` 271 项回归全通过；
  - 分阶段推进，重要节点先向用户确认方案再动手，并提供实机截图验证。

### 7.2 必须保留的既有设计
- 风铃小镇 8 个地标停靠点、15 个小镇探索手记（`wb25_00..14`）、3 枚风铃 + 风灯节星冠 + 昼夜切换。
- 1000×1000m 主大陆 12 区域骨架、12×12 分块流式加载、世界地图传送与小地图导航。
- 存档向后兼容（`%APPDATA%\StarlingIsles30\friends.cfg`）及 `WorldRegistry` 确定性实体 ID（为后续 1~3 人好友联机预留）。

### 7.3 尚未完成的开发计划（按用户反馈排序的建议优先级）
1. **P0 · 战斗可玩性闭环与大世界野外生态**：
   - 重调泡泡鲸/铃羽雀前期难度曲线；
   - 实装 **3~4 宠编队与战中换宠**、**星灵球捕捉（3D 抛球摇晃收服）**、**经验与等级成长（存档持久化）**；
   - 新增 4~6 只 Blender 原创生态星灵并铺开到风铃平原、星露小镇、镜月湖泊、幽光森林与城堡外围。
2. **P1 · 首批可进入的精致 3D 室内箱庭 + 实体道具循环**：
   - 开发 **星灵研究所室内**（博士交互、编队管理、培养/技能查看）与 **爪印诊所/小铺室内**（全队满血回复、星尘/金币购买星灵球与药剂）；
   - 让宝箱、星晶、战斗掉落产出真实货币/道具，并可顺手加入睡莲池钓鱼等治愈小玩法。
3. **P2 · 美术品质跃升与移动端瘦身**：
   - 用 Blender 重制**主角原创分体模型**；
   - 精细化星露小镇、星辉城堡外观（护城河/吊桥/花园/喷泉）与全局卡通光照；
   - 依据用户手机实机测试反馈优化手机端 Draw Calls、字体子集化与 UI 触控尺寸。
4. **P3 · 城堡内部箱庭与 1~3 人好友联机**：
   - 星辉城堡内部箱庭（魔法学院、皇家图书馆、观星台、地下密室）；
   - Node.js + WebSocket + SQLite 私人房间邀请码联机与坐骑/飞行系统。

---

## 附录：本轮保存的最新实机截图（`docs/handoff_screenshots/`）
- `docs/handoff_screenshots/01_pets_lineup.png`：4 只全新 Blender 分体建模星灵实机合影
- `docs/handoff_screenshots/02_battle_sym_day.png`：日间左右对称洛克王国式战斗庭院（小占比宠物 + 星辉城堡远景）
- `docs/handoff_screenshots/03_battle_vfx_vine_vfx.png`：草系「缠绕重压」招式横幅 + 破土藤蔓与束缚环特效
- `docs/handoff_screenshots/04_battle_hit_impact.png`：命中瞬间受击纯白闪光 + 弹性击退 + 白色残影血条 + 克制飘字
- `docs/handoff_screenshots/05_battle_sym_night_sparrow.png`：夜间对称战斗庭院（桃桃兔 vs 铃羽雀）
- `docs/handoff_screenshots/06_battle_vfx_meteor.png`：火系「星焰陨落」高空炽热陨石坠落特效
- `docs/handoff_screenshots/07_town_pc_elevated_wasd.png`：抬高通透视角 + 减密后的风铃小镇（PC 端 WASD HUD）
- `docs/handoff_screenshots/08_town_mobile_joystick.png`：手机触控模式自适应虚拟摇杆与避让布局
- `docs/handoff_screenshots/09_codex_stats.png`：升级后的四维与专属被动星灵图鉴
