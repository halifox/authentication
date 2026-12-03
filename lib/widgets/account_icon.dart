import 'dart:convert';

import 'package:authentication/storage/icon_data.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AccountIcon extends StatelessWidget {
  const AccountIcon({
    required this.icon,
    super.key,
    this.size = 28,
    this.color,
  });
  final String icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? AppStyle.of(context).colorScheme.onPrimary;
    final fallback = Icon(CupertinoIcons.photo, size: size, color: foreground);
    if (isCustomIcon(icon)) {
      try {
        final svg = icon.startsWith(customSvgPrefix);
        final bytes = base64Decode(
          icon.substring(
            svg ? customSvgPrefix.length : customIconPrefix.length,
          ),
        );
        if (svg) {
          return SvgPicture.string(
            utf8.decode(bytes),
            width: size,
            height: size,
          );
        }
        return ClipRSuperellipse(
          borderRadius: BorderRadius.circular(size / 4),
          child: Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback,
          ),
        );
      } catch (_) {
        return fallback;
      }
    }
    return SvgPicture.asset(
      icon,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(foreground, BlendMode.srcIn),
    );
  }
}
