import 'package:authentication/backup/automatic_backup.dart';
import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/storage/device_key_store.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart' show HookConsumerWidget;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 设置项的数据模型。
class SettingsItemModel {
  /// 创建一个设置项模型。
  /// [label] 设置项名称。
  /// [value] 当前布尔值状态。
  /// [onTap] 切换状态时的回调。
  const SettingsItemModel({
    required this.label,
    required this.value,
    required this.onTap,
  });

  /// 标签名称
  final String label;

  /// 布尔值
  final bool value;

  /// 点击回调
  final VoidCallback onTap;
}

/// 设置页面，用于配置应用的全局偏好（如点击显示验证码、点击复制等）。
class SettingsScreen extends ConsumerWidget {
  /// 创建设置页面。
  const SettingsScreen({super.key, this.root = false});

  final bool root;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(settingsProvider);
    final integerSettings = ref.watch(integerSettingsProvider);
    final busy = ref.watch(settingsOperationsProvider).isLoading;
    Widget loadState({String? message}) => AppPageScrollView(
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: message == null
                ? const GlassProgressIndicator.circular()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      AppButton(
                        onPressed: () {
                          ref.invalidate(settingsProvider);
                          ref.invalidate(integerSettingsProvider);
                        },
                        child: Text(l10n.screenProtectionRetry),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
    ref.listen(settingsOperationsProvider, (previous, next) {
      if (next.hasError &&
          context.mounted &&
          ModalRoute.isCurrentOf(context) != false) {
        showAppToast(context, l10n.saveFailed);
      }
    });
    final isShowCaptchaOnTap = ref.watch(isShowCaptchaOnTapProvider);
    final isCopyCaptchaOnTap = ref.watch(isCopyCaptchaOnTapProvider);
    final showAccountName = ref.watch(showAccountNameProvider);
    final advanceHotp = settings.value?[advanceHotpOnCopyKey] ?? false;
    final dynamicColor = settings.value?[dynamicColorKey] ?? true;
    final systemCodeFont = settings.value?[systemCodeFontKey] ?? false;
    final screenSupported = ref.watch(screenProtectionSupportedProvider);
    final screenProtected = settings.value?[screenProtectionKey] ?? true;
    final Map<String, SettingsItemModel> options = {
      showCaptchaOnTapKey: SettingsItemModel(
        label: AppLocalizations.of(context)!.showCaptchaOnTap,
        value: isShowCaptchaOnTap,
        onTap: () => ref
            .read(settingsOperationsProvider.notifier)
            .update(showCaptchaOnTapKey, !isShowCaptchaOnTap),
      ),
      copyCaptchaOnTapKey: SettingsItemModel(
        label: AppLocalizations.of(context)!.copyCaptchaOnTap,
        value: isCopyCaptchaOnTap,
        onTap: () => ref
            .read(settingsOperationsProvider.notifier)
            .update(copyCaptchaOnTapKey, !isCopyCaptchaOnTap),
      ),
      showAccountNameKey: SettingsItemModel(
        label: l10n.showAccountName,
        value: showAccountName,
        onTap: () => ref
            .read(settingsOperationsProvider.notifier)
            .update(showAccountNameKey, !showAccountName),
      ),
      advanceHotpOnCopyKey: SettingsItemModel(
        label: l10n.advanceHotpOnCopy,
        value: advanceHotp,
        onTap: () => ref
            .read(settingsOperationsProvider.notifier)
            .update(advanceHotpOnCopyKey, !advanceHotp),
      ),
      dynamicColorKey: SettingsItemModel(
        label: l10n.dynamicColor,
        value: dynamicColor,
        onTap: () => ref
            .read(settingsOperationsProvider.notifier)
            .update(dynamicColorKey, !dynamicColor),
      ),
      systemCodeFontKey: SettingsItemModel(
        label: l10n.systemCodeFont,
        value: systemCodeFont,
        onTap: () => ref
            .read(settingsOperationsProvider.notifier)
            .update(systemCodeFontKey, !systemCodeFont),
      ),
      if (screenSupported)
        screenProtectionKey: SettingsItemModel(
          label: l10n.screenProtection,
          value: screenProtected,
          onTap: () => ref
              .read(settingsOperationsProvider.notifier)
              .update(screenProtectionKey, !screenProtected),
        ),
    };

    return AppScaffold(
      embedded: root,
      largeTitle: true,
      appBar: CustomAppBar(
        title: l10n.settings,
        leftIcon: root ? null : CupertinoIcons.back,
      ),
      body: settings.when(
        loading: () => loadState(),
        error: (_, _) => loadState(message: l10n.settingsLoadError),
        data: (_) => integerSettings.when(
          loading: () => loadState(),
          error: (_, _) => loadState(message: l10n.settingsLoadError),
          data: (values) {
            Widget choice(String settingKey) => AppChoiceTile<int>(
              key: ValueKey(settingKey),
              label: settingKey == hideCodeAfterKey
                  ? l10n.hideCodeAfter
                  : l10n.codeGrouping,
              value: values[settingKey] ?? 0,
              options: switch (settingKey) {
                hideCodeAfterKey => {
                  0: l10n.never,
                  for (final seconds in hideCodeDelayOptions.skip(1))
                    seconds: l10n.seconds(seconds),
                },
                _ => {
                  0: l10n.groupNone,
                  for (final n in [2, 3, 4]) n: l10n.groupEvery(n),
                  5: l10n.groupHalves,
                  6: l10n.groupThirds,
                },
              },
              onChanged: busy
                  ? null
                  : (value) => ref
                        .read(settingsOperationsProvider.notifier)
                        .updateInteger(settingKey, value),
            );

            SettingsItemModel option(String key) => options[key]!;

            Widget link(String title, String route, IconData icon) =>
                AppGlassListTile(
                  label: title,
                  icon: icon,
                  showChevron: true,
                  onTap: () => Navigator.pushNamed(context, route),
                );

            final codes = AppGlassGroup(
              header: Text(l10n.settingsCodes),
              children: [
                for (final key in [
                  showCaptchaOnTapKey,
                  copyCaptchaOnTapKey,
                  showAccountNameKey,
                  advanceHotpOnCopyKey,
                ])
                  SettingsSwitchTile(option: option(key), enabled: !busy),
                choice(hideCodeAfterKey),
                choice(codeGroupingKey),
              ],
            );
            final appearance = AppGlassGroup(
              header: Text(l10n.settingsAppearance),
              children: [
                SettingsSwitchTile(
                  option: option(dynamicColorKey),
                  enabled: !busy,
                ),
                SettingsSwitchTile(
                  option: option(systemCodeFontKey),
                  enabled: !busy,
                ),
                for (final setting in AppearanceSetting.values)
                  AppGlassListTile(
                    key: ValueKey(setting.key),
                    label: setting.title(l10n),
                    subtitle: Text(
                      setting.options(l10n)[values[setting.key] ?? 0]!,
                    ),
                    showChevron: true,
                    onTap: () => Navigator.pushNamed(context, setting.route),
                  ),
              ],
            );
            final data = AppGlassGroup(
              header: Text(l10n.settingsData),
              children: [
                link(
                  l10n.backupHubTitle,
                  AppRoutes.backupHub,
                  CupertinoIcons.archivebox,
                ),
                link(
                  l10n.categories,
                  AppRoutes.categories,
                  CupertinoIcons.folder,
                ),
              ],
            );
            final security = AppGlassGroup(
              header: Text(l10n.settingsSecurity),
              children: [
                link(
                  l10n.passwordTitle,
                  AppRoutes.password,
                  CupertinoIcons.lock,
                ),
                if (screenSupported)
                  SettingsSwitchTile(
                    option: option(screenProtectionKey),
                    enabled: !busy,
                  )
                else
                  AppGlassListTile(label: l10n.screenProtectionUnsupported),
              ],
            );
            final help = AppGlassGroup(
              header: Text(l10n.settingsHelp),
              children: [
                link(l10n.userGuide, AppRoutes.userGuide, CupertinoIcons.book),
                link(
                  l10n.migrationGuides,
                  AppRoutes.migrationGuides,
                  CupertinoIcons.arrow_right_arrow_left,
                ),
                link(
                  l10n.aboutApp,
                  AppRoutes.about,
                  CupertinoIcons.info_circle,
                ),
              ],
            );
            return AppPageScrollView(
              maxWidth: 1000,
              slivers: [
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final textScale = MediaQuery.textScalerOf(context)
                        .scale(16);
                    if (constraints.crossAxisExtent < 780 || textScale > 20) {
                      return SliverList.list(
                        children: [codes, appearance, data, security, help]
                            .expand(
                              (group) => [group, const SizedBox(height: 16)],
                            )
                            .toList(),
                      );
                    }
                    return SliverToBoxAdapter(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                codes,
                                const SizedBox(height: 16),
                                security,
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              children: [
                                appearance,
                                const SizedBox(height: 16),
                                data,
                                const SizedBox(height: 16),
                                help,
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

enum AppearanceSetting {
  theme(themeModeKey, AppRoutes.settingsTheme),
  accent(accentColorKey, AppRoutes.settingsAccent),
  language(languageKey, AppRoutes.settingsLanguage),
  accountView(accountViewKey, AppRoutes.settingsAccountView);

  const AppearanceSetting(this.key, this.route);

  final String key;
  final String route;

  String title(AppLocalizations l10n) => switch (this) {
    theme => l10n.themeChoice,
    accent => l10n.accentChoice,
    language => l10n.languageChoice,
    accountView => l10n.accountView,
  };

  Map<int, String> options(AppLocalizations l10n) => switch (this) {
    theme => {
      0: l10n.themeSystem,
      1: l10n.themeLight,
      2: l10n.themeDark,
      3: l10n.themeBlack,
      4: l10n.themeSystemBlack,
    },
    accent => {
      0: l10n.accentDefault,
      1: l10n.accentRed,
      2: l10n.accentOrange,
      3: l10n.accentGreen,
      4: l10n.accentTeal,
      5: l10n.accentBlue,
      6: l10n.accentIndigo,
      7: l10n.accentPink,
    },
    language => {
      0: l10n.languageSystem,
      for (final (index, name) in languageNames.indexed) index + 1: name,
    },
    accountView => {
      0: l10n.viewDefault,
      1: l10n.viewCompact,
      2: l10n.viewTiles,
    },
  };
}

class AppearanceSettingsScreen extends ConsumerWidget {
  const AppearanceSettingsScreen(this.setting, {super.key});

  final AppearanceSetting setting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final values = ref.watch(integerSettingsProvider);
    final busy = ref.watch(settingsOperationsProvider).isLoading;
    final colors = AppStyle.of(context).colorScheme;
    final isAccent = setting == AppearanceSetting.accent;
    final dynamicEnabled =
        isAccent &&
        (ref.watch(settingsProvider).value?[dynamicColorKey] ?? true);

    ref.listen(settingsOperationsProvider, (_, next) {
      if (next.hasError &&
          context.mounted &&
          ModalRoute.isCurrentOf(context) != false) {
        showAppToast(context, AppLocalizations.of(context)!.saveFailed);
      }
    });

    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(title: setting.title(l10n)),
      body: AppPageScrollView(
        maxWidth: 560,
        slivers: [
          values.when(
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: GlassProgressIndicator.circular()),
            ),
            error: (_, _) => SliverToBoxAdapter(
              child: Column(
                children: [
                  Text(l10n.settingsLoadError, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  AppButton(
                    onPressed: () => ref.invalidate(integerSettingsProvider),
                    child: Text(l10n.screenProtectionRetry),
                  ),
                ],
              ),
            ),
            data: (settings) {
              final selected = settings[setting.key] ?? 0;
              return SliverToBoxAdapter(
                child: AppGlassGroup(
                  children: [
                    for (final MapEntry(key: value, value: label)
                        in setting.options(l10n).entries)
                      GlassListTile(
                        key: ValueKey(value),
                        leading: isAccent
                            ? Icon(
                                CupertinoIcons.circle_fill,
                                color: appColorScheme(
                                  colors.brightness,
                                  null,
                                  value,
                                  false,
                                ).primary,
                              )
                            : null,
                        title: Text(label),
                        trailing: value == selected
                            ? Icon(
                                CupertinoIcons.check_mark,
                                color: colors.primary,
                                size: 18,
                              )
                            : null,
                        semanticsChecked: value == selected,
                        onTap: busy
                            ? null
                            : () {
                                if (value == selected && !dynamicEnabled) {
                                  return;
                                }
                                final operations = ref.read(
                                  settingsOperationsProvider.notifier,
                                );
                                if (isAccent) {
                                  operations.updateManualAccent(value);
                                } else {
                                  operations.updateInteger(setting.key, value);
                                }
                              },
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class PasswordScreen extends HookConsumerWidget {
  const PasswordScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final style = AppStyle.of(context);
    final enabled = ref.watch(passwordEnabledProvider);
    final operation = ref.watch(passwordOperationsProvider);
    final integerSettings = ref.watch(integerSettingsProvider);
    ref.listen(settingsOperationsProvider, (previous, next) {
      if (next.hasError && context.mounted) {
        showAppToast(context, l10n.saveFailed);
      }
    });
    final current = useTextEditingController();
    final next = useTextEditingController();
    final confirmation = useTextEditingController();
    final hidden = useState(true);
    useListenable(current);
    useListenable(next);
    useListenable(confirmation);
    final canRemove = !operation.isLoading && current.text.isNotEmpty;

    Future<void> change(bool remove) async {
      if (remove) {
        final confirmed = await showCupertinoDialog<bool>(
          barrierDismissible: true,
          context: context,
          builder: (context) => AppDialog(
            title: l10n.passwordRemove,
            content: Text(l10n.passwordRemoveWarning),
            actions: [
              GlassDialogAction(
                onPressed: () => Navigator.pop(context, false),
                label: l10n.cancel,
              ),
              GlassDialogAction(
                onPressed: () => Navigator.pop(context, true),
                label: l10n.passwordRemove,
                isDestructive: true,
              ),
            ],
          ),
        );
        if (confirmed != true || !context.mounted) return;
      }
      final success = await ref
          .read(passwordOperationsProvider.notifier)
          .change(
            currentPassword: enabled.value == true ? current.text : null,
            newPassword: remove ? null : next.text,
          );
      if (!context.mounted) return;
      final error = ref.read(passwordOperationsProvider).error;
      final cleanupFailed = error is KeyChangeCleanupFailed;
      if (success || cleanupFailed) {
        current.clear();
        next.clear();
        confirmation.clear();
      }
      showAppToast(
        context,
        success
            ? l10n.passwordSaved
            : cleanupFailed
            ? l10n.passwordCleanupFailed
            : l10n.passwordFailed,
      );
    }

    return AppScaffold(
      appBar: CustomAppBar(title: l10n.passwordTitle),
      body: enabled.when(
        loading: () => const Center(child: GlassProgressIndicator.circular()),
        error: (_, _) => AppPageList(
          children: [
            AppGlassCard(child: Text(l10n.passwordFailed)),
            const SizedBox(height: 16),
            Center(
              child: AppButton(
                onPressed: () => ref.invalidate(passwordEnabledProvider),
                child: Text(l10n.screenProtectionRetry),
              ),
            ),
          ],
        ),
        data: (hasPassword) => AppPageList(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 16),
              child: Text(l10n.passwordIntro, style: style.textTheme.bodyLarge),
            ),
            if (hasPassword) ...[
              AppGlassGroup(
                children: [
                  integerSettings.when(
                    loading: () => const GlassProgressIndicator.circular(),
                    error: (_, _) => AppGlassListTile(
                      label: l10n.settingsLoadError,
                      subtitle: Text(l10n.screenProtectionRetry),
                      trailing: const Icon(CupertinoIcons.arrow_clockwise),
                      onTap: () => ref.invalidate(integerSettingsProvider),
                    ),
                    data: (values) => AppChoiceTile<int>(
                      key: const ValueKey(autoLockKey),
                      value: values[autoLockKey] ?? 0,
                      label: l10n.autoLockTitle,
                      options: {
                        0: l10n.never,
                        -1: l10n.autoLockImmediately,
                        for (final seconds in autoLockOptions.skip(2))
                          seconds: l10n.seconds(seconds),
                      },
                      onChanged: (value) {
                        ref
                            .read(settingsOperationsProvider.notifier)
                            .updateInteger(autoLockKey, value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            AppFormFields(
              submitLabel: hasPassword ? l10n.passwordChange : l10n.passwordSet,
              onSubmit:
                  operation.isLoading ||
                      (hasPassword && current.text.isEmpty) ||
                      next.text.isEmpty ||
                      next.text != confirmation.text
                  ? null
                  : () => change(false),
              children: [
                if (hasPassword) ...[
                  AppTextField(
                    controller: current,
                    obscureText: hidden.value,
                    maxLength: 1024,
                    label: l10n.passwordCurrent,
                    sensitive: true,
                  ),
                ],
                AppTextField(
                  controller: next,
                  obscureText: hidden.value,
                  maxLength: 1024,
                  label: l10n.passwordNew,
                  suffixIcon: Icon(
                    hidden.value
                        ? CupertinoIcons.eye_slash
                        : CupertinoIcons.eye,
                  ),
                  onSuffixTap: () => hidden.value = !hidden.value,
                  suffixTooltip: hidden.value
                      ? l10n.revealPassword
                      : l10n.hidePassword,
                  sensitive: true,
                ),
                AppTextField(
                  controller: confirmation,
                  obscureText: hidden.value,
                  maxLength: 1024,
                  label: l10n.passwordConfirm,
                  errorText:
                      confirmation.text.isNotEmpty &&
                          confirmation.text != next.text
                      ? l10n.backupPasswordMismatch
                      : null,
                  sensitive: true,
                  textInputAction: TextInputAction.done,
                ),
              ],
            ),
            if (hasPassword) ...[
              const SizedBox(height: 16),
              AppGlassGroup(
                children: [
                  AppGlassListTile(
                    label: l10n.passwordRemove,
                    icon: CupertinoIcons.trash,
                    destructive: true,
                    onTap: canRemove ? () => change(true) : null,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class AutomaticBackupScreen extends HookConsumerWidget {
  const AutomaticBackupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final status = ref.watch(automaticBackupProvider);
    final password = useTextEditingController();
    final confirmation = useTextEditingController();
    final obscure = useState(true);
    useListenable(password);
    useListenable(confirmation);
    final busy =
        status == AutomaticBackupStatus.loading ||
        status == AutomaticBackupStatus.saving;
    final supported = status != AutomaticBackupStatus.unsupported;
    final message = switch (status) {
      AutomaticBackupStatus.loading => l10n.autoBackupSaving,
      AutomaticBackupStatus.unsupported => l10n.autoBackupUnsupported,
      AutomaticBackupStatus.disabled => l10n.autoBackupDisabled,
      AutomaticBackupStatus.ready => l10n.autoBackupReady,
      AutomaticBackupStatus.saving => l10n.autoBackupSaving,
      AutomaticBackupStatus.saved => l10n.autoBackupSaved,
      AutomaticBackupStatus.configurationFailed => l10n.autoBackupConfigFailed,
      AutomaticBackupStatus.failed => l10n.autoBackupFailed,
    };
    final style = AppStyle.of(context);
    final canDisable = !busy && status != AutomaticBackupStatus.disabled;
    final canRun =
        canDisable && status != AutomaticBackupStatus.configurationFailed;
    final statusIcon = switch (status) {
      AutomaticBackupStatus.loading ||
      AutomaticBackupStatus.saving => CupertinoIcons.clock,
      AutomaticBackupStatus.ready ||
      AutomaticBackupStatus.saved => CupertinoIcons.check_mark_circled,
      AutomaticBackupStatus.configurationFailed ||
      AutomaticBackupStatus.failed => CupertinoIcons.exclamationmark_circle,
      _ => CupertinoIcons.info_circle,
    };
    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(title: l10n.automaticBackup),
      body: AppPageList(
        children: [
          AppGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          statusIcon,
                          color: style.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          message,
                          style: style.textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                ),
                if (supported) ...[
                  const SizedBox(height: 12),
                  Text(l10n.autoBackupIntro),
                  const SizedBox(height: 8),
                  Text(
                    l10n.autoBackupLocalOnly,
                    style: style.textTheme.bodyMedium?.copyWith(
                      color: style.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (supported) ...[
            const SizedBox(height: 16),
            AppFormFields(
              submitLabel: l10n.autoBackupConfigure,
              onSubmit:
                  busy ||
                      password.text.isEmpty ||
                      password.text.length > 1024 ||
                      password.text != confirmation.text
                  ? null
                  : () async {
                      final success = await ref
                          .read(automaticBackupProvider.notifier)
                          .configure(password.text);
                      if (success && context.mounted) {
                        password.clear();
                        confirmation.clear();
                      }
                    },
              children: [
                AppTextField(
                  controller: password,
                  obscureText: obscure.value,
                  label: l10n.backupPasswordRequired,
                  suffixIcon: Icon(
                    obscure.value
                        ? CupertinoIcons.eye_slash
                        : CupertinoIcons.eye,
                  ),
                  onSuffixTap: () => obscure.value = !obscure.value,
                  suffixTooltip: obscure.value
                      ? l10n.revealPassword
                      : l10n.hidePassword,
                  sensitive: true,
                ),
                AppTextField(
                  controller: confirmation,
                  obscureText: obscure.value,
                  label: l10n.backupPasswordConfirm,
                  errorText:
                      confirmation.text.isNotEmpty &&
                          confirmation.text != password.text
                      ? l10n.backupPasswordMismatch
                      : null,
                  sensitive: true,
                  textInputAction: TextInputAction.done,
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppGlassGroup(
              children: [
                AppGlassListTile(
                  label: l10n.autoBackupRetry,
                  icon: CupertinoIcons.arrow_clockwise,
                  onTap: canRun
                      ? () =>
                            ref.read(automaticBackupProvider.notifier).runNow()
                      : null,
                ),
                AppGlassListTile(
                  label: l10n.autoBackupDisable,
                  icon: CupertinoIcons.xmark_circle,
                  destructive: true,
                  onTap: canDisable
                      ? () =>
                            ref.read(automaticBackupProvider.notifier).disable()
                      : null,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 带开关的设置列表项组件。
class SettingsSwitchTile extends StatelessWidget {
  /// 创建一个设置开关列表项。
  /// [option] 设置项模型。
  const SettingsSwitchTile({
    required this.option,
    this.enabled = true,
    super.key,
  });

  /// 设置项模型
  final SettingsItemModel option;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return AppSwitchTile(
      label: option.label,
      value: option.value,
      onChanged: enabled ? (_) => option.onTap() : null,
    );
  }
}
