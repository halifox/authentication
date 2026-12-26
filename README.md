<p align="center">
  <img src="assets/app_icon.png" alt="Authentication 应用图标" width="112" />
</p>

# Authentication

Authentication 是一款离线双因素认证工具。添加账户后，你可以在本机生成验证码，按工作、个人等分类查找账户，也可以通过加密备份把账户迁移到新设备。

[下载 v2.0.0](https://github.com/halifox/authentication/releases/tag/v2.0.0) · [更新日志](CHANGELOG.md) · [安全问题报告](SECURITY.md)

## 应用截图

| 按分类查看验证码 | 添加账户 | 备份与恢复 |
| :---: | :---: | :---: |
| ![工作分类下的三个示例账户和验证码倒计时](screenshots/accounts.webp) | ![扫码、导入二维码图片或手动输入密钥](screenshots/add.webp) | ![导出、恢复和自动备份入口](screenshots/backup.webp) |
| **深色模式** | **设置备份密码** | **验证码与外观设置** |
| ![深色模式下的工作账户列表](screenshots/dark-accounts.webp) | ![导出时输入并确认备份密码](screenshots/export.webp) | ![轻触复制、自动隐藏、分组与主题选项](screenshots/dark-settings.webp) |

截图来自 Android 模拟器，使用虚构账户和演示验证码。点击图片可查看大图。

## 安装与首次使用

在 [GitHub Releases](https://github.com/halifox/authentication/releases/latest) 中选择适合设备的文件。

| 文件 | 用途 |
| --- | --- |
| [app-release.apk](https://github.com/halifox/authentication/releases/download/v2.0.0/app-release.apk) | 已签名，适合在 Android ARM64 设备上直接安装。 |
| [app-release.aab](https://github.com/halifox/authentication/releases/download/v2.0.0/app-release.aab) | 已签名，供 Google Play 分发使用。 |
| [authentication-ios-unsigned.ipa](https://github.com/halifox/authentication/releases/download/v2.0.0/authentication-ios-unsigned.ipa) | iOS 未签名构建，安装前需要自行签名。 |

### iOS 安装

1. 从 [GitHub Releases](https://github.com/halifox/authentication/releases/latest) 下载未签名的 `authentication-ios-unsigned.ipa`。
2. 首次使用 SideStore 时，按 [SideStore 官方安装教程](https://docs.sidestore.io/docs/installation/install) 完成配置。
3. 打开 SideStore，在 **My Apps → +** 中选择下载的 IPA，完成签名和安装。使用免费 Apple 账号时，通常需要每 7 天在 SideStore 中刷新一次签名。

### 添加第一个账户

1. 在目标网站的安全设置中启用双因素认证，选择验证器应用，保存网站提供的恢复码。
2. 在「账户」页轻触右上角的「＋」，扫描二维码、导入二维码图片，或选择「输入密钥」。扫码需要相机权限。
3. 将生成的验证码填回网站，完成验证。换机时，先确认新设备上的验证码能登录，再移除旧设备上的账户。

## 账户管理

- **生成验证码**。支持基于时间的 TOTP（RFC 6238）和基于计数器的 HOTP（RFC 4226），也支持部分服务专用的验证码格式。手动添加时，请按服务提供的参数选择类型、算法和位数。
- **查找账户**。按发行方或账户名搜索，用分类筛选工作和个人账户。一个账户可以加入多个分类。删除分类会保留账户。
- **调整显示**。在「设置」里选择轻触显示或复制、验证码分组、自动隐藏时间和账户视图。主题可跟随系统，也可手动选择浅色、深色或纯黑。

## 备份与换机

1. **在旧设备导出**。打开「备份 → 导出应用备份」，输入并确认备份密码。将文件保存到新设备可以访问的位置。Web 端请确认浏览器已完成下载。
2. **在新设备恢复**。打开「备份 → 恢复应用备份」，选择文件，输入导出时的密码，核对新增和更新的账户数量后再确认。发行方与账户名都相同的条目会被更新。备份中包含的分类按名称合并，导入账户的分类会被替换，设置和默认分类也可能随之恢复。
3. **核对结果**。检查账户、分类和设置，并用新设备上的验证码实际登录。请保留可用的备份和恢复码，直到完成验证。

从其他应用迁移时，打开「备份 → 导入其他格式」选择对应文件类型。只有部分格式和版本受支持，具体范围见[功能清单](FEATURE_PARITY.md)。Android、Windows 和 Linux 还可在「备份 → 自动备份」中配置本地备份。

**备份密码留空会导出包含全部账户密钥的明文文件。** 包含密钥的二维码、HTML 和 URI 列表也应当作敏感凭据保管。使用应用密码导出的加密备份始终需要导出时的密码，即使后来修改了应用密码。

## 数据安全与平台限制

本项目处于实验阶段，尚未经独立安全审计。请单独保存服务商提供的恢复码。应用密码和备份密码都无法找回。

账户密钥使用 AES-GCM 加密，设备密钥由平台安全存储管理。设置应用密码后，密码会保护设备密钥。恢复数据需要可用的设备密钥或独立备份。新版使用独立数据库，旧版数据不会自动迁移。旧数据库、SQLite 日志、系统备份或存储介质中可能仍有历史明文。设备被控制、运行时内存被读取或构建环境受损时，本地加密的保护有限。

| 平台 | 支持范围与限制 |
| --- | --- |
| Android | 支持扫码、屏幕保护和本地自动备份。系统自动备份已禁用，卸载前请导出并验证备份。 |
| iOS | 提供未签名 IPA，签名、安装和恢复流程仍需真机验证。 |
| Windows、Linux、macOS | 可从源码构建。Linux 需要 libsecret 和可用的 Secret Service。各桌面平台仍需分别验证安全存储与文件恢复。 |
| Web | 需要 HTTPS 或 localhost。浏览器存储依赖站点环境，清除站点数据前请先备份。 |
| Wear OS | 暂无配套应用。 |

## 本地开发

项目要求 Flutter 3.47 或更高版本，GitHub Actions 使用 Flutter 3.47.6。安装 Flutter 和目标平台工具链后，在仓库根目录运行以下命令。

~~~sh
flutter pub get
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter run
~~~

账户和验证码逻辑位于 lib/otp，数据库与设备密钥由 lib/storage 管理，备份和导入格式位于 lib/backup。页面、共享组件和路由分别位于 lib/screens、lib/widgets 和 lib/router。应用通过 hooks_riverpod 观察状态。修改 Drift 数据表后，运行 dart run build_runner build 更新生成代码。

Web 数据库使用 web/drift_worker.js 和 web/sqlite3.wasm。更新 drift 或 sqlite3 时请同步更新这两个文件，并验证浏览器中的建库、重启和备份恢复。

## 构建与发布

[Release Please](.github/workflows/release-please.yml) 根据 master 上的 Conventional Commits 维护版本 PR 和更新日志。合并版本 PR 后，工作流会创建 GitHub Release 并调用[打包工作流](.github/workflows/build.yml)。推送版本标签也会触发打包。手动运行时，填写已有发布标签可上传附件，留空只构建。

发布工作流在六个平台构建成功后上传以下附件。桌面 ZIP 应完整解压，保留可执行文件旁的运行库和资源。

| 平台 | 发布附件与运行条件 |
| --- | --- |
| Android | 签名的 ARM64 APK 和可用于 Google Play 的签名 AAB。 |
| iOS | 未签名 IPA，需要自行签名。 |
| Windows | `authentication-windows-x64.zip`，解压后运行 `authentication.exe`。 |
| macOS | `authentication-macos.zip`，包含 `authentication.app`，未做 Developer ID 签名或公证。 |
| Linux | `authentication-linux-x64.zip`，解压后运行 `./authentication`。需要 GTK 3、libsecret 和可用的 Secret Service。 |
| Web | `authentication-web.zip`，解压后部署到 HTTPS 站点根目录，或通过 localhost 提供服务。 |

启用自动发布前，在 GitHub Actions 设置中允许工作流创建和批准 Pull Request，并配置以下仓库 Secrets。

- ANDROID_KEYSTORE_BASE64 为签名密钥库文件的 Base64 内容。
- ANDROID_KEYSTORE_PASSWORD 为密钥库密码。
- ANDROID_KEY_ALIAS 为签名密钥别名。
- ANDROID_KEY_PASSWORD 为签名密钥密码。

本地构建 Android Release 时，可在 android/key.properties 配置 storeFile、storePassword、keyAlias 和 keyPassword。storeFile 相对于 android 目录。请沿用已有安装包的签名密钥，以便覆盖安装。密钥文件和配置应保留在仓库外或由 Git 忽略。

## 致谢

感谢 [dart-otp](https://github.com/daegalus/dart-otp)、[motp](https://github.com/elliotwutingfeng/motp)、[Simple Icons](https://simpleicons.org/)、[Drift](https://pub.dev/packages/drift)、[mobile_scanner](https://github.com/juliansteenbakker/mobile_scanner)、[dynamic_color](https://pub.dev/packages/dynamic_color) 和 [liquid_glass_widgets](https://pub.dev/packages/liquid_glass_widgets) 等开源项目。

## 许可证

[GPL-3.0](LICENSE)
