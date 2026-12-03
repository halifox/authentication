# DESIGN.md — Liquid Glass for Flutter

> 项目设计规范 · 基于 Apple HIG 的独立适配，非 Apple 官方发布文件。
> 适用范围：所有 Flutter 页面、公共组件及 UI 重构。组件库：`liquid_glass_widgets`。

## 1. Design direction / 设计方向

内容优先、层级明确、交互自然。玻璃是功能材质，不是装饰主题。界面应保持克制、轻盈、清晰，并在不同背景和设备上维持一致的操作体验。

## 2. Materials / 材质

- 将导航和主要操作组织为独立的前景层；正文、列表、图片和数据留在内容层。
- 默认使用 regular 类型的玻璃；clear 仅用于需要突出照片、视频等丰富背景的场景，并验证对比度。
- 避免玻璃叠玻璃；同一玻璃容器内部优先使用普通填充或图标。
- 滑块、开关等内容区控件可以在交互时呈现玻璃反馈。
- 背景较亮且透明控件难以辨认时，增加局部遮罩；不得牺牲内容可读性。

## 3. Component policy / 组件策略（Flutter 项目约定）

- MUST：全局优先采用 `liquid_glass_widgets` 提供的语义对应组件。
- MUST：实现前检查 pubspec.lock、实际组件 API 和组件库 Skill；不得猜测类名或参数。
- MUST：统一应用级主题，集中维护材质和视觉 token；业务页面不得随意覆盖。
- SHOULD：导航栏、工具栏、按钮、菜单、弹窗、搜索、开关等优先使用库内实现。
- MAY：使用 Flutter 原生 Text、Row、Column、Stack、Padding、滚动容器等基础能力；内容卡片和列表不要求玻璃材质。
- MUST NOT：存在合适库组件时另造同类视觉控件，或使用 BackdropFilter 模拟一套平行玻璃系统。
- 例外：库缺少能力、平台兼容性、无障碍或性能要求时，可使用原生或统一封装组件，并记录原因。

## 4. Layout & navigation / 布局与导航

- 保持内容与操作区域的视觉区分；浮动导航不能遮挡重要内容或最后一条列表项。
- 处理安全区、键盘、横竖屏、窗口尺寸变化和滚动边缘。
- 同级操作保持稳定位置；使用可预测的返回、关闭、搜索和确认行为。
- 相关控件合理分组，避免拥挤；圆角与容器形状协调，不强制所有元素使用胶囊形状。

## 5. Design tokens / 设计变量（项目建议，非 Apple 固定数值）

| Token | 默认策略 |
| --- | --- |
| background / surface | 跟随全局亮暗主题，内容面保持稳定 |
| text.primary / secondary | 语义化前景色，随背景调整 |
| accent | 单一项目主色，具体色值由品牌决定 |
| success / warning / error | 语义状态色，配合文字或图标 |
| spacing | 4、8、12、16、24、32 logical px |
| radius | 优先库主题默认值；按控件尺寸与容器关系调整 |
| glass.material | regular 优先，clear 按场景启用 |
| glass.quality | 按设备能力和实测性能选择 |
| typography | 平台默认字体及语义字号，支持系统文字缩放 |
| touch.target | 移动端建议至少 48×48 logical px |

不在业务代码中硬编码玻璃折射、模糊、透明度或高光参数。优先复用组件库预设；品牌色、字体和材质参数待项目确认。

## 6. Typography, color & icons / 字体、颜色与图标

- 使用标题、正文、辅助说明等语义层级；避免以大量粗体或低对比文字制造层次。
- 使用一致的图标家族，图标尺寸和视觉重量协调；不明确的操作提供文字或语义标签。
- 强调色用于关键操作、选中状态或品牌表达，不为每个玻璃控件着色。
- 同时检查亮色、暗色及复杂背景下的文字、图标、分隔线和状态反馈。

## 7. Motion & interaction / 动效与交互

- 优先复用库内交互动画，保持按压、选中、展开、关闭等状态连续。
- 动效用于表达状态变化和空间关系，不使用持续装饰动画干扰阅读。
- 尊重减少动态效果设置；提供等价的低动效体验。
- 明确处理默认、按压、焦点、选中、禁用、加载和错误状态。

## 8. Accessibility / 无障碍

- 支持系统文字缩放、屏幕阅读器、键盘焦点及合理的语义顺序。
- 不能仅依靠颜色或透明度传达状态。
- 为减少透明度、高对比度等需求提供更不透明的材质或等价回退；具体平台能力需验证。
- 项目验收建议：普通文字对比度至少 4.5:1，大文字至少 3:1；动态背景应检查最不利场景。

## 9. Performance / 性能（Flutter 项目约定）

- 避免在长列表中为每个项目创建实时折射效果。
- 优先复用库支持的渲染分组、质量预设与降级机制，以实际版本文档为准。
- 使用 profile 模式和真机验证滚动、转场、键盘及复杂背景场景；以设备刷新率对应的帧预算为目标。
- 性能不足时先减少效果复杂度，而非移除必要交互或降低文字清晰度。

## 10. Migration / 渐进迁移

1. 盘点现有视觉组件及全局主题，确认依赖版本。
2. 建立统一主题与公共组件入口。
3. 优先迁移导航、工具栏、弹窗及高频交互控件。
4. 逐步迁移业务页面，保留原有业务行为、路由和状态管理。
5. 清理重复样式与无用封装；记录尚未迁移的组件及原因。

## 11. Acceptance checklist / 验收清单

- [ ] 使用库中真实存在且适用的组件，主题来源统一。
- [ ] 内容层与功能层清晰，没有无意义的玻璃堆叠。
- [ ] 亮暗模式、复杂背景、滚动边缘及文字缩放均可读。
- [ ] 安全区、键盘、导航和触控区域正确。
- [ ] 无障碍语义、减少动效及材质回退经过检查。
- [ ] `flutter analyze` 与相关测试通过；模拟器截图和真机性能已检查，或明确记录未验证项。

## 12. AI workflow / AI 执行规则

每次修改 UI 前读取本文件、项目 AGENTS.md 和已安装的组件库 Skill。先复用，再组合，最后才新增公共组件。发现规范冲突时，以可用性、无障碍、实际 API 和明确的项目需求为准，并说明例外。不得为了迁移视觉组件而擅自改变业务逻辑。

## References / 官方依据

- Apple HIG — Materials: https://developer.apple.com/design/human-interface-guidelines/materials
- Apple — Liquid Glass: https://developer.apple.com/documentation/technologyoverviews/liquid-glass
- Apple — Adopting Liquid Glass: https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass
- Apple WWDC25 — Meet Liquid Glass: https://developer.apple.com/videos/play/wwdc2025/219/
- Flutter component library: https://pub.dev/packages/liquid_glass_widgets

Apple 资料提供设计方向；本文件中的 Flutter 组件策略、迁移流程、数值 token 和验收规则属于项目适配建议，不是 Apple 官方规定。未检查实际项目或依赖版本，实施前须验证。
