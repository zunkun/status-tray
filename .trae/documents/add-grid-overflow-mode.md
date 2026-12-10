# 为 ZStatusTray 增加 grid 溢出模式

## 背景

当前 fork（`zstatustray@local`）的 `overflow-mode` 只有 `menu`（溢出按钮弹出菜单列出图标）和 `strip`（图标滑入面板条）两种。上游 fork 作者在 commit `7f8c105`（Add an icon grid overflow mode）中增加了第三种 `grid`：溢出按钮弹窗把隐藏图标排成近正方形网格，悬停显示应用名，右键/菜单键/Shift+F10 在指针处弹出该应用自己的菜单，左键遵循 `click-action`。

本任务**参考该模式自行实现**，不 cherry-pick，且只改 `zstatustray/src/`。用户已确认：

- 不改根目录 `src/`（上游快照）。
- 不顺带移植该 commit 的两处非 grid 修复（嵌套子菜单 `_setOpenedSubMenu` 补丁、`.status-tray-menu` 子菜单内缩圆角 CSS）。

本地代码与上游参考实现的差异需要在适配时处理：本地 overflow 菜单已改为**侧边 flyout**（`_createFlyout` / `_openRow`），菜单圆角是**内联 style** 而非 `.status-tray-menu` CSS 类，源码为 prettier 后的双引号风格。

## 方案概览

- 在 `OverflowButton` 之后新增 `OverflowGridButton extends OverflowButton`，复用面板按钮、图标样式、`_rows` 和图标刷新逻辑，只重写弹窗内容与交互。
- `TrayItem` 增加 `menu-item-activated` 信号，网格菜单选中项后关闭整个网格。
- `_applyOverflow()` 根据模式实例化 `OverflowButton` 或 `OverflowGridButton`，模式切换时销毁重建。
- prefs 增加 `Icon grid` 选项；schema 增加 `grid` choice；stylesheet 增加网格格子样式。
- 网格的应用菜单是独立 `PopupMenu` + 独立 `PopupMenuManager`，挂在一个不可见锚点 actor 上，使网格保持打开、点外部/Esc 只关应用菜单。
- 不修改 README、changelog、metadata 版本号、根 `src/`。

## 改动文件与步骤

### 1. `zstatustray/src/extension.js`

#### 1.1 常量

在 `STRIP_PEEK_FRACTION`（约 L70）后添加：

```js
// Icon grid: hover delay before an icon's name shows, and the gap between
// the icon and the name.
const GRID_TOOLTIP_DELAY_MS = 300;
const GRID_TOOLTIP_GAP = 6;
```

`Clutter`、`Main`、`St`、`GLib`、`PopupMenu`、`BoxPointer` 已导入，无需新增 import。

#### 1.2 TrayItem 信号与发射点

- `TrayItem` 的 `Signals`（约 L374-378）增加 `"menu-item-activated": {}`。
- `TrayItem._activateMenuItem()`（约 L2081）在 `debug(...)` 之后、D-Bus `Event` 调用之前加 `this.emit("menu-item-activated");`。仅 grid 连接该信号，其他菜单行为不变。

#### 1.3 新增 `OverflowGridButton`

插入到 `OverflowButton` 类结束（约 L3249）之后、`IconStripView` 注释之前。类中实现：

- **`_init(extensionPath, settings)`**
  - `super._init(...)`（复用面板按钮、`_rows`、`menu.box` 内联圆角、`_applyIconPadding`）。
  - `this.menu.actor.add_style_class_name("status-tray-grid-menu")`。
  - 创建 `_grid`：`St.Widget` + `Clutter.GridLayout({ row_homogeneous: true, column_homogeneous: true })`，`x_align: Clutter.ActorAlign.CENTER`，`this.menu.box.add_child(this._grid)`。
  - `_contextAnchor`：1×1 透明 `St.Widget`，加入 `Main.uiGroup`。
  - `_contextManager = new PopupMenu.PopupMenuManager(this)`；`_contextMenus = new Map()`；`_menuOwner = null`。
  - `_tooltip`：`St.Label`（`style_class: "dash-label status-tray-grid-tooltip"`，初始隐藏），加入 `Main.uiGroup`；记录 `_tooltipCell`、`_tooltipTimeoutId`、`_clickTimeoutId`。
  - 再加一个 `menu` 的 `open-state-changed` 监听：菜单关闭时 `_hideTooltip()` + `_closeContextMenu()`（base 的 flyout 清理监听仍保留，网格 cell 无 `flyout` 属性，可选链会跳过）。

- **`setOverflowedItems(trayItems)`**：完全覆盖，**不调用 super**（避免 base 重建行/清空菜单影响 `_grid`）。
  1. 保存 `_overflowedItems`；对旧 `_rows.keys()` 逐个 `disconnectObject(this)`；清空 `_rows`。
  2. `_hideTooltip()`；`_grid.destroy_all_children()`。
  3. 若 `_menuOwner` 已不在新集合中，`_closeContextMenu()`；遍历 `_contextMenus`，销毁并删除已离场应用的菜单。
  4. `columns = Math.max(1, Math.ceil(Math.sqrt(n)))`；逐项 `_buildCell`、`cell.checked = (trayItem === _menuOwner)`、`layout.attach(cell, i % columns, Math.floor(i / columns), 1, 1)`、`_rows.set`。
  5. 为每项连接 `display-changed` → `_refreshRow`，以及 `menu-item-activated` → 若 `_menuOwner === trayItem` 则 `this.menu.close()`。
  6. `this.updateOverflowIcon()`。

- **`_buildCell(trayItem)`**：`St.Button`，`style_class: "status-tray-grid-cell"`，`can_focus`、`track_hover`，`button_mask: St.ButtonMask.ONE | TWO | THREE`，`accessible_name`，`child: new St.Icon({ style_class: "status-tray-icon" })`；调用 `_applyRowIcon(cell, trayItem)`；连接：
  - `clicked` → `_onCellClicked(trayItem, button)`
  - `notify::hover` → 悬停调度/隐藏 tooltip
  - `key-focus-in/out` → 显示/隐藏 tooltip
  - `key-press-event` → `Menu` 键或 `Shift+F10` 调 `_openContextMenu(trayItem, true)` 并 `EVENT_STOP`

- **`_displayName(trayItem)`**：`trayItem._computeDisplayName() || trayItem._appId || "Unknown"`。

- **`_onCellClicked(trayItem, button)`**
  - `SECONDARY`：清点击计时器，`_openContextMenu(trayItem)`。
  - `MIDDLE`：清点击计时器，`this.menu.close()`，`trayItem._secondaryActivate()`。
  - 主键按 `click-action`：`menu` → 打开上下文菜单；`activate` → `_activate(trayItem)`；`activate-double` → 复用本地 `DOUBLE_CLICK_INTERVAL_MS` 逻辑，双击调用 `_activate`，单击超时后在按下时记录的指针坐标打开菜单。

- **`_activate(trayItem)`**：`ItemIsMenu` 为真则打开上下文菜单；否则 `menu.close()` 后 `trayItem._callSNIMethod("Activate", 回调)`，失败回退时重新 `menu.open()` 并 `_openContextMenu(trayItem, true)`。

- **`_getContextMenu(trayItem)`**：每个应用首次创建 `new PopupMenu.PopupMenu(this._contextAnchor, 0, St.Side.TOP)`；用内联样式保持本地风格：
  ```js
  menu.box.set_style(`border-radius: ${MENU_CORNER_RADIUS_PX}px;`);
  menu.actor.set_style("-arrow-rise: 0px; -boxpointer-gap: 2px;");
  ```
  `Main.uiGroup.add_child(menu.actor)`、隐藏、`_contextManager.addMenu(menu)`；`open-state-changed` 关闭且仍为 owner 时清 cell `checked` 与 `_menuOwner`。

- **`_openContextMenu(trayItem, fromKeyboard = false, point = null)`**
  - 校验 cell 存在且 `this.menu.isOpen`；先 `_closeContextMenu()`、`_hideTooltip()`。
  - 键盘打开：用 cell 的变换位置取底部中心点；否则 `point ?? global.get_pointer()`。
  - `_contextAnchor.set_position(...)` 并提升到 `Main.uiGroup` 顶层。
  - 取菜单，设置 `_menuOwner`、`cell.checked = true`；`_seedPlaceholder(menu)`（本地实现会 `removeAll()` 并清 `_statusTrayLayout`）；提升菜单 actor；`menu.open(BoxPointer.PopupAnimation.FULL)`；键盘打开时 `menu.actor.navigate_focus(...)`；最后 `trayItem._loadMenu(menu)`。

- **Tooltip**：`_scheduleTooltip`（已显示时延迟 0，否则 300ms）、`_showTooltip`（提升到 uiGroup 顶层、按 cell 居中、靠屏幕底部时翻到图标上方、100ms 淡入）、`_hideTooltip`（清 timer、清 `_tooltipCell`、停动画、隐藏）。

- **`toggleMenuWithKeyFocus()`**：`menu.toggle()`，打开后 `_grid.navigate_focus(null, St.DirectionType.TAB_FORWARD, false)`。

- **`_applyRowIcon(cell, trayItem)`**：`this._applyTrayItemIcon(cell.child, trayItem, this._settings.get_int("icon-size"))`。

- **`_refreshRow(trayItem)`**：更新 cell 的 `accessible_name`、图标；若 tooltip 正指向它则同步文本；`_scheduleIconUpdate()`。不要走 base 的 `row.label` / flyout 刷新逻辑。

- **`destroy()`**：清点击计时器、隐藏并销毁 tooltip、`menu.disconnectObject(this)`、清 `_menuOwner`、销毁所有 context menu、销毁 `_contextAnchor`，最后 `super.destroy()`。

#### 1.4 `_applyOverflow()` 模式分派

在 `zstatustray/src/extension.js` 约 L4817-4845：

```js
const mode = this._settings.get_string("overflow-mode");
if (mode === "strip") {
  this._applyIconStrip(inline, overflowed, box, slotAfterManagedItems);
  return;
}
this._destroyIconStrip();

// 'menu' and 'grid' differ only in the button's popup.
const wantGrid = mode === "grid";
if (
  this._overflowButton &&
  (this._overflowButton instanceof OverflowGridButton) !== wantGrid
) {
  this._destroyOverflowButton();
}

// ...保留原有 show/hide 逻辑...

if (!this._overflowButton) {
  this._overflowButton = wantGrid
    ? new OverflowGridButton(this.path, this._settings)
    : new OverflowButton(this.path, this._settings);
  // ...原有 addToStatusArea...
} else {
  this._overflowButton.updateOverflowIcon();
}
```

`overflow-mode` 变化已由 L4312 的设置监听触发 `_applyOverflow()`，无需新增监听。

### 2. `zstatustray/src/prefs.js`

- `overflowModeValues`（L1936）改为 `['menu', 'strip', 'grid']`；ComboRow 的 `model` 增加 `'Icon grid'`；subtitle 改为 "A popup menu, a strip that slides out in the panel, or a popup grid"。
- `isIconMenu()`（L2026）保持 `!== 'strip'`，grid 仍显示 Button icon 相关行。
- `updateOverflowSubmenuRowsImpl`（L2171-2177）的 `active` 改为同时要求 `overflow-mode === 'menu'`，让 grid/strip 下 flyout 相关设置不可用。`updateOverflowSubmenuRows` 的占位函数写法（L2067）已保证调用顺序安全，保持不变。

### 3. `zstatustray/src/schemas/org.gnome.shell.extensions.zstatustray.gschema.xml`

- `overflow-mode`（L125-133）的 `choices` 增加 `<choice value="grid"/>`，并在 `description` 追加 grid 说明。
- 重新编译：`glib-compile-schemas zstatustray/src/schemas`（`install.sh` / `package.sh` 也会再编译）。

### 4. `zstatustray/src/stylesheet.css`

追加网格样式（不添加 `.status-tray-menu` 规则）：

```css
.popup-menu.status-tray-grid-menu { min-width: 0; }
.status-tray-grid { padding: 4px; }
.status-tray-grid-cell { padding: 8px; border-radius: 8px; }
.status-tray-grid-cell:hover,
.status-tray-grid-cell:focus { background-color: rgba(127, 127, 127, 0.2); }
.status-tray-grid-cell:checked,
.status-tray-grid-cell:active { background-color: rgba(127, 127, 127, 0.35); }
```

## 关键陷阱

1. 网格的 `setOverflowedItems` 不能调用 super，也不能 `menu.removeAll()`，否则可能清掉 `_grid`。
2. `menu-item-activated` 无条件发射即可；只有 grid 监听。
3. 打开应用菜单前必须 `_seedPlaceholder`，否则空 `PopupMenu` 不会打开；后续 `_loadMenu` 走本地异步 `_fetchMenuLayout`。
4. 每个应用只保留一个 context menu；应用离场时销毁对应菜单，正打开则先关闭。
5. 不移植 `_setOpenedSubMenu` 补丁：grid 的应用菜单是顶层 `PopupMenu`，本身具备该方法。
6. grid 菜单关闭时统一收 tooltip 与 context menu，避免遗留 grab。
7. 异步 `GetLayout` 可能在菜单销毁后返回，本地 `_fetchMenuLayout` 已有 try/catch 兜底。
8. `St.Button` 的 `clicked(actor, button)`、`checked`、`St.ButtonMask` 在 GNOME 46-48 可用。

## 验证

1. `glib-compile-schemas zstatustray/src/schemas` 无错误。
2. `./zstatustray/install.sh --symlink`（或 copy 模式）安装。
3. 重启 Shell（Wayland 注销重登；X11 `Alt+F2` → `r`），`gnome-extensions enable zstatustray@local`。
4. 设置 `overflow-mode=grid`（prefs 或 `gsettings --schemadir ... set org.gnome.shell.extensions.zstatustray overflow-mode 'grid'`）。
5. 制造 ≥4 个溢出项：网格近正方形；切换 icon-size / 图标主题后刷新正确。
6. 悬停 300ms 显示应用名；图标间移动立即切换；移出隐藏；屏幕底部时标签翻到上方。
7. 右键菜单出现在指针处且网格保持打开；选中项后网格与菜单同时关闭；点外部或 Esc 只关应用菜单。
8. 键盘：方向键/Tab 在网格内移动，Shift+F10/Menu 在图标下方打开菜单并获得焦点，Enter 激活。
9. 左键分别验证 `click-action` 的 `menu` / `activate` / `activate-double`；中键触发 SecondaryActivate。
10. 运行中切换 menu/grid/strip，反复 disable/enable；`journalctl -f -o cat /usr/bin/gnome-shell | grep ZStatusTray` 无 GLib source/actor 警告。
