<div align="center">

<img src="assets/app_icon.png" alt="Authentication 应用图标" width="128" />

# Authentication

离线双因素认证工具，采用 Liquid Glass 界面，支持账户分类和加密备份。

[![Flutter](https://img.shields.io/badge/Flutter-3.47%2B-02569B)](#从源码运行与构建)
[![GitHub Release](https://img.shields.io/github/v/release/halifox/authentication)](https://github.com/halifox/authentication/releases/latest)
[![GPL-3.0](https://img.shields.io/badge/License-GPL--3.0-lightgrey)](LICENSE)

[功能](#功能概览) · [预览](#界面预览) · [安装](#安装) · [使用](#使用说明与限制) · [构建](#从源码运行与构建) · [隐私](#数据与隐私) · [贡献](#参与贡献)

</div>

> [!IMPORTANT]
> 本项目尚未经独立安全审计。请保留服务商提供的恢复码，卸载或更换设备前请导出加密备份并验证可恢复。

## 功能概览

- 在本机生成基于时间的 TOTP（RFC 6238）和基于计数器的 HOTP（RFC 4226）。
- 扫描二维码、导入二维码图片或输入密钥来添加账户。
- 按发行方或账户名搜索，用分类组织账户，按名称、复制次数或自定义顺序排列。
- 调整验证码分组、显示与复制行为，选择浅色、深色或纯黑主题。
- 通过加密备份迁移账户、分类和设置，或从受支持的文件格式导入账户。兼容范围见[功能清单](FEATURE_PARITY.md)。

## 界面预览

<div align="center">
  <img src="screenshots/accounts.webp" alt="工作分类的验证码列表" width="30%" />
  <img src="screenshots/add.webp" alt="扫码、导入二维码图片和输入密钥" width="30%" />
  <img src="screenshots/backup.webp" alt="备份与恢复" width="30%" />
  <img src="screenshots/dark-accounts.webp" alt="深色模式下的账户列表" width="30%" />
  <img src="screenshots/export.webp" alt="导出时设置备份密码" width="30%" />
  <img src="screenshots/dark-settings.webp" alt="验证码和外观设置" width="30%" />
</div>

截图来自 Android 模拟器，使用虚构账户和演示验证码。

## 安装

从 [GitHub Releases](https://github.com/halifox/authentication/releases/latest) 下载对应附件。下列文件名中的 {version} 对应发布标签去掉 v 后的版本号。各版本改动见[更新日志](CHANGELOG.md)。

### Android

下载 `authentication-android-arm64-{version}.apk`，打开后按系统提示安装。APK 已签名，适用于 ARM64 设备。`authentication-android-arm64-{version}.aab` 用于 Google Play 分发。

### iOS

下载未签名的 `authentication-ios-arm64-unsigned-{version}.ipa`，使用 SideStore 安装。

首次使用请按 [SideStore 官方安装教程](https://docs.sidestore.io/docs/installation/install)完成配置，再到 SideStore 的 **My Apps → +** 选择下载的 IPA。使用免费 Apple 账号时，通常需要每 7 天刷新一次签名。

### Windows

完整解压 `authentication-windows-x64-{version}.zip`，再运行 `authentication.exe`。请将运行库和资源保留在解压后的目录中。

### macOS

解压 `authentication-macos-universal-{version}.zip`，打开其中的 `authentication.app`。发布包未经 Developer ID 签名和公证，可能受到 macOS Gatekeeper 限制。

### Linux

完整解压 `authentication-linux-x64-{version}.zip`，在解压目录运行 `./authentication`。系统需要 GTK 3、libsecret 和可用的 Secret Service。

### Web

将 `authentication-web-{version}.zip` 完整解压到 HTTPS 站点的根目录。也可以通过 localhost 启动静态服务器进行本地使用。

## 使用说明与限制

### 添加账户

1. 在目标网站启用双因素认证，选择验证器应用并保存恢复码。
2. 在 Authentication 的「账户」页点击右上角的「＋」，扫描二维码、导入二维码图片或手动输入密钥。扫码需要相机权限。
3. 将应用生成的验证码填回网站，完成验证。

### 备份与换机

1. 在旧设备打开「备份 → 导出应用备份」，填写备份密码并保存文件。Web 端请确认下载已完成。
2. 在新设备打开「备份 → 恢复应用备份」，选择文件，输入导出时的密码，核对新增和更新数量后确认。发行方和账户名都相同的条目会更新。备份中的分类会按名称合并，设置和默认分类也可能随之恢复。
3. 核对账户、分类和设置，并用新设备的验证码实际登录成功后，再移除旧设备上的账户。

从其他应用迁移时，使用「备份 → 导入其他格式」选择文件。Android、Windows 和 Linux 支持本地自动备份。各平台的扫码、文件选择与安全存储能力有所不同，发布构建已覆盖六个平台，安装和恢复仍需逐平台实机验证。Wear OS 暂无配套应用。

## 从源码运行与构建

### 环境要求

- Flutter 3.47 或更高版本，Dart 版本以 [pubspec.yaml](pubspec.yaml) 为准。GitHub Actions 使用 Flutter 3.47.6。
- 安装目标平台工具链。Android 需要 Android SDK 和 Java 17，iOS 与 macOS 需要 macOS 和 Xcode，Windows 需要 Visual Studio 的 C++ 桌面开发工具，Linux 需要 GTK 3、libsecret 和 Flutter Linux 构建工具。

### 获取并运行

~~~sh
git clone https://github.com/halifox/authentication.git
cd authentication
flutter pub get
flutter run
~~~

仓库已包含生成代码。修改 Drift 数据表后运行 `dart run build_runner build`。更新 drift 或 sqlite3 时，请同步更新 `web/drift_worker.js` 和 `web/sqlite3.wasm`，并验证浏览器中的建库、重启和备份恢复。

### 构建安装包

~~~sh
flutter build apk --release --target-platform android-arm64
flutter build appbundle --release
flutter build ios --release --no-codesign
flutter build macos --release
flutter build windows --release
flutter build linux --release
flutter build web --release
~~~

按目标平台选用命令。Android 发布构建需在 `android/key.properties` 配置 `storeFile`、`storePassword`、`keyAlias` 和 `keyPassword`。`storeFile` 相对于 `android` 目录。覆盖安装须沿用原签名密钥。iOS 的未签名应用由发布工作流打包为 IPA。

每次合并到 `master` 后，[打包工作流](.github/workflows/build.yml) 会按 UTC 分配 `vYYYY.M.PATCH` 格式的 CalVer 版本。月份不补零，当月没有版本标签时修订号从 0 开始，否则在当月最大修订号上加 1。六个平台构建且全部附件校验通过后，工作流会自动创建标签和 GitHub Release。附件名包含版本号，例如 `authentication-linux-x64-2026.12.0.zip` 和 `authentication-macos-universal-2026.12.0.zip`。推送 CalVer 标签也可触发发布。手动运行时可填写已有 CalVer 标签发布附件，留空时使用 `pubspec.yaml` 中的版本仅构建。

### 技术栈

- 界面使用 Flutter、Cupertino 和 liquid_glass_widgets。
- 状态管理使用 Riverpod 和 Flutter Hooks。
- 本地数据使用 Drift 和 SQLite，密钥通过平台安全存储管理。

## 数据与隐私

验证码生成、账户管理和本地备份可以离线使用。账户密钥使用 AES-GCM 加密，设备密钥由平台安全存储管理。可设置应用密码保护设备密钥。Android 系统自动备份已关闭，Web 数据保存在浏览器中。卸载应用或清除站点数据前请先导出备份。

**备份密码留空会导出包含全部账户密钥的明文文件。** 包含密钥的二维码、HTML 和 URI 列表也需要妥善保管。应用密码和备份密码均无法找回。使用应用密码导出的备份需要输入导出当时的密码。

新版使用独立数据库，旧版账户需要通过备份迁移。旧数据库、SQLite 日志、系统备份或存储介质中可能仍留有历史明文。设备或运行环境被控制时，本地加密的保护有限。

## 许可证与第三方依赖

项目源代码采用 [GPL-3.0](LICENSE)。第三方依赖遵循各自许可证，依赖列表见 [pubspec.yaml](pubspec.yaml)，也可在应用的「关于」页面查看开源许可。

## 参与贡献

欢迎通过 [GitHub Issues](https://github.com/halifox/authentication/issues) 反馈问题或提出建议，也欢迎提交 Pull Request。开始修改前，请阅读[协作指南](AGENTS.md)。

反馈问题时请附上应用版本、设备平台、复现步骤和实际现象。分享日志或截图前，请移除账户密钥、验证码、密码和个人信息。安全问题请按[安全政策](SECURITY.md)私下报告。
