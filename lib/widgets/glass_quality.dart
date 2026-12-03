import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

// Standalone widget trees and unsupported renderers use the shader-free path.
bool glassShadersReady = false;

GlassQuality get appGlassQuality {
  if (!glassShadersReady) {
    return GlassQuality.minimal;
  }
  return !kIsWeb && ui.ImageFilter.isShaderFilterSupported
      ? GlassQuality.premium
      : GlassQuality.standard;
}

// The input preset from the liquid_glass_widgets example catalog.
const appInputGlassSettings = LiquidGlassSettings(
  blur: 20,
  thickness: 10,
  glassColor: ui.Color.fromRGBO(255, 255, 255, 0.12),
  lightAngle: 0.75 * math.pi,
  lightIntensity: 0.7,
  ambientStrength: 0.4,
  saturation: 1.2,
  refractiveIndex: 0.7,
  chromaticAberration: 0,
);
