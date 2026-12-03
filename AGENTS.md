# 项目协作原则

- 实现优先，采用过程式风格，遵循 KISS、YAGNI 和实用主义。
- 少文件、去类、少包装、少中间层。
- Commit Message 和 Pull Request 使用英文；Commit Message 遵循 Conventional Commits。
- 按功能依赖自行划分阶段，完成每个阶段的实现与验证后创建独立提交；提交前检查范围，不纳入无关的已有改动。
- 仓库中的文档、代码、界面、提交信息及其他内容不得出现被对照应用的名称；功能要求应使用中性描述。

# 应用架构

- 使用 `hooks_riverpod` 管理依赖、生命周期和响应式状态；保留 `flutter_hooks` 和 `flutter_swipe_action_cell`。优先手写 provider，不为简单调用增加 Repository、接口或无状态 Notifier 包装。
- 页面按需使用 `HookConsumerWidget`、`ConsumerWidget` 或 Consumer API；共享状态、异步状态和依赖通过 Riverpod 管理，局部临时状态优先使用 Hooks。纯展示组件和纯 Dart 协议逻辑无需引入 Riverpod。
- 尽量使用 Flutter/Dart 和现有跨平台插件，不自行编写原生平台代码；新增依赖应有明确用途。
- 确有必要且现有跨平台插件无法满足需求时，允许为平台功能编写最小范围的原生代码，并记录原因和平台限制。新增依赖须检查其用途、维护情况及目标平台支持。
- `lib/main.dart` 负责启动和 `ProviderScope`，`lib/app.dart` 负责应用、主题与路由组装。
- `lib/otp/` 保存独立的 OTP 数据类型、URI 解析、校验、验证码计算和账户 provider。除 provider 外，OTP 协议逻辑不得依赖 Flutter、Riverpod 或 Drift。
- `lib/storage/` 负责 Drift 数据表、查询、事务、设备密钥和敏感字段加解密；只有存储模块处理 Drift 数据类型。账户写入必须经过统一校验和加密。
- `lib/backup/` 负责备份文件格式、加密、解密、校验及导入导出 provider；文件解析与数据库写入分开，整批导入必须在写入前验证并在事务中执行。
- `lib/settings/` 管理应用设置；`lib/screens/` 放页面和页面专属交互，`lib/widgets/` 放可复用组件；`lib/actions/` 放账户和扫码等具体操作，避免无意义的中间层。
- 账户列表以数据库为唯一事实来源。界面通过 Riverpod provider 观察数据、状态和触发账户或备份操作，不直接持有或调用数据库；局部表单状态可以使用 Hooks。
- 数据流：`Widget / HookConsumerWidget → Riverpod Provider / Notifier → OTP、备份或存储操作 → Drift / 平台安全存储`；数据库变化通过 provider 返回界面。
- 批量备份和恢复使用文件；相机扫码、图片、系统链接和二维码可作为明确支持的账户添加或迁移入口。导出允许选择密码保护；未加密备份以及包含明文密钥的二维码、HTML 和 URI 列表必须明确提示风险。不得通过剪贴板导入或导出账户种子。
- 不得静默降级到明文存储；密钥缺失、解密失败和无效导入必须明确失败。备份恢复不得部分覆盖已有账户。
- 数据库升级必须保留已有账户并提供迁移测试；分类、图标、排序、统计和设置须纳入备份与恢复范围。导入前说明冲突策略，整批校验并在事务中写入，错误密码、损坏文件或中断不得导致部分覆盖或数据丢失。
- 种子、PIN、密码和解锁凭据不得写入日志、诊断信息或错误报告。实现用户密码和生物识别前明确其与设备密钥的关系，并验证解锁失败、密码修改和恢复场景。
- 保持 OTP 标准向量、加密与解密、导入事务和备份恢复测试；涉及跨平台文件或安全存储变更时，说明已验证的平台和未验证的限制。
- 核心 OTP、账户管理和本地备份保持离线可用，不引入不必要的网络请求或遥测。

# 功能与验收

- 以 `FEATURE_PARITY.md` 为功能范围；每项完成端到端实现及适当验证后才勾选，并记录支持范围、已验证平台和已知限制。已有功能不得因后续变更退化。
- 明确 Android、iOS、macOS、Windows、Linux、Web 和 Wear OS 的支持与验证范围。平台能力、插件或设备条件不满足时明确反馈并记录限制，不以占位入口或静默失败冒充完成。
- 按实际格式与转换规则验证迁移、`.authpro`、图标包和二维码兼容性，记录支持的版本、加密方式及字段；引导型迁移须说明实际步骤，不标为自动导入。
- 每阶段保持可构建、可运行，执行适用的格式检查、静态分析和测试；安全、协议、迁移和事务采用有意义的测试数据或标准向量。
- 最终交付汇总各阶段提交、验证结果、平台覆盖、兼容范围及无法验证的限制；外部账号、真实设备或平台能力造成的阻碍须如实记录。

## Global UI Rules

- MUST read DESIGN.md before creating, modifying, or reviewing any UI.
- MUST load the liquid-glass-widgets skill for all UI-related tasks.
- MUST prioritize liquid_glass_widgets components throughout the application.
- 先按 [DESIGN.md 的 iOS 视觉验收规则](DESIGN.md#1-design-direction--设计方向) 确定页面类型与内容层级，再选组件。界面须同时通过 iOS 视觉审查和无 Material 组件树检查。
- MUST reuse the global theme and shared design tokens.
- MUST NOT introduce alternative UI libraries or duplicate glass effects without explicit approval.
- MUST verify component APIs against the installed package version.
- MUST preserve existing business logic during UI migration.

落实 `DESIGN.md` 的设计原则时，具体页面组合与数值以本文件的项目专用规则为准。组件选择仍须满足无 Material 约束。

# 全局界面设计规范

## 组件库

- 创建、修改、重构或审查任何 Flutter 界面前，必须读取 `liquid-glass-widgets` Skill。核对项目实际安装版本的公开 API，禁止编造组件名、构造参数或用法。
- 应用内可见交互控件使用 `liquid_glass_widgets` 的公开组件。保留项目规定的 `CupertinoApp`、Cupertino 路由和平台交互，例如系统文本选择和文件选择。库缺少可用能力时，说明具体缺口与影响范围，再决定是否需要例外。
- 可使用 Flutter 基础组件组合布局，例如 `Row`、`Column`、`Stack`、`Text` 和 `Padding`。禁止用 `BackdropFilter`、`Opacity` 等手工复刻 Liquid Glass 效果。
- Skill 涉及其他版本或 Material 的示例时，以实际安装版本的公开 API 和本项目的界面约束为准。项目规则中提到的组件如已不可用，采用当前版本的官方等效 API，并保留原有布局、交互和语义。

## 全局主题

- 启动时在 `runApp()` 前完成 `LiquidGlassWidgets.initialize()`，通过 `LiquidGlassWidgets.wrap()` 统一应用级主题。
- 集中管理 `GlassThemeData`、`GlassStyle`、色彩、圆角、间距及渲染质量。业务页面复用共享样式和组件库的材质预设，禁止随意定义独立的玻璃材质参数。
- 所有页面支持亮色和暗色模式，沿用项目的纯黑、动态色和手动强调色设置。

## 布局与性能

- 页面优先使用 `GlassScaffold` 或项目封装的 `AppScaffold`。导航、工具栏、浮动控件及弹层优先使用 Glass 组件。
- 遵循 `liquid_glass_widgets` 的导航与内容分层：玻璃用于顶部栏、底部标签栏、浮动操作、交互控件和操作面板；滚动内容与分组列表使用可读的内容表面。表单字段使用各自的输入材质，所有表单去除外层装饰卡片背景。
- 遵循 Skill 的渲染性能规则，避免嵌套持续折射的玻璃层，避免在长列表中为列表项创建实时折射层。按设备能力选择 `GlassQuality`，保留低性能设备的渲染降级路径。

## 项目专用规则

- 应用及解锁入口使用 `CupertinoApp`。`lib/` 禁止导入或导出 Material 组件库，启动、加载、错误、解锁、弹窗、文本选择菜单和第三方默认界面也须满足运行组件树无 Material 控件。第三方依赖内部导入可保留；用明确参数覆盖其默认界面。共享语义色与文字样式使用 `AppStyle`，系统调色板或强调色经纯颜色运算映射，保留浅深色、纯黑、动态色及手动强调色。
- 页面及主要列表左右间距通常为 16 逻辑像素；卡片间距 16，内容卡片使用圆角 26 的连续曲线、内边距 16。根据内容和屏幕尺寸合理调整。
- 账户、备份与恢复、设置为一级底部标签页，保留各页局部状态；添加、编辑、扫码及设置详情通过独立路由进入。一级页面不显示返回按钮，系统返回优先回到账户页。
- 顶部栏沿用 `CustomAppBar`，高度 56、紧凑标题 17 号半粗体；浮动圆形按钮触控区至少 44×44。列表页面使用 `AppPageScrollView` / `AppPageList`，由同一个滚动控制器驱动大标题收起，并保留工具栏的滚动避让空间。
- 内容表面使用应用语义色 `surfaceContainerLow` / `onSurface`，次级信息使用 `onSurfaceVariant`；图标色块使用 `primary` / `onPrimary`。验证码数字块使用 `tertiary` / `onTertiary`。
- 验证码使用 VarelaRound 粗体和独立圆角数字块；其他文字遵循系统主题字体。服务名称、次级账号文字、操作图标保持清晰层级。
- 表单按官方 `inputs_page.dart` 的纵向字段组合使用 `GlassFormField`、`GlassTextField` 和 `GlassPicker`。所有表单去除外层装饰卡片背景，保留输入井、焦点和错误状态、功能性弹窗容器及独立提示。独立表单复用官方 input 材质预设与共享输入层，玻璃弹层内的输入井优先用 `GlassSurfaceStyle.solid` 避免叠加折射。账户表单保持 24 逻辑像素页面留白、16 字段间距及 56 高度的底部玻璃保存按钮，敏感字段使用原生 `GlassPasswordField` 和本地化语义。其他敏感字段保留至少 44×44 的显隐操作区。
- 分组列表使用 `GlassGroupedSection`、`GlassListTile` 及项目共享的 `AppGlassGroup`、`AppGlassListTile`。同类行沿用设置与备份的规格，包括 32×32 中性色图标底座、17 号图标、56 逻辑像素单行最小高度、原生分隔线与导航箭头。选择、展开和排序使用对应的控件，并允许长文案和大字号自然增高。
- 搜索使用 `GlassSearchBar`；一级底部使用 `GlassTabBar.searchable`，展开后浏览分类，聚焦后显示可复用、删除与清空的本地搜索历史，提交后进入独立结果页。历史加密存储、最多 20 条、不纳入备份。设置选项在可滚动的玻璃操作面板中选择。
- 列表根据可用宽度响应式排列，使用弹性滚动及安全区域；页面转场延续现有 Cupertino 风格。
- 操作反馈使用可滚动的 `GlassSheet`、`GlassDialog` 和 `GlassToast`，保留确认、取消与返回结果；折射面板内的持续按钮使用透明样式，避免重复折射。

## 界面验收

- 每次改动界面后运行 `flutter analyze`。检查可用 Glass 组件替换的视觉控件、主题一致性、布局溢出、交互状态和无障碍支持。用窄屏和宽屏截图检查实际 iOS 视觉层级。涉及原生渲染时优先使用模拟器或真机，记录未实测的平台及 Web 回退。
- 改动界面时运行 `test/no_material_ui_test.dart`，涉及启动、解锁、相机、拖动或安全遮挡时同时验证相关状态的无 Material 组件树断言。新增页面覆盖加载、空状态、错误、取消和成功反馈，适配深浅色、不同屏幕尺寸、无障碍语义及系统文字缩放。新增用户可见文案纳入现有本地化体系，缺失翻译使用明确的回退规则。
