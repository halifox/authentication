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
import 'package:authentication/widgets/glass_quality.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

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
    final obscureText = useState(true);
    final obscurePin = useState(true);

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

    return AppScaffold(
      appBar: CustomAppBar(
        title: isSaved
            ? l10n.editAccount
            : returnToOrigin
            ? l10n.reviewExternalAccount
            : l10n.addAccount,
        rightIcon: CupertinoIcons.check_mark,
        rightTooltip: l10n.save,
        rightOnPressed: busy || (icon.value == null && icons.isLoading)
            ? null
            : (_) async {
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
              },
      ),
      body: AdaptiveLiquidGlassLayer(
        quality: appGlassQuality,
        settings: LiquidGlassSettings(
          glassColor: AppStyle.of(context).colorScheme.primary
              .withValues(alpha: .08),
          blur: 12,
        ),
        child: SizedBox.expand(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 16,
                  ),
                  child: Column(
                    spacing: 16,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.formIdentity,
                            style: AppStyle.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          GlassCard(
                            child: Column(
                              spacing: 16,
                              children: [
                                _buildTextField(
                                  label: l10n.issuer,
                                  controller: issuerController,
                                  suffixIcon: _buildIcon(
                                    context,
                                    chosenIcon,
                                    (newIcon) => icon.value = newIcon,
                                  ),
                                ),
                                _buildTextField(
                                  label: l10n.account,
                                  controller: accountController,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.formVerification,
                            style: AppStyle.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          GlassCard(
                            child: Column(
                              spacing: 16,
                              children: [
                                _buildDropdown<String>(
                                  l10n.type,
                                  type.value,
                                  typeLabels,
                                  (value) {
                                    type.value = value;
                                    digitsController.text = switch (value) {
                                      'steam' => '5',
                                      'yandex' => '8',
                                      _ => '6',
                                    };
                                    if (value == 'steam' || value == 'yandex')
                                      periodController.text = '30';
                                  },
                                ),
                                _buildPasswordTextField(
                                  secretController,
                                  l10n.secret,
                                  obscureText,
                                  helperText: l10n.manualSecretHint,
                                ),
                                switch (type.value.toLowerCase()) {
                                  'totp' || 'hotp' => _buildDropdown<String>(
                                    l10n.algorithm,
                                    algorithm.value,
                                    algorithmLabels,
                                    (value) => algorithm.value = value,
                                  ),
                                  'motp' || 'yandex' => _buildPasswordTextField(
                                    pinController,
                                    expectedPinLength != null &&
                                            type.value == 'yandex'
                                        ? l10n.pinLengthRequired(
                                            expectedPinLength!,
                                          )
                                        : l10n.pin,
                                    obscurePin,
                                  ),
                                  String() => const SizedBox.shrink(),
                                },
                                Row(
                                  spacing: 16,
                                  children: [
                                    Expanded(
                                      child: _buildDigitsOnlyTextField(
                                        digitsController,
                                        l10n.digits,
                                      ),
                                    ),
                                    Expanded(
                                      child: switch (type.value.toLowerCase()) {
                                        'totp' ||
                                        'motp' ||
                                        'steam' ||
                                        'yandex' => _buildDigitsOnlyTextField(
                                          periodController,
                                          l10n.period,
                                          action: TextInputAction.done,
                                        ),
                                        'hotp' => _buildDigitsOnlyTextField(
                                          counterController,
                                          l10n.counter,
                                          action: TextInputAction.done,
                                        ),
                                        String() => const SizedBox.shrink(),
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (isSaved)
                        AppGlassCard(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              AppButton(
                                onPressed: busy
                                    ? null
                                    : () => assignAccountCategories(
                                        context,
                                        ref,
                                        args.id,
                                      ),
                                icon: const Icon(CupertinoIcons.tag),
                                prominent: false,
                                child: Text(l10n.assignCategories),
                              ),
                              AppButton(
                                onPressed: busy
                                    ? null
                                    : () =>
                                          _showAccountQr(context, ref, args.id),
                                icon: const Icon(CupertinoIcons.qrcode),
                                prominent: false,
                                child: Text(l10n.showSavedAccountQr),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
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
                SizedBox(
                  width: 320,
                  height: 320,
                  child: AccountQr(account: account),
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

  Widget _buildDigitsOnlyTextField(
    TextEditingController controller,
    String label, {
    TextInputAction action = TextInputAction.next,
  }) {
    return AppTextField(
      glass: true,
      textInputAction: action,
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
      ],
      label: label,
    );
  }

  Widget _buildTextField({
    required String label,
    TextEditingController? controller,
    Widget? suffixIcon,
  }) {
    return AppTextField(
      glass: true,
      prefixIcon: Icon(
        suffixIcon != null
            ? CupertinoIcons.building_2_fill
            : CupertinoIcons.person,
        size: 20,
      ),
      controller: controller,
      label: label,
      suffixIcon: suffixIcon,
    );
  }

  Widget _buildPasswordTextField(
    TextEditingController controller,
    String label,
    ValueNotifier<bool> obscureText, {
    String? helperText,
  }) => AppTextField(
    glass: true,
    prefixIcon: const Icon(CupertinoIcons.lock, size: 20),
    helperText: helperText,
    controller: controller,
    obscureText: obscureText.value,
    label: label,
    suffixIcon: Icon(
      obscureText.value ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
    ),
    onSuffixTap: () => obscureText.value = !obscureText.value,
    sensitive: true,
  );

  Widget _buildDropdown<T>(
    String label,
    T initialValue,
    Map<T, String> options,
    void Function(T) onChanged,
  ) => AppPickerField<T>(
    label: label,
    value: initialValue,
    options: options,
    onChanged: onChanged,
  );

  Widget _buildIcon(
    BuildContext context,
    String icon,
    void Function(String) onChange,
  ) => Padding(
    padding: const EdgeInsets.all(6.0),
    child: GlassButton.custom(
      style: GlassButtonStyle.transparent,
      quality: appGlassQuality,
      label: AppLocalizations.of(context)!.selectIcon,
      onTap: () async {
        final iconPath = await Navigator.pushNamed<String>(
          context,
          AppRoutes.icons,
        );
        if (iconPath != null) {
          onChange(iconPath);
        }
      },
      child: Container(
        height: 44,
        width: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppStyle.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: AccountIcon(icon: icon),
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
