import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

const appToolbarHeight = 56.0;

/// Shared navigation bar with balanced leading and trailing controls.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CustomAppBar({
    required this.title,
    super.key,
    this.leftIcon = CupertinoIcons.back,
    this.leftOnPressed = _defaultLeftOnPressed,
    this.rightIcon,
    this.rightOnPressed,
    this.leftTooltip,
    this.rightTooltip,
  });

  final String title;
  final IconData? leftIcon;
  final void Function(BuildContext context)? leftOnPressed;
  final IconData? rightIcon;
  final void Function(BuildContext context)? rightOnPressed;
  final String? leftTooltip;
  final String? rightTooltip;

  static void _defaultLeftOnPressed(BuildContext context) =>
      Navigator.pop(context);

  @override
  Widget build(BuildContext context) => buildBar(context);

  GlassAppBar buildBar(
    BuildContext context, {
    GlassLargeTitleController? titleController,
  }) => GlassAppBar.pinned(
    toolbarHeight: appToolbarHeight,
    buttonSize: 44,
    backButton: false,
    largeTitleController: titleController,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: AppStyle.of(context).textTheme.titleMedium?.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppStyle.of(context).colorScheme.onSurface,
      ),
    ),
    leading: [
      if (leftIcon case final icon?)
        GlassBarItem.icon(
          id: icon,
          icon: Icon(icon),
          label:
              leftTooltip ??
              (icon == CupertinoIcons.back
                  ? CupertinoLocalizations.of(context).backButtonLabel
                  : null),
          enabled: leftOnPressed != null,
          onTap: () => leftOnPressed?.call(context),
        ),
    ],
    actions: [
      if (rightIcon case final icon?)
        GlassBarItem.icon(
          id: icon,
          icon: Icon(icon),
          label: rightTooltip,
          enabled: rightOnPressed != null,
          onTap: () => rightOnPressed?.call(context),
        ),
    ],
  );

  @override
  Size get preferredSize => const Size.fromHeight(appToolbarHeight);
}

class AppBarIconButton extends StatelessWidget {
  const AppBarIconButton({
    super.key,
    this.icon,
    this.onPressed,
    this.tooltip,
    this.inContent = false,
  });
  final IconData? icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool inContent;

  @override
  Widget build(BuildContext context) {
    if (icon == null) return const SizedBox(width: 44, height: 44);
    final foreground = AppStyle.of(context).colorScheme.onSurface;
    final button = inContent
        ? GlassButton.custom(
            onTap: onPressed ?? () {},
            enabled: onPressed != null,
            label: tooltip ?? '',
            width: 44,
            height: 44,
            style: GlassButtonStyle.transparent,
            child: Icon(icon, size: 20, color: foreground),
          )
        : GlassIconButton(
            icon: Icon(icon, color: foreground),
            onPressed: onPressed,
            semanticLabel: tooltip,
            size: 44,
            iconSize: 22,
            shape: GlassIconButtonShape.circle,
            useOwnLayer: true,
            quality: appGlassQuality,
          );
    return tooltip == null
        ? button
        : AppTooltip(message: tooltip!, child: button);
  }
}

/// A floating control that opens a scrollable glass action sheet.
class AppMenuButton<T> extends StatelessWidget {
  const AppMenuButton({
    required this.icon,
    required this.tooltip,
    required this.options,
    required this.onSelected,
    this.value,
    this.inContent = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final Map<T, String> options;
  final T? value;
  final bool inContent;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) => AppBarIconButton(
    icon: icon,
    tooltip: tooltip,
    inContent: inContent,
    onPressed: onSelected == null
        ? null
        : () async {
            final selection = await showAppChoiceSheet<T>(
              context: context,
              title: tooltip,
              value: value,
              options: options,
            );
            if (context.mounted && selection != null) {
              onSelected?.call(selection);
            }
          },
  );
}
