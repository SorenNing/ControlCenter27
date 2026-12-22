# Control Center 27 (`com.ning.ios27controlcenter`) — 纯净无玻璃 · 无五键版

- **Version**: `1.0.0`
- **Author / Maintainer**: `Ning`
- **Architectures**: `iphoneos-arm64e` (RootHide) & `iphoneos-arm64` (Rootless), single-arch thinned Mach-O slices per package
- **仓库**: `SorenNing/ControlCenter27`（独立新仓库，原始上游仓库未改动）

## 1.0.0 变更摘要

本版本在 2.0.23 基础上，**彻底删除了所有液态玻璃效果与五键自定义布局工具栏**，只保留原生控制中心界面与原版自带模块：

1. **全部玻璃渲染删除**
   - 删除 `C27GlassView` / `C27GlassHost` / 全部 `C27Glass*.inc` 及 `C27GlassMath.h`、`C27GaussianBackdrop.h`、`C27SliderClock.inc`、`C27SliderAnimation.h`、`C27SliderGeometry.h`、`C27FillMaskAnimation.h`、`C27EditHandleMath.h`；
   - 删除所有 SDF 连续圆角、边缘发光、暗边、内环暗影、液态折射、背景模糊/着色等渲染管线；
   - 删除 `GlassPlatter-LICENSE` / `GlassPlatter-NOTICE` 与两个 `c27*Backdrop.materialrecipe` 材质描述文件；
   - 不再向控制中心添加任何自定义图层、遮罩或离屏合成。
2. **五键自定义布局工具栏彻底删除**
   - 删除 `C27FiveConfig.m`（槽位配置/目录扫描/迁移）、`C27FiveModules.m`（五键圆形槽位宿主）、`C27FiveEditor.m`（自定义五键编辑器）、`C27ConnectivityFive.plist` 以及 `C27Five.h` 中与五键相关的声明；
   - 删除五键版本 `C27FiveIsPreparing` / `C27FiveRead` / `C27FiveWrite` / `C27FiveCatalog` / `C27FiveEntry` / `C27FiveExcluded` / `C27FiveBuiltin*` / `C27FiveDefaultSlots` / `C27FiveInstallEditor` / `C27FiveInstallModuleHooks` / `C27FiveModulesSetPresented` 等函数实现；
   - 删除 `Tweak.m` 中全部五键布局状态机与自定义工具栏/紧凑栏/槽位重排逻辑，只保留 Shell 生命周期（present/dismiss/代际号）供保留的原生模块读取；
   - 删除五列/五键状态迁移器 `C27NativeLayoutRestore.m`；
   - 删除 `C27ConnectivityModel.h`、`C27PressDriver.h/.m` 等仅服务于五键的工具。
3. **保留的原生模块（未改动其原生行为）**
   - 原生控制中心界面（4×2 标准网格，由系统自身布局）；
   - `C27DataSwitch.m`（数据切换原生面板）、`C27CellularRate.m`（蜂窝 4/5G 切换）、`C27PowerMenu.m`（4 项电源操作）、`C27UptimeFix.m`（开机计时修复）、`C27Localization.m`（中文标题）、`C27GlyphSources.m` / `C27Symbols27.m`（图标资源）、`C27IOS27Experience.m`（原有顶栏/编辑边框/缩放把手等原生样式，已去掉所有玻璃引用）；
   - `C27CarrierNames.m`、`C27SIM*`、`CCSIMModule.m`（运营商/SIM 支持）；
   - `C27PowerHelper.c`（4755 root 用户态重启助手）。

## 未包含

- 任何玻璃/模糊/光影/折射/圆角 SDF 渲染；
- 任何五键自定义工具栏、槽位编辑器、自定义布局或五列网格；
- 任何第三方闭源付费模块（仅保留 7 个原始 bundle 文件，见 `Vendor/retained-seven.json`）。

## 验证

CI 在 `macos-15-intel` 上运行源码哈希校验、iOS 27.3 资源校验、7 模块保留校验、原生启用开关校验、电源路径校验、双架构编译签名、打 deb 与最终包体校验（`tools/verify_delivery.py`），并检查二进制中不再含 `C27GlassView` / `C27GlassHost` / `C27SliderNativeClock` / `C27GaussianBackdrop` / `C27FiveEditorController` / `C27ConnectivityView` 等已删符号。
