import 'dart:math' as math;

import 'package:authentication/actions/account_actions.dart';
import 'package:authentication/actions/icon_selection_provider.dart';
import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/otp/category_provider.dart';
import 'package:authentication/otp/otp_provider.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/auth_error_localization.dart';
import 'package:authentication/widgets/account_icon.dart';
import 'package:authentication/widgets/account_qr.dart';
import 'package:authentication/widgets/action_result_sheet.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/category_selection.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

// RecommendedGlassSettings.input from the liquid_glass_widgets v1.25.0 catalog.
// The package publishes the preset in example/lib/constants/glass_settings.dart.
const _inputGlassSettings = LiquidGlassSettings(
  blur: 20,
  thickness: 10,
  glassColor: Color.fromRGBO(255, 255, 255, 0.12),
  lightAngle: 0.75 * math.pi,
  lightIntensity: 0.7,
  ambientStrength: 0.4,
  saturation: 1.2,
  refractiveIndex: 0.7,
  chromaticAberration: 0,
);

/// 令牌编辑/表单页面，用于手动输入或编辑 2FA 账号的详细配置信息。
class TokenFormScreen extends HookConsumerWidget {
  const TokenFormScreen({
    super.key,
    this.initialEntry,
    this.expectedPinLength,
    this.returnToOrigin = false,
  });

  final OtpAccount? initialEntry;
  final int? expectedPinLength;
  final bool returnToOrigin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(categoriesProvider);
    ref.watch(categoryMembershipsProvider);
    final args = initialEntry;
    final isSaved = args != null && args.id > 0;
    final busy = ref.watch(accountOperationsProvider).isLoading;
    final l10n = AppLocalizations.of(context)!;

    // Controllers
    final issuerController = useTextEditingController(text: args?.issuer ?? '');
    useListenable(issuerController);
    final accountController = useTextEditingController(
      text: args?.account ?? '',
    );
    final secretController = useTextEditingController(text: args?.secret ?? '');
    final pinController = useTextEditingController(text: args?.pin ?? '');
    final digitsController = useTextEditingController(
      text: (args?.digits ?? 6).toString(),
    );
    final periodController = useTextEditingController(
      text: (args?.period ?? 30).toString(),
    );
    final counterController = useTextEditingController(
      text: (args?.counter ?? 0).toString(),
    );

    // State
    final type = useState(args?.type ?? 'totp');
    final algorithm = useState(args?.algorithm ?? 'sha1');
    final icon = useState<String?>(isSaved ? args.icon : null);
    final icons = ref.watch(allIconsProvider);
    final chosenIcon =
        icon.value ??
        matchBuiltInIcon(issuerController.text, icons.value ?? const []) ??
        'assets/icons/passkey.svg';

    final typeLabels = useMemoized(
      () => {
        'totp': l10n.totp,
        'hotp': l10n.hotp,
        'motp': l10n.motp,
        'steam': 'Steam',
        'yandex': 'Yandex',
      },
      [l10n],
    );

    final algorithmLabels = useMemoized(
      () => {'sha1': l10n.sha1, 'sha256': l10n.sha256, 'sha512': l10n.sha512},
      [l10n],
    );

    final save = busy || (icon.value == null && icons.isLoading)
        ? null
        : () async {
            if (type.value == 'yandex' &&
                expectedPinLength != null &&
                pinController.text.length != expectedPinLength) {
              await showCupertinoModalPopup<void>(
                context: context,
                builder: (_) => ActionResultSheet(
                  state: 0,
                  title: l10n.saveFailed,
                  message: l10n.pinLengthRequired(expectedPinLength!),
                ),
              );
              return;
            }
            await _handleSave(
              context: context,
              ref: ref,
              id: isSaved ? args.id : null,
              type: type.value,
              issuer: issuerController.text,
              account: accountController.text,
              secret: secretController.text,
              algorithm: algorithm.value,
              digits: int.tryParse(digitsController.text) ?? 6,
              period: int.tryParse(periodController.text) ?? 30,
              counter: int.tryParse(counterController.text) ?? 0,
              pin: pinController.text,
              icon: chosenIcon,
              preserveExistingIcon: icon.value == null,
            );
          };
    final title = isSaved
        ? l10n.editAccount
        : returnToOrigin
        ? l10n.reviewExternalAccount
        : l10n.addAccount;
    final style = AppStyle.of(context);
    const saveButtonHeight = 56.0;

    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(title: title),
      body: AppPageScrollView(
        maxWidth: 656,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isSaved) ...[
                    AppGlassGroup(
                      children: [
                        GlassListTile(
                          title: Text(l10n.assignCategories),
                          leading: const Icon(CupertinoIcons.tag),
                          trailing: busy ? null : GlassListTile.chevron,
                          onTap: busy
                              ? null
                              : () => assignAccountCategories(
                                  context,
                                  ref,
                                  args.id,
                                ),
                        ),
                        GlassListTile(
                          title: Text(l10n.showSavedAccountQr),
                          leading: const Icon(CupertinoIcons.qrcode),
                          trailing: busy ? null : GlassListTile.chevron,
                          onTap: busy
                              ? null
                              : () => _showAccountQr(context, ref, args.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  AdaptiveLiquidGlassLayer(
                    settings: _inputGlassSettings,
                    child: GlassContainer.card(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      color: style.colorScheme.surfaceContainerLow,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 16,
                        children: [
                          AppTextField(
                            label: l10n.issuer,
                            controller: issuerController,
                            prefixIcon: _fieldIcon(
                              context,
                              CupertinoIcons.building_2_fill,
                            ),
                            suffixIcon: _buildIcon(
                              context,
                              chosenIcon,
                              (value) => icon.value = value,
                              enabled: !busy,
                            ),
                          ),
                          AppTextField(
                            label: l10n.account,
                            controller: accountController,
                            prefixIcon: _fieldIcon(
                              context,
                              CupertinoIcons.person,
                            ),
                          ),
                          _buildPasswordTextField(
                            secretController,
                            l10n.secret,
                            helperText: l10n.manualSecretHint,
                          ),
                          AppPickerField<String>(
                            label: l10n.type,
                            value: type.value,
                            options: typeLabels,
                            onChanged: (value) {
                              type.value = value;
                              digitsController.text = switch (value) {
                                'steam' => '5',
                                'yandex' => '8',
                                _ => '6',
                              };
                              if (value == 'steam' || value == 'yandex') {
                                periodController.text = '30';
                              }
                            },
                          ),
                          if (type.value == 'totp' || type.value == 'hotp')
                            AppPickerField<String>(
                              label: l10n.algorithm,
                              value: algorithm.value,
                              options: algorithmLabels,
                              onChanged: (value) => algorithm.value = value,
                            ),
                          if (type.value == 'motp' || type.value == 'yandex')
                            _buildPasswordTextField(
                              pinController,
                              expectedPinLength != null &&
                                      type.value == 'yandex'
                                  ? l10n.pinLengthRequired(expectedPinLength!)
                                  : l10n.pin,
                            ),
                          _buildDigitsOnlyTextField(
                            context,
                            digitsController,
                            l10n.digits,
                            CupertinoIcons.number_circle,
                          ),
                          if (type.value == 'hotp')
                            _buildDigitsOnlyTextField(
                              context,
                              counterController,
                              l10n.counter,
                              CupertinoIcons.dial,
                              action: TextInputAction.done,
                            )
                          else
                            _buildDigitsOnlyTextField(
                              context,
                              periodController,
                              l10n.period,
                              CupertinoIcons.timer,
                              action: TextInputAction.done,
                            ),
                          GlassButton.custom(
                            onTap: () => save?.call(),
                            enabled: save != null,
                            height: saveButtonHeight,
                            shape: const LiquidRoundedSuperellipse(
                              borderRadius: saveButtonHeight / 2,
                            ),
                            surfaceStyle: GlassSurfaceStyle.glass,
                            style: GlassButtonStyle.filled,
                            child: Center(
                              child: Text(
                                l10n.save,
                                style: style.textTheme.titleMedium,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAccountQr(
    BuildContext context,
    WidgetRef ref,
    int id,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final account = await ref
          .read(accountOperationsProvider.notifier)
          .getAccount(id);
      if (!context.mounted) return;
      if (account == null) {
        await showCupertinoDialog<void>(
          barrierDismissible: true,
          context: context,
          builder: (_) => AppDialog(
            title: l10n.warning,
            content: Text(l10n.qrAccountUnavailable),
            actions: [
              GlassDialogAction(
                onPressed: () => Navigator.pop(context),
                label: l10n.ok,
              ),
            ],
          ),
        );
        return;
      }
      if (account.type.toLowerCase() != 'totp' &&
          account.type.toLowerCase() != 'hotp') {
        await showCupertinoDialog<void>(
          barrierDismissible: true,
          context: context,
          builder: (_) => AppDialog(
            title: l10n.warning,
            content: Text(l10n.qrUnsupportedAccount),
            actions: [
              GlassDialogAction(
                onPressed: () => Navigator.pop(context),
                label: l10n.ok,
              ),
            ],
          ),
        );
        return;
      }
      try {
        toStandardOtpQrUri(account);
      } on FormatException {
        await showCupertinoDialog<void>(
          barrierDismissible: true,
          context: context,
          builder: (dialogContext) => AppDialog(
            title: l10n.warning,
            content: Text(l10n.qrUnsupportedParameters),
            actions: [
              GlassDialogAction(
                onPressed: () => Navigator.pop(dialogContext),
                label: l10n.ok,
              ),
            ],
          ),
        );
        return;
      }
      if (!context.mounted) return;
      final proceed = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (_) => ActionResultSheet(
          state: 0,
          title: l10n.warning,
          message: l10n.qrSecretWarning,
          falseButtonVisible: true,
        ),
      );
      if (proceed != true || !context.mounted) return;
      await showCupertinoDialog<void>(
        barrierDismissible: true,
        context: context,
        builder: (dialogContext) => AppDialog(
          title: l10n.showSavedAccountQr,
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.qrSecretWarning),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: AccountQr(account: account),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            GlassDialogAction(
              onPressed: () => Navigator.pop(dialogContext),
              label: l10n.ok,
            ),
          ],
        ),
      );
    } catch (_) {
      if (context.mounted) {
        await showCupertinoDialog<void>(
          barrierDismissible: true,
          context: context,
          builder: (dialogContext) => AppDialog(
            title: l10n.warning,
            content: Text(l10n.qrAccountUnavailable),
            actions: [
              GlassDialogAction(
                onPressed: () => Navigator.pop(dialogContext),
                label: l10n.ok,
              ),
            ],
          ),
        );
      }
    }
  }

  Widget _fieldIcon(BuildContext context, IconData icon) => Icon(
    icon,
    size: 20,
    color: AppStyle.of(context).colorScheme.onSurfaceVariant,
  );

  Widget _buildDigitsOnlyTextField(
    BuildContext context,
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputAction action = TextInputAction.next,
  }) {
    return AppTextField(
      prefixIcon: _fieldIcon(context, icon),
      textInputAction: action,
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
      ],
      label: label,
    );
  }

  Widget _buildPasswordTextField(
    TextEditingController controller,
    String label, {
    String? helperText,
  }) => AppTextField(
    nativePassword: true,
    helperText: helperText,
    controller: controller,
    obscureText: true,
    label: label,
    sensitive: true,
  );

  Widget _buildIcon(
    BuildContext context,
    String icon,
    ValueChanged<String> onChange, {
    required bool enabled,
  }) => AppTooltip(
    message: AppLocalizations.of(context)!.selectIcon,
    child: GlassButton.custom(
      style: GlassButtonStyle.transparent,
      label: AppLocalizations.of(context)!.selectIcon,
      enabled: enabled,
      onTap: () async {
        final iconPath = await Navigator.pushNamed<String>(
          context,
          AppRoutes.icons,
        );
        if (context.mounted && iconPath != null) onChange(iconPath);
      },
      width: 44,
      height: 44,
      child: AccountIcon(
        icon: icon,
        size: 24,
        color: AppStyle.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );

  Future<void> _handleSave({
    required BuildContext context,
    required WidgetRef ref,
    required int? id,
    required String type,
    required String issuer,
    required String account,
    required String secret,
    required String algorithm,
    required int digits,
    required int period,
    required int counter,
    required String pin,
    required String icon,
    required bool preserveExistingIcon,
    bool forceUpdate = false,
  }) async {
    final l10n = AppLocalizations.of(context)!;

    try {
      final result = await ref
          .read(accountOperationsProvider.notifier)
          .save(
            id: id,
            type: type,
            issuer: issuer,
            account: account,
            secret: secret,
            algorithm: algorithm,
            digits: digits,
            period: period,
            counter: counter,
            pin: pin,
            icon: icon,
            preserveExistingIcon: preserveExistingIcon,
            forceUpdate: forceUpdate,
          );

      if (!context.mounted) return;

      if (result is TokenFormSuccess) {
        if (context.mounted) {
          await showCupertinoModalPopup(
            context: context,
            builder: (ctx) => ActionResultSheet(
              state: 1,
              title: l10n.tip,
              message: id == null ? l10n.addSuccess : l10n.updateSuccess,
            ),
          );
          if (context.mounted) {
            final navigator = Navigator.of(context);
            final route = ModalRoute.of(context);
            if (route != null && route.isActive) {
              if (!route.isCurrent) {
                navigator.removeRoute(route);
              } else if (returnToOrigin || id != null) {
                navigator.pop();
              } else {
                navigator.popUntil((route) => route.isFirst);
              }
            }
          }
        }
      } else if (result is TokenFormConflict) {
        if (context.mounted) {
          final confirm = await showCupertinoModalPopup<bool>(
            context: context,
            builder: (ctx) => ActionResultSheet(
              state: 0,
              title: l10n.warning,
              message: l10n.tokenExists(
                result.pending.issuer,
                result.pending.account,
              ),
              falseButtonVisible: true,
            ),
          );

          if (confirm == true && context.mounted) {
            await _handleSave(
              context: context,
              ref: ref,
              id: id,
              type: type,
              issuer: issuer,
              account: account,
              secret: secret,
              algorithm: algorithm,
              digits: digits,
              period: period,
              counter: counter,
              pin: pin,
              icon: icon,
              preserveExistingIcon: preserveExistingIcon,
              forceUpdate: true,
            );
          }
        }
      } else if (result is TokenFormError) {
        if (context.mounted) {
          await showCupertinoModalPopup(
            context: context,
            builder: (ctx) => ActionResultSheet(
              state: 0,
              title: l10n.saveFailed,
              message: result.code.getLocalizedMessage(context),
            ),
          );
        }
      }
    } catch (_) {
      if (context.mounted) {
        await showCupertinoModalPopup(
          context: context,
          builder: (ctx) => ActionResultSheet(
            state: 0,
            title: l10n.saveFailed,
            message: AuthErrorCode.unknown.getLocalizedMessage(context),
          ),
        );
      }
    }
  }
}
