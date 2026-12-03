import 'dart:async';

import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void showAppToast(
  BuildContext context,
  String message, {
  Duration duration = const Duration(seconds: 3),
}) {
  GlassToast.show(
    context,
    message: message,
    type: GlassToastType.neutral,
    position: GlassToastPosition.top,
    quality: appGlassQuality,
    duration: duration,
  );
}

/// The solid form card from the component catalog's input demo.
class AppFormFields extends StatelessWidget {
  const AppFormFields({
    required this.children,
    required this.submitLabel,
    required this.onSubmit,
    super.key,
  });

  final List<Widget> children;
  final String submitLabel;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) => GlassContainer.card(
    surfaceStyle: GlassSurfaceStyle.solid,
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        ...children,
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: GlassButton.custom(
            onTap: onSubmit ?? () {},
            enabled: onSubmit != null,
            shape: const LiquidRoundedSuperellipse(borderRadius: 12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Center(
                  child: Text(
                    submitLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: CupertinoColors.label.resolveFrom(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Shared labels and validation around the library's native input well.
class AppTextField extends StatelessWidget {
  const AppTextField({
    required this.label,
    this.controller,
    this.focusNode,
    this.errorText,
    this.helperText,
    this.suffixIcon,
    this.suffixAction,
    this.onSuffixTap,
    this.suffixTooltip,
    this.enabled = true,
    this.obscureText = false,
    this.sensitive = false,
    this.nativePassword = false,
    this.autofocus = false,
    this.prefixIcon,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.maxLength,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? errorText;
  final String? helperText;
  final Widget? suffixIcon;
  final Widget? suffixAction;
  final VoidCallback? onSuffixTap;
  final String? suffixTooltip;
  final bool enabled;
  final bool obscureText;
  final bool sensitive;
  final bool nativePassword;
  final bool autofocus;
  final Widget? prefixIcon;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final int? maxLength;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => GlassFormField(
    label: label,
    errorText: errorText,
    helperText: helperText,
    child: Semantics(
      label: label,
      child: nativePassword
          ? GlassPasswordField(
              controller: controller,
              focusNode: focusNode,
              placeholder: '$label…',
              surfaceStyle: GlassSurfaceStyle.solid,
              enabled: enabled,
              autofocus: autofocus,
              textInputAction: textInputAction,
              inputFormatters: inputFormatters,
              showPasswordSemanticLabel: AppLocalizations.of(context)!
                  .revealPassword,
              hidePasswordSemanticLabel: AppLocalizations.of(context)!
                  .hidePassword,
              onChanged: onChanged,
              onSubmitted:
                  onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
            )
          : _buildTextField(context),
    ),
  );

  Widget _buildTextField(BuildContext context) {
    final action = onSuffixTap == null
        ? suffixAction
        : GlassButton.custom(
            onTap: onSuffixTap!,
            enabled: enabled,
            width: 44,
            height: 44,
            style: GlassButtonStyle.transparent,
            surfaceStyle: GlassSurfaceStyle.solid,
            label:
                suffixTooltip ??
                (obscureText
                    ? AppLocalizations.of(context)!.revealPassword
                    : AppLocalizations.of(context)!.hidePassword),
            child: IconTheme(
              data: IconThemeData(
                size: 20,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
              ),
              child: suffixIcon ?? const SizedBox.shrink(),
            ),
          );
    final field = GlassTextField(
      placeholder: '$label…',
      prefixIcon: prefixIcon,
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      autofocus: autofocus,
      obscureText: obscureText,
      keyboardType:
          keyboardType ??
          (sensitive ? TextInputType.visiblePassword : TextInputType.text),
      textInputAction: textInputAction,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      suffixIcon: action == null ? suffixIcon : const SizedBox(width: 32),
      surfaceStyle: GlassSurfaceStyle.solid,
      minHeight: 44,
      onChanged: onChanged,
      onSubmitted:
          onSubmitted ??
          (_) {
            if (textInputAction == TextInputAction.next) {
              FocusScope.of(context).nextFocus();
            } else {
              FocusScope.of(context).unfocus();
            }
          },
    );
    if (action == null) return field;
    // Place the 44-point target over the input padding without adding its
    // height to the content measured by GlassTextField.
    return Stack(
      alignment: AlignmentDirectional.centerEnd,
      children: [
        field,
        PositionedDirectional(end: 4, child: TextFieldTapRegion(child: action)),
      ],
    );
  }
}

/// Standard text and icon actions with room for long translations.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.onPressed,
    required this.child,
    this.icon,
    this.prominent = true,
    this.destructive = false,
    this.glass = true,
    this.minHeight = 48,
    super.key,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Widget? icon;
  final bool prominent;
  final bool destructive;

  /// Set to false for primary actions inside an existing glass platter.
  final bool glass;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final colors = AppStyle.of(context).colorScheme;
    final enabled = onPressed != null;
    final refracts = prominent && glass;
    final height = minHeight < 48 ? 48.0 : minHeight;
    final foreground = !enabled
        ? colors.onSurfaceVariant
        : prominent
        ? destructive
              ? colors.onError
              : colors.onPrimary
        : destructive
        ? colors.error
        : colors.primary;
    return GlassButton.custom(
      onTap: onPressed ?? () {},
      enabled: enabled,
      shape: LiquidRoundedRectangle(borderRadius: height / 2),
      style: switch ((enabled, prominent, refracts)) {
        (true, true, _) => GlassButtonStyle.prominent,
        (false, _, true) => GlassButtonStyle.filled,
        _ => GlassButtonStyle.transparent,
      },
      surfaceStyle: refracts
          ? GlassSurfaceStyle.glass
          : GlassSurfaceStyle.solid,
      useOwnLayer: refracts,
      quality: refracts ? appGlassQuality : null,
      tintColor: enabled && prominent && destructive ? colors.error : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: height, minWidth: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: foreground,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
            child: IconTheme.merge(
              data: IconThemeData(size: 18, color: foreground),
              child: icon == null
                  ? child
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        icon!,
                        const SizedBox(width: 8),
                        Flexible(child: child),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppPickerField<T> extends StatelessWidget {
  const AppPickerField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.icon,
    super.key,
  });
  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return GlassFormField(
      label: label,
      child: GlassMenu(
        menuSemanticLabel: label,
        menuPadding: appMenuPadding,
        menuWidth: appMenuWidth(context),
        autoAdjustToScreen: true,
        quality: appGlassQuality,
        triggerBuilder: (_, toggle) => GlassPicker(
          value: options[value],
          placeholder: '$label…',
          semanticLabel: label,
          icon: icon == null ? null : Icon(icon),
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
            toggle();
          },
        ),
        items: appChoiceMenuItems(
          context,
          options: options,
          value: value,
          onSelected: onChanged,
        ),
      ),
    );
  }
}

/// Selection stays in the Cupertino control family on every platform.
class AppSelectableText extends StatelessWidget {
  const AppSelectableText(this.data, {this.style, super.key});
  final String data;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => SelectableRegion(
    selectionControls: cupertinoTextSelectionHandleControls,
    contextMenuBuilder: (context, state) =>
        CupertinoAdaptiveTextSelectionToolbar.buttonItems(
          anchors: state.contextMenuAnchors,
          buttonItems: state.contextMenuButtonItems,
        ),
    child: Text(
      data,
      style: style,
      selectionColor: AppStyle.of(context).colorScheme.primaryContainer,
    ),
  );
}

/// Hover and touch hints without introducing another control or focus stop.
class AppTooltip extends StatefulWidget {
  const AppTooltip({required this.message, required this.child, super.key});
  final String message;
  final Widget child;

  @override
  State<AppTooltip> createState() => _AppTooltipState();
}

class _AppTooltipState extends State<AppTooltip> {
  Timer? delay;
  Timer? dismiss;
  OverlayEntry? entry;

  void hide() {
    delay?.cancel();
    dismiss?.cancel();
    entry?.remove();
    entry?.dispose();
    entry = null;
  }

  void show() {
    if (!mounted || entry != null) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    final box = context.findRenderObject() as RenderBox;
    final overlayBox = overlay.context.findRenderObject() as RenderBox;
    final origin = box.localToGlobal(Offset.zero, ancestor: overlayBox);
    final inset = (overlayBox.size.width / 2).clamp(0.0, 16.0);
    final width = (overlayBox.size.width - inset * 2).clamp(0.0, 240.0);
    if (width == 0) return;
    final left = (origin.dx + (box.size.width - width) / 2).clamp(
      inset,
      overlayBox.size.width - width - inset,
    );
    final below = origin.dy < 100;
    final style = AppStyle.of(context);
    entry = OverlayEntry(
      builder: (_) => Positioned(
        left: left,
        width: width,
        top: below ? origin.dy + box.size.height + 8 : null,
        bottom: below ? null : overlayBox.size.height - origin.dy + 8,
        child: IgnorePointer(
          child: GlassContainer(
            quality: appGlassQuality,
            useOwnLayer: true,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              widget.message,
              textAlign: TextAlign.center,
              style: style.textTheme.bodyMedium!.copyWith(
                color: style.colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry!);
    dismiss = Timer(const Duration(seconds: 3), hide);
  }

  @override
  void dispose() {
    hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    tooltip: widget.message,
    child: MouseRegion(
      onEnter: (_) => show(),
      onExit: (_) => hide(),
      child: Listener(
        onPointerDown: (_) {
          delay?.cancel();
          delay = Timer(const Duration(milliseconds: 500), show);
        },
        onPointerUp: (_) {
          delay?.cancel();
        },
        onPointerCancel: (_) => hide(),
        child: widget.child,
      ),
    ),
  );
}
