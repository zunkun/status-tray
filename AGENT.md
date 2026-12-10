# AGENT.md — ZStatusTray 开发指南

面向 AI 编码代理。用户文档见 [README.md](README.md)，架构深潜见
[docs/status-tray.md](docs/status-tray.md)。本仓库是 Status Tray 的个人
fork，不是上游仓库本身。

## 1. 项目身份

| 项 | 值 |
|----|----|
| 扩展名 | ZStatusTray |
| UUID | `zstatustray@zunkun.github.com` |
| GSettings schema | `org.gnome.shell.extensions.zstatustray` |
| 上游 | [keithvassallomt/status-tray](https://github.com/keithvassallomt/status-tray)，UUID `status-tray@keithvassallo.com`，EGO 9164 |
| 声明支持的 Shell | GNOME 46、47、48（开发与实测于 48） |
| 当前版本 | 见 `src/metadata.json` 的 `version-name` |
| 安装路径 | `~/.local/share/gnome-shell/extensions/zstatustray@zunkun.github.com` |

本 fork 相对上游只有两类功能差异，其余行为应保持上游一致：

1. **溢出菜单侧边 flyout**（`overflow-mode=menu`）：溢出行的 DBusMenu
   在行旁弹出，而不是在行下展开，菜单高度保持不变。
2. **溢出网格模式**（`overflow-mode=grid`）：第三种溢出模式，把隐藏图标
   排成近正方形网格，悬停显示应用名，右键在指针处打开应用自己的菜单。

> 不要为了"整理"而把这两个功能改回上游写法；也不要顺手移植与本 fork
> 无关的上游改动。

## 2. 先读什么

按顺序阅读，避免重复探索：

1. [README.md](README.md) — 用户视角的功能、安装、设置说明。
2. [docs/status-tray.md](docs/status-tray.md) — 上游代码架构、SNI/DBusMenu、
   图标处理、设置与 prefs 的完整说明。**注意**：它描述的是上游
   UUID/schema，且没有 flyout 与 grid 章节；fork 行为以 `src/` 为准。
3. [.trae/documents/add-grid-overflow-mode.md](.trae/documents/add-grid-overflow-mode.md)
   — grid 模式的设计、改动点、关键陷阱与验证清单。文中路径仍写作
   `zstatustray/src/`，那是仓库扁平化之前的旧路径，现在就是 `src/`；
   文中 UUID `zstatustray@local` 是旧值，实际为
   `zstatustray@zunkun.github.com`。
4. `docs/superpowers/plans/` 与 `docs/superpowers/specs/` — 逐个功能的
   历史设计与实现记录（图标大小、间距、交互、溢出图标等）。
5. [changelog.md](changelog.md) — 上游变更记录。

## 3. 仓库结构

```
src/
  extension.js       扩展主体：SNI、面板图标、菜单、溢出（menu/strip/grid）
  prefs.js           偏好设置窗口（Adw/Gtk）
  iconLookup.js      扩展与 prefs 共用的图标查找（只允许 Gio/GLib）
  metadata.json      UUID、schema、shell-version、version-name
  stylesheet.css     面板按钮、flyout、网格等样式
  schemas/           GSettings schema（gschemas.compiled 是构建产物，已 gitignore）
  icons/             溢出按钮自带图标
install.sh           安装到用户扩展目录，可选 --symlink
package.sh           生成可安装 zip（包含 gschemas.compiled）
validate.sh          shexli 静态检查（EGO 提交规范）
assets/              README 截图
docs/                架构文档与历史设计
.trae/documents/     grid 模式设计说明
```

`src/extension.js` 关键符号（行号会变，用符号定位）：

- `DEBUG`（约 L45）：`true` 时输出 `[ZStatusTray]` 调试日志。
- `TrayItem`：单个托盘项，负责 SNI 代理、图标、菜单加载。
- `OverflowRow` / `OverflowButton`：`menu` 模式的溢出按钮与侧边 flyout。
- `OverflowGridButton`：`grid` 模式，继承 `OverflowButton`，重写弹窗。
- `IconStripView` / `IconStripButton`：`strip` 模式的面板内滑动条。
- `StatusNotifierWatcher`：自带 `org.kde.StatusNotifierWatcher` D-Bus 服务。
- `StatusTrayExtension`：生命周期、设置监听、`_applyOverflow()` 模式分派。

`src/prefs.js` 三个页面：**Apps**、**Appearance**、**Behaviour**。溢出设置
在 Behaviour → Overflow，模式下拉在 `overflowModeValues`
（`['menu', 'strip', 'grid']`）。

## 4. 常用命令

```bash
# 开发安装：软链接回工作区，改 JS 后只需重启 Shell
./install.sh --symlink

# 普通安装：复制 src/ 到扩展目录
./install.sh

# 仅重编 schema（改 src/schemas/*.gschema.xml 后）
glib-compile-schemas src/schemas

# 启用 / 打开设置
gnome-extensions enable zstatustray@zunkun.github.com
gnome-extensions prefs zstatustray@zunkun.github.com

# 重启 Shell
# X11: Alt+F2 → r → Enter
# Wayland: 注销重登；或另开嵌套 Shell：
dbus-run-session -- gnome-shell --nested --wayland

# 命令行读取/切换溢出模式（需先编译 schema）
gsettings --schemadir src/schemas get org.gnome.shell.extensions.zstatustray overflow-mode
gsettings --schemadir src/schemas set org.gnome.shell.extensions.zstatustray overflow-mode 'grid'

# 日志
journalctl -f -o cat /usr/bin/gnome-shell 2>&1 | grep -i zstatustray

# 静态检查（需要 Python 3.12+；首次会建 .shexli-venv 并 pip 安装）
./validate.sh

# 打包（默认输出 dist/<UUID>.shell-extension.zip）
./package.sh
```

没有 npm/bun 构建步骤，也没有运行时依赖。不要引入打包器、转译器或
第三方 JS 库；Shell 直接加载 ES module。

## 5. 架构与扩展点

### 5.1 溢出模式分派

`StatusTrayExtension._applyOverflow()` 是唯一入口：

1. 计算 inline / overflowed 列表（考虑 `overflow-inline-count` 和
   `overflow-pinned-apps`）。
2. `strip` → `_applyIconStrip()`，提前返回。
3. `menu` 与 `grid` 共用按钮框架，只替换 `OverflowButton` /
   `OverflowGridButton`；模式切换时销毁旧按钮再重建。
4. 设置 `setOverflowedItems(overflowed)`。

新增溢出模式时需要同步：

- `src/schemas/...gschema.xml` 的 `overflow-mode` choices；
- `src/prefs.js` 的 `overflowModeValues`、下拉 model、`isIconMenu()` 与
  各设置行的显隐；
- `_applyOverflow()` 的分派；
- `src/stylesheet.css` 与 README 文档。

### 5.2 侧边 flyout（menu 模式）

- 行悬停或激活时 `_openRow()` 在行右侧打开 flyout；空间不足翻到左侧。
- 指针离开行与 flyout 后延迟 `FLYOUT_CLOSE_DELAY_MS`（400 ms）关闭。
- flyout 不在 `PopupMenuManager` 管理内，主菜单关闭时必须显式关闭。
- 高度受 `overflow-flyout-max-items`、`overflow-flyout-screen-offset`
  限制，超出滚动；宽度受 `overflow-flyout-max-width` 限制并省略标签。
- 圆角使用内联 `MENU_CORNER_RADIUS_PX`（4 px），不是 CSS 类。

### 5.3 网格模式（grid）

- `OverflowGridButton extends OverflowButton`，复用面板按钮、`_rows`、
  图标刷新与样式；只重写弹窗内容和交互。
- `setOverflowedItems()` **故意不调用 super**，也不 `menu.removeAll()`，
  否则会清掉 `_grid`。
- 单元格是 `St.Button` + `St.Icon`，列数
  `Math.max(1, Math.ceil(Math.sqrt(n)))`。
- 应用菜单是独立的 `PopupMenu` + 独立 `PopupMenuManager`，挂在不可见
  `_contextAnchor` 上；网格保持打开，点外部/Esc 只关应用菜单。
- 打开前必须 `_seedPlaceholder(menu)`，否则空菜单不会打开；随后
  `TrayItem._loadMenu()` 异步填充。
- 每个应用只保留一个 context menu；应用离场时销毁对应菜单。
- 网格内左键始终"打开应用"（`ItemIsMenu` 时打开菜单），中键
  `_secondaryActivate()`，右键/`Menu` 键/`Shift+F10` 打开菜单。面板上的
  `click-action` 设置不影响网格单元格。
- 悬停 300 ms 显示应用名；`TrayItem` 的 `menu-item-activated` 信号用于
  选中菜单项后关闭整个网格。

## 6. 修改约定

- **代码风格跟随所在文件**：`src/extension.js` 是 2 空格缩进、双引号；
  `src/prefs.js` 仍是上游的 4 空格缩进、单引号。不要整文件重排。
- 注释用英文，解释"为什么"而不是"做了什么"。
- 只使用 GJS 提供的 `gi://` 与 `resource:///` 模块；`iconLookup.js` 必须
  保持无 St/Clutter/Gtk/Adw 依赖，因为它在 Shell 与 prefs 两个进程共用。
- 改 GSettings 的流程：schema XML → `glib-compile-schemas src/schemas` →
  prefs 行 → extension 读取。`src/schemas/gschemas.compiled` 是产物，
  不要提交。
- UUID/schema 改名时必须同时更新：`src/metadata.json`、schema 文件与
  `id`/`path`、`install.sh`、`package.sh`、README 中的安装命令。
- 发布前确认 `DEBUG` 的处理方式与版本号；本 fork 没有 CI 打包流程，
  需要本地 `./package.sh` 后手动把 zip 附到 GitHub release（见 README
  "Releasing an installable zip"）。
- 这是 fork：通用 bug 修复优先考虑是否应回馈上游；fork 专属功能留在
  本仓库。
- 提交信息沿用现有前缀：`feature:`、`fix:`、`ui:`、`doc:`、`chore:`、
  `refactor:`。

## 7. 验证清单

静态：

```bash
glib-compile-schemas src/schemas
./validate.sh
```

运行时（改完 JS 必须重启 Shell，GNOME 不会热加载）：

1. 至少 4 个 SNI 应用，确认图标出现在面板。
2. `overflow-enabled=true`，分别验证三种模式：
   - menu：行悬停/激活出侧边 flyout，移入不关闭，移出 400 ms 后关闭；
   - strip：箭头滑出/收起，超出宽度可滚动；
   - grid：网格近正方形，悬停显示名称，右键菜单在指针处，左键行为
     符合上文，Esc/点外只关应用菜单。
3. 三种模式来回切换、反复 disable/enable，不应残留按钮或弹出层。
4. 修改 `icon-size`、图标主题、`icon-mode` 后网格/面板图标立即刷新。
5. 注销/重登时无 GLib source 或 actor 警告：
   `journalctl -f -o cat /usr/bin/gnome-shell | grep ZStatusTray`。

## 8. 已知陷阱

- **Schema 不编译 = 设置静默失效**。改 XML 后必须重新编译并重启 Shell。
- **Wayland 下不能用 Alt+F2 → r**，只能注销重登或使用嵌套 Shell。
- **Extension Manager 只读取扩展目录**；copy 模式下改工作区不会生效，
  需要重新 `./install.sh` 或改用 `--symlink`。
- **异步 `GetLayout` 可能在菜单销毁后返回**；`_fetchMenuLayout` 已有
  try/catch 兜底，不要移除。
- **flyout/context menu 的 grab 管理**：主菜单关闭时要主动关闭子菜单，
  否则会留下 grab 或残影。
- **不要改 grid 的 `setOverflowedItems()` 去调用 super**。
- **`panel-dark` 是内部键**，由扩展写入，不应由用户或代码手动设置。
- **`validate.sh` 会删除 `src/schemas/gschemas.compiled`**，这是有意的
  （避免 EGO 静态检查把它当成多余文件）；重新打包/安装会再生成。
