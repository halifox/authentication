import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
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
    final colors = AppStyle.of(context).colorScheme;
    final button = GlassIconButton(
      icon: Icon(icon),
      iconColor: onPressed == null ? colors.onSurfaceVariant : colors.onSurface,
      onPressed: onPressed,
      semanticLabel: tooltip,
      size: 44,
      iconSize: inContent ? 20 : 22,
      shape: GlassIconButtonShape.circle,
      style: inContent ? GlassButtonStyle.transparent : GlassButtonStyle.filled,
      surfaceStyle: inContent
          ? GlassSurfaceStyle.solid
          : GlassSurfaceStyle.glass,
      useOwnLayer: !inContent,
      quality: inContent ? null : appGlassQuality,
    );
    return tooltip == null
        ? button
        : AppTooltip(message: tooltip!, child: button);
  }
}

/// An icon control that opens an anchored menu of compact choices.
class AppMenuButton<T> extends StatelessWidget {
  const AppMenuButton({
    required this.icon,
    required this.tooltip,
    required this.options,
    required this.onSelected,
    this.value,
    this.destructiveValue,
    this.inContent = false,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final Map<T, String> options;
  final T? value;
  final T? destructiveValue;
  final bool inContent;
  final ValueChanged<T>? onSelected;

  @override
  Widget build(BuildContext context) {
    final select = onSelected;
    if (select == null) {
      return AppBarIconButton(
        icon: icon,
        tooltip: tooltip,
        inContent: inContent,
      );
    }
    final useCheckedSemantics = defaultTargetPlatform == TargetPlatform.macOS;
    GlassMenuItem menuItem(MapEntry<T, String> option) {
      final selected = value == option.key;
      final layout = appMenuItemLayout(
        context,
        option.value,
        hasCheckmark: selected,
      );
      return GlassMenuItem(
        title: option.value,
        maxLines: layout.maxLines,
        height: layout.height,
        isDestructive: destructiveValue == option.key,
        semanticsSelected: value == null || useCheckedSemantics
            ? null
            : selected,
        semanticsChecked: value == null || !useCheckedSemantics
            ? null
            : selected,
        trailing: selected
            ? const Icon(CupertinoIcons.check_mark, size: 18)
            : null,
        onTap: () => select(option.key),
      );
    }

    return GlassMenu(
      menuSemanticLabel: tooltip,
      menuPadding: appMenuPadding,
      menuWidth: appMenuWidth(context),
      autoAdjustToScreen: true,
      quality: appGlassQuality,
      triggerBuilder: (context, toggle) => AppBarIconButton(
        icon: icon,
        tooltip: tooltip,
        inContent: inContent,
        onPressed: toggle,
      ),
      items: [for (final option in options.entries) menuItem(option)],
    );
  }
}
