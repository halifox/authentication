import 'dart:async';

import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/otp/otp.dart';
import 'package:authentication/otp/token_item_provider.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/widgets/account_icon.dart';
import 'package:authentication/widgets/action_result_dialog.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_swipe_action_cell/core/cell.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// 令牌列表项组件，支持侧滑删除和编辑操作。
class TokenListItem extends ConsumerWidget {
  /// 创建一个令牌列表项。
  /// [config] 身份验证条目配置数据。
  const TokenListItem({required this.config, this.compact = false, super.key});

  /// 身份验证配置
  final OtpAccount config;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return SwipeActionCell(
      key: ValueKey('swipe_${config.id}'),
      selectedIndicator: Icon(
        CupertinoIcons.check_mark_circled_solid,
        color: AppStyle.of(context).colorScheme.primary,
      ),
      unselectedIndicator: Icon(
        CupertinoIcons.circle,
        color: AppStyle.of(context).colorScheme.primary,
      ),
      backgroundColor: CupertinoColors.transparent,
      selectedForegroundColor: AppStyle.of(context).colorScheme.primary
          .withValues(alpha: .12),
      trailingActions: [
        _buildAction(
          context,
          l10n.delete,
          CupertinoIcons.trash,
          CupertinoColors.systemRed,
          () => _onDelete(context, ref),
        ),
        _buildAction(
          context,
          l10n.edit,
          CupertinoIcons.pencil,
          CupertinoColors.systemBlue,
          () => _onEdit(context),
        ),
        _buildAction(
          context,
          l10n.resetCopyCount,
          CupertinoIcons.arrow_counterclockwise,
          CupertinoColors.systemOrange,
          () => _onReset(context, ref),
        ),
      ],
      child: _TokenCard(
        config: config,
        compact: compact,
        onEdit: () => _onEdit(context),
        onDelete: () => _onDelete(context, ref),
        onReset: () => _onReset(context, ref),
      ),
    );
  }

  SwipeAction _buildAction(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    FutureOr<void> Function() onTap,
  ) {
    return SwipeAction(
      widthSpace: 96,
      onTap: (handler) async {
        await handler(false);
        if (context.mounted) await onTap();
      },
      color: CupertinoColors.transparent,
      content: Padding(
        padding: const EdgeInsetsDirectional.only(start: 12),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: SizedBox(
                  width: 72,
                  height: 60,
                  child: GlassContainer.card(
                    surfaceStyle: GlassSurfaceStyle.solid,
                    shape: const LiquidRoundedRectangle(borderRadius: 30),
                    color: CupertinoDynamicColor.resolve(color, context),
                    padding: EdgeInsets.zero,
                    child: Icon(icon, size: 22, color: CupertinoColors.white),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onEdit(BuildContext context) {
    Navigator.pushNamed(context, AppRoutes.form, arguments: config);
  }

  Future<void> _onReset(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showActionResultDialog(
      context: context,
      title: l10n.warning,
      message: l10n.resetCopyCountWarning,
      showCancel: true,
    );
    if (result == true && context.mounted) {
      try {
        await ref.read(tokenItemProvider(config.id).notifier).resetCopyCount();
      } catch (_) {
        if (context.mounted) showAppToast(context, l10n.saveFailed);
      }
    }
  }

  Future<void> _onDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final bool? result = await showActionResultDialog(
      context: context,
      title: l10n.warning,
      message: l10n.deleteWarning,
      showCancel: true,
      isDestructive: true,
    );
    if (result != true || !context.mounted) return;
    try {
      await ref.read(tokenItemProvider(config.id).notifier).deleteToken();
    } catch (_) {
      if (context.mounted) showAppToast(context, l10n.saveFailed);
    }
  }
}

class _TokenCard extends ConsumerWidget {
  const _TokenCard({
    required this.config,
    required this.compact,
    required this.onEdit,
    required this.onDelete,
    required this.onReset,
  });

  final OtpAccount config;
  final bool compact;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isShowOnTap = ref.watch(isShowCaptchaOnTapProvider);
    final isCopyOnTap = ref.watch(isCopyCaptchaOnTapProvider);
    final advanceHotp =
        ref.watch(settingsProvider).value?[advanceHotpOnCopyKey] ?? false;
    final hideAfter =
        ref.watch(integerSettingsProvider).value?[hideCodeAfterKey] ?? 5;
    final itemState = ref.watch(tokenItemProvider(config.id));
    final controller = ref.read(tokenItemProvider(config.id).notifier);

    final isVisible = !isShowOnTap || itemState.isRevealed;

    return GestureDetector(
      onTap: () {
        if (isShowOnTap) controller.toggleReveal(hideAfter);
        if (isCopyOnTap && !itemState.isUpdating) {
          _handleCopy(context, controller, advanceHotp);
        }
      },
      child: AppGlassCard(
        repeated: true,
        child: Column(
          children: [
            _TokenHeader(
              config: config,
              onEdit: onEdit,
              onDelete: onDelete,
              onReset: onReset,
            ),
            const Spacer(),
            _TokenCodeRow(
              config: config,
              isVisible: isVisible,
              compact: compact,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleCopy(
    BuildContext context,
    TokenItem controller,
    bool advanceHotp,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    String message;
    try {
      final recorded = await controller.copyCode(advanceHotp: advanceHotp);
      message = recorded ? l10n.codeCopied : l10n.copyRecordFailed;
    } catch (_) {
      message = l10n.copyFailed;
    }
    if (!context.mounted) return;
    showAppToast(context, message, duration: const Duration(seconds: 3));
  }
}

class _TokenHeader extends ConsumerWidget {
  const _TokenHeader({
    required this.config,
    required this.onEdit,
    required this.onDelete,
    required this.onReset,
  });

  final OtpAccount config;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = AppStyle.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        _TokenIcon(iconPath: config.icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                config.issuer,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              if (ref.watch(showAccountNameProvider))
                Text(
                  config.account,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  ),
                ),
              Text(
                l10n.copyCount(config.copyCount),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        _TokenAction(config: config),
        AppMenuButton<int>(
          tooltip: l10n.accountActions,
          icon: CupertinoIcons.ellipsis,
          inContent: true,
          destructiveValue: 2,
          onSelected: (value) {
            switch (value) {
              case 0:
                onEdit();
              case 1:
                onReset();
              case 2:
                onDelete();
            }
          },
          options: {0: l10n.edit, 1: l10n.resetCopyCount, 2: l10n.delete},
        ),
      ],
    );
  }
}

class _TokenIcon extends StatelessWidget {
  const _TokenIcon({required this.iconPath});

  final String iconPath;

  @override
  Widget build(BuildContext context) {
    final theme = AppStyle.of(context);
    return Container(
      height: 44,
      width: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        shape: BoxShape.circle,
      ),
      child: AccountIcon(icon: iconPath),
    );
  }
}

class _TokenAction extends ConsumerWidget {
  const _TokenAction({required this.config});

  final OtpAccount config;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (config.type == 'hotp') {
      final itemState = ref.watch(tokenItemProvider(config.id));
      return AppBarIconButton(
        onPressed: itemState.isUpdating
            ? null
            : () => ref
                  .read(tokenItemProvider(config.id).notifier)
                  .incrementHotp(config),
        icon: CupertinoIcons.arrow_clockwise,
        tooltip: AppLocalizations.of(context)!.advanceHotp,
        inContent: true,
      );
    }
    return _OtpTimer(period: config.period);
  }
}

class _TokenCodeRow extends StatelessWidget {
  const _TokenCodeRow({
    required this.config,
    required this.isVisible,
    required this.compact,
  });

  final OtpAccount config;
  final bool isVisible;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => _OtpDisplay(
        config: config,
        isVisible: isVisible,
        compact: compact,
        systemFont:
            ref.watch(settingsProvider).value?[systemCodeFontKey] ?? false,
        grouping:
            ref.watch(integerSettingsProvider).value?[codeGroupingKey] ?? 0,
      ),
    );
  }
}

class _OtpDisplay extends StatefulWidget {
  const _OtpDisplay({
    required this.config,
    required this.isVisible,
    required this.grouping,
    required this.compact,
    required this.systemFont,
  });

  final OtpAccount config;
  final bool isVisible;
  final int grouping;
  final bool compact;
  final bool systemFont;

  @override
  State<_OtpDisplay> createState() => _OtpDisplayState();
}

class _OtpDisplayState extends State<_OtpDisplay> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.config.type.toLowerCase() != 'hotp') {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final code = widget.config.generateCodeString();

    final chars = code.characters.toList();
    final breaks = codeGroupBreaks(chars.length, widget.grouping).toSet();
    return Semantics(
      label: widget.isVisible ? code : AppLocalizations.of(context)!.codeHidden,
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < chars.length; i++) ...[
              if (breaks.contains(i))
                SizedBox(key: ValueKey('group_$i'), width: 8),
              Flexible(
                child: _DigitBox(
                  char: chars[i],
                  isVisible: widget.isVisible,
                  compact: widget.compact,
                  systemFont: widget.systemFont,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DigitBox extends StatelessWidget {
  const _DigitBox({
    required this.char,
    required this.isVisible,
    required this.compact,
    required this.systemFont,
  });

  final String char;
  final bool isVisible;
  final bool compact;
  final bool systemFont;

  @override
  Widget build(BuildContext context) {
    final theme = AppStyle.of(context);
    return Container(
      height: compact ? 32 : 42,
      width: compact ? 30 : 40,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: theme.colorScheme.tertiary,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(compact ? 8 : 12),
        ),
      ),
      child: FittedBox(
        child: Text(
          isVisible ? char : '-',
          style: TextStyle(
            fontSize: compact ? 28 : 38,
            color: theme.colorScheme.onTertiary,
            fontWeight: FontWeight.w900,
            fontFamily: systemFont ? null : 'VarelaRound',
            height: 1.0,
          ),
          textHeightBehavior: const TextHeightBehavior(
            applyHeightToFirstAscent: false,
            applyHeightToLastDescent: false,
          ),
        ),
      ),
    );
  }
}

class _OtpTimer extends StatelessWidget {
  const _OtpTimer({required this.period});

  final int period;

  @override
  Widget build(BuildContext context) {
    final intervalMs = period * 1000;
    final now = DateTime.now().millisecondsSinceEpoch;
    final remaining = intervalMs - (now % intervalMs);
    final colors = AppStyle.of(context).colorScheme;

    return TweenAnimationBuilder<double>(
      key: ValueKey(now ~/ intervalMs),
      tween: Tween(begin: remaining / intervalMs, end: 0.0),
      duration: Duration(milliseconds: remaining),
      onEnd: () => (context as Element).markNeedsBuild(),
      builder: (context, value, child) => GlassProgressIndicator.circular(
        value: value,
        size: 24,
        strokeWidth: 3,
        color: colors.primary,
        backgroundColor: colors.primaryContainer,
      ),
    );
  }
}
