import 'dart:math' as math;

import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:flutter/cupertino.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController controller = MobileScannerController(
    autoStart: false,
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool detected = false;
  bool startupFailed = false;
  bool torchChanging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await controller.start();
      } catch (_) {
        if (mounted) setState(() => startupFailed = true);
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ValueListenableBuilder<MobileScannerState>(
      valueListenable: controller,
      builder: (context, state, _) => AppScaffold(
        appBar: CustomAppBar(
          title: l10n.scan,
          rightIcon: state.torchState == TorchState.on
              ? CupertinoIcons.bolt_slash
              : CupertinoIcons.bolt,
          rightTooltip:
              !state.isRunning || state.torchState == TorchState.unavailable
              ? l10n.torchUnavailable
              : state.torchState == TorchState.on
              ? l10n.torchOff
              : l10n.torchOn,
          rightOnPressed: torchChanging
              ? null
              : (_) async {
                  if (torchChanging) return;
                  if (!state.isRunning ||
                      state.torchState == TorchState.unavailable) {
                    showAppToast(context, l10n.torchUnavailable);
                    return;
                  }
                  setState(() => torchChanging = true);
                  try {
                    await controller.toggleTorch();
                  } catch (_) {
                    if (context.mounted) {
                      showAppToast(context, l10n.torchUnavailable);
                    }
                  } finally {
                    if (mounted) setState(() => torchChanging = false);
                  }
                },
        ),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            const AppPageHeader(),
            SliverFillRemaining(
              child: MobileScanner(
                controller: controller,
                placeholderBuilder: (context) => startupFailed
                    ? const _ScannerUnavailable()
                    : Center(
                        child: GlassProgressIndicator.circular(
                          size: 24,
                          strokeWidth: 3,
                          color: AppStyle.of(context).colorScheme.primary,
                          semanticLabel: l10n.scanQRCode,
                        ),
                      ),
                errorBuilder: (_, _) => const _ScannerUnavailable(),
                overlayBuilder: (_, _) => const ExcludeSemantics(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ScannerGuide(),
                      size: Size.infinite,
                    ),
                  ),
                ),
                onDetect: (capture) {
                  if (detected ||
                      !mounted ||
                      ModalRoute.of(context)?.isCurrent != true ||
                      capture.barcodes.isEmpty) {
                    return;
                  }
                  detected = true;
                  Navigator.pop(context, capture);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerUnavailable extends StatelessWidget {
  const _ScannerUnavailable();

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                CupertinoIcons.camera,
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
                size: 32,
              ),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  AppLocalizations.of(context)!.scannerUnavailable,
                  textAlign: TextAlign.center,
                  style: style.textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Frames the live image without adding a refractive layer over the camera.
class _ScannerGuide extends CustomPainter {
  const _ScannerGuide();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 4) return;

    final side = math.min(320.0, size.shortestSide * .72);
    final frame = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: side,
        height: side,
      ),
      Radius.circular(math.min(26, side / 6)),
    );
    final shade = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRRect(frame);
    canvas.drawPath(shade, Paint()..color = const Color(0x66000000));
    canvas.drawRRect(
      frame,
      Paint()
        ..color = CupertinoColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_ScannerGuide oldDelegate) => false;
}
