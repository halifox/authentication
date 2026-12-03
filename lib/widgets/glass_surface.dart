import 'dart:math' as math;

import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

const appMenuPadding = EdgeInsets.all(12);

double appMenuWidth(BuildContext context) {
  final viewport = MediaQuery.sizeOf(context).width;
  final safeInsets = MediaQuery.viewPaddingOf(context).horizontal;
  return (viewport - safeInsets - appMenuPadding.horizontal).clamp(0, 280);
}

({int maxLines, double height}) appMenuItemLayout(
  BuildContext context,
  String title, {
  bool hasIcon = false,
  bool hasCheckmark = false,
}) {
  // GlassMenu estimates its height from maxLines. Reserve a second line only
  // if the title exceeds the room left by the menu and item padding.
  const horizontalMenuInsets = 2.0 * (12 + 16);
  const iconAndGap = 20.0 + 12;
  const checkmarkAllowance = 24.0;
  final availableWidth =
      appMenuWidth(context) -
      horizontalMenuInsets -
      (hasIcon ? iconAndGap : 0) -
      (hasCheckmark ? checkmarkAllowance : 0);
  const fontSize = 17.0;
  final textScaler = MediaQuery.textScalerOf(context);
  final painter = TextPainter(
    text: TextSpan(
      text: title,
      style: DefaultTextStyle.of(context).style.merge(
        const TextStyle(fontSize: fontSize, fontWeight: FontWeight.w400),
      ),
    ),
    textDirection: Directionality.of(context),
    textScaler: textScaler,
    locale: Localizations.maybeLocaleOf(context),
    maxLines: 2,
    ellipsis: '…',
  )..layout(maxWidth: math.max(0, availableWidth));
  final maxLines = painter.computeLineMetrics().length.clamp(1, 2);
  // Allow for fallback fonts on platforms where the painted line box is
  // taller than GlassMenu's internal estimate.
  final lineBox = textScaler.scale(fontSize) * 1.5 * maxLines;
  final height = math.max(
    44.0,
    (16 + math.max(lineBox, painter.height)).ceilToDouble(),
  );
  painter.dispose();
  return (maxLines: maxLines, height: height);
}

Future<T?> showAppChoiceSheet<T>({
  required BuildContext context,
  required String title,
  required Map<T, String> options,
  T? value,
}) async {
  final style = AppStyle.of(context);
  final cancel = CupertinoLocalizations.of(context).cancelButtonLabel;
  FocusManager.instance.primaryFocus?.unfocus();
  return GlassModalSheet.show<T>(
    context: context,
    quality: appGlassQuality,
    detents: const {GlassSheetDetent.fitted},
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    builder: (sheetContext) => DefaultTextStyle(
      style: style.textTheme.bodyLarge!,
      child: SingleChildScrollView(
        primary: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Semantics(
                header: true,
                child: Text(title, style: style.textTheme.titleLarge),
              ),
            ),
            AppGlassGroup(
              transparent: true,
              children: [
                for (final option in options.entries)
                  Semantics(
                    selected: value == option.key,
                    child: AppGlassListTile(
                      label: option.value,
                      trailing: value == option.key
                          ? Icon(
                              CupertinoIcons.check_mark,
                              color: style.colorScheme.primary,
                            )
                          : null,
                      onTap: () => Navigator.pop(sheetContext, option.key),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            AppGlassListTile(
              label: cancel,
              onTap: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
      ),
    ),
  );
}

/// An opaque content surface beneath the glass navigation and control layer.
class AppGlassCard extends StatelessWidget {
  const AppGlassCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.repeated = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;

  /// Retained for account-list callers; all content surfaces are shader-free.
  final bool repeated;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    return DefaultTextStyle.merge(
      style: TextStyle(color: style.colorScheme.onSurface),
      child: GlassContainer.card(
        surfaceStyle: GlassSurfaceStyle.solid,
        color: style.colorScheme.surfaceContainerLow,
        padding: padding,
        margin: margin,
        clipBehavior: repeated ? Clip.hardEdge : Clip.antiAlias,
        child: child,
      ),
    );
  }
}

/// The shared row treatment for settings and account actions.
class AppGlassListTile extends StatelessWidget {
  const AppGlassListTile({
    required this.label,
    this.icon,
    this.iconColor,
    this.subtitle,
    this.trailing,
    this.showChevron = false,
    this.destructive = false,
    this.muted,
    this.maxLines,
    this.semanticsChecked,
    this.onTap,
    super.key,
  });

  final String label;
  final IconData? icon;
  final Color? iconColor;
  final Widget? subtitle;
  final Widget? trailing;
  final bool showChevron;
  final bool destructive;
  final bool? muted;
  final int? maxLines;
  final bool? semanticsChecked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final colors = style.colorScheme;
    final title = Text(
      label,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
    return GlassListTile(
      leading: icon == null ? null : _AppGlassListIcon(icon!, color: iconColor),
      title: subtitle == null
          ? Container(
              constraints: const BoxConstraints(minHeight: 32),
              alignment: AlignmentDirectional.centerStart,
              child: title,
            )
          : title,
      subtitle: subtitle,
      titleStyle: style.textTheme.bodyLarge?.copyWith(
        color: (muted ?? (onTap == null))
            ? colors.onSurfaceVariant
            : destructive
            ? colors.error
            : colors.onSurface,
      ),
      subtitleStyle: style.textTheme.bodyMedium?.copyWith(
        color: colors.onSurfaceVariant,
      ),
      trailing: trailing ?? (showChevron ? GlassListTile.chevron : null),
      semanticsChecked: semanticsChecked,
      onTap: onTap,
    );
  }
}

/// Compact leading icon for the shared list-row treatment.
class _AppGlassListIcon extends StatelessWidget {
  const _AppGlassListIcon(this.icon, {this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final colors = AppStyle.of(context).colorScheme;
    return SizedBox.square(
      dimension: 32,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: colors.surfaceContainer,
          shape: const ContinuousRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ),
        child: Icon(icon, size: 17, color: color ?? colors.onSurfaceVariant),
      ),
    );
  }
}

class AppSwitchTile extends StatelessWidget {
  const AppSwitchTile({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget? subtitle;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final onChanged = this.onChanged;
    final toggle = onChanged == null ? null : () => onChanged(!value);
    return Semantics(
      label: label,
      toggled: value,
      enabled: toggle != null,
      onTap: toggle,
      child: ExcludeSemantics(
        child: AppGlassListTile(
          label: label,
          subtitle: subtitle,
          onTap: toggle,
          trailing: ExcludeFocus(
            excluding: toggle == null,
            child: IgnorePointer(
              ignoring: toggle == null,
              child: GlassSwitch(
                value: value,
                onChanged: (next) => onChanged?.call(next),
                activeColor: toggle == null
                    ? style.colorScheme.onSurfaceVariant
                    : style.colorScheme.primary,
                quality: appGlassQuality,
                enableHaptics: toggle != null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppChoiceTile<T> extends StatelessWidget {
  const AppChoiceTile({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    final current = options[value];
    return AppGlassListTile(
      label: label,
      subtitle: current == null ? null : Text(current),
      showChevron: true,
      onTap: onChanged == null
          ? null
          : () async {
              final selection = await showAppChoiceSheet<T>(
                context: context,
                title: label,
                value: value,
                options: options,
              );
              if (context.mounted && selection != null) onChanged(selection);
            },
    );
  }
}

/// A keyboard-aware glass dialog shared by confirmations and small forms.
class AppDialog extends StatelessWidget {
  const AppDialog({
    this.title,
    this.content,
    this.actions = const [],
    super.key,
  });
  final String? title;
  final Widget? content;
  final List<GlassDialogAction> actions;

  @override
  Widget build(BuildContext context) => actions.isNotEmpty
      ? DefaultTextStyle(
          style: AppStyle.of(context).textTheme.bodyLarge!,
          child: GlassDialog(
            title: title,
            content: content,
            actions: actions,
            quality: appGlassQuality,
            maxWidth: 440,
          ),
        )
      : SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: GlassContainer(
                  useOwnLayer: true,
                  quality: appGlassQuality,
                  padding: const EdgeInsets.all(24),
                  child: DefaultTextStyle(
                    style: AppStyle.of(context).textTheme.bodyLarge!,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [if (title != null) Text(title!), ?content],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
}

/// Inset grouped content. Controls can lift above this non-refracting surface.
class AppGlassGroup extends StatelessWidget {
  const AppGlassGroup({
    required this.children,
    super.key,
    this.header,
    this.footer,
    this.margin,
    this.transparent = false,
  });

  final List<Widget> children;
  final Widget? header;
  final Widget? footer;
  final EdgeInsetsGeometry? margin;
  final bool transparent;

  @override
  Widget build(BuildContext context) {
    return GlassGroupedSection(
      surfaceStyle: GlassSurfaceStyle.solid,
      color: transparent ? CupertinoColors.transparent : null,
      margin: margin ?? EdgeInsets.zero,
      dividerIndent: 16,
      header: header == null ? null : Semantics(header: true, child: header),
      footer: footer,
      children: children,
    );
  }
}
