import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:authentication/backup/automatic_backup.dart';
import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/main_navigation_screen.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class AuthApp extends ConsumerStatefulWidget {
  const AuthApp({super.key});

  @override
  ConsumerState<AuthApp> createState() => _AuthAppState();
}

final externalLinksProvider = Provider<Stream<String>>((ref) {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
    return const Stream.empty();
  }
  return AppLinks().stringLinkStream;
});

class _AuthAppState extends ConsumerState<AuthApp> with WidgetsBindingObserver {
  final navigatorKey = GlobalKey<NavigatorState>();
  final toastAnchorKey = GlobalKey();
  StreamSubscription<String>? links;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    links = ref
        .read(externalLinksProvider)
        .listen(
          _handleLink,
          onError: (Object error, StackTrace stack) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              final context = toastAnchorKey.currentContext;
              if (mounted && context != null) {
                showAppToast(
                  context,
                  AppLocalizations.of(context)!.externalAccountUnavailable,
                );
              }
            });
            WidgetsBinding.instance.ensureVisualUpdate();
          },
        );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    links?.cancel();
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ref.read(screenProtectionSupportedProvider)) {
      ref.invalidate(screenProtectionProvider);
    }
  }

  void _handleLink(String link) {
    if (!link.toLowerCase().startsWith('otpauth:')) return;
    final route = externalAccountRoute(link);
    final navigator = navigatorKey.currentState;
    if (navigator != null) {
      navigator.push(route);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) navigatorKey.currentState?.push(route);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(automaticBackupProvider);
    final settings = ref.watch(settingsProvider).value;
    final integers = ref.watch(integerSettingsProvider).value;
    final mode = integers?[themeModeKey] ?? 0;
    final accent = integers?[accentColorKey] ?? 0;
    final language = integers?[languageKey] ?? 0;
    final dynamicEnabled = settings?[dynamicColorKey] ?? true;
    final protectSupported = ref.watch(screenProtectionSupportedProvider);
    final protection = protectSupported
        ? ref.watch(screenProtectionProvider)
        : null;
    final system =
        MediaQuery.maybePlatformBrightnessOf(context) ??
        View.of(context).platformDispatcher.platformBrightness;
    final brightness = switch (mode) {
      1 => Brightness.light,
      2 || 3 => Brightness.dark,
      _ => system,
    };
    final dynamic = dynamicEnabled
        ? ref.watch(systemColorsProvider).value
        : null;
    final colors = appColorScheme(
      brightness,
      brightness == Brightness.dark ? dynamic?.dark : dynamic?.light,
      accent,
      mode == 3 || mode == 4,
    );
    return CupertinoApp(
      navigatorKey: navigatorKey,
      title: 'Authentication',
      debugShowCheckedModeBanner: false,
      theme: appTheme(colorScheme: colors),
      locale: language == 0 ? null : Locale(languageCodes[language - 1]),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final navigator = GlassTheme(
          data: GlassThemeData.simple(
            quality: appGlassQuality,
            brightness: colors.brightness,
          ),
          child: GlassNavigationShell(child: child!),
        );
        final blocked =
            protection != null &&
            (protection.isLoading ||
                protection.hasError ||
                !protection.hasValue);
        return AppStyle(
          colors: colors,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                excluding: blocked,
                child: ExcludeFocus(
                  excluding: blocked,
                  child: TickerMode(
                    enabled: !blocked,
                    child: IgnorePointer(ignoring: blocked, child: navigator),
                  ),
                ),
              ),
              if (blocked)
                ColoredBox(
                  color: colors.surface,
                  child: DefaultTextStyle(
                    style: TextStyle(fontSize: 16, color: colors.onSurface),
                    child: SafeArea(
                      child: Center(
                        child: protection.hasError
                            ? SingleChildScrollView(
                                padding: const EdgeInsets.all(24),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 440,
                                  ),
                                  child: AppGlassCard(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          CupertinoIcons.exclamationmark_shield,
                                          size: 32,
                                          color: colors.error,
                                        ),
                                        const SizedBox(height: 16),
                                        Text(
                                          AppLocalizations.of(context)!
                                              .screenProtectionFailure,
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 16),
                                        AppButton(
                                          onPressed: () => ref.invalidate(
                                            screenProtectionProvider,
                                          ),
                                          child: Text(
                                            AppLocalizations.of(context)!
                                                .screenProtectionRetry,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              )
                            : const GlassProgressIndicator.circular(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
      localeResolutionCallback: (locale, supportedLocales) {
        // 如果当前系统语言在支持的语言列表中，直接返回
        if (locale != null) {
          for (final supportedLocale in supportedLocales) {
            if (supportedLocale.languageCode == locale.languageCode) {
              return supportedLocale;
            }
          }
        }
        // 如果不支持当前语言，回退到英文
        return const Locale('en');
      },
      home: MainNavigationScreen(key: toastAnchorKey),
      onGenerateRoute: onGenerateRoute,
    );
  }
}

final systemColorsProvider =
    FutureProvider<({AppColors light, AppColors dark})?>((ref) async {
      try {
        final palette = await DynamicColorPlugin.getCorePalette();
        if (palette != null) {
          return (
            light: colorsFromPalette(palette, Brightness.light),
            dark: colorsFromPalette(palette, Brightness.dark),
          );
        }
      } catch (_) {
        // A platform can expose an accent even when the full palette is unavailable.
      }
      try {
        final accent = await DynamicColorPlugin.getAccentColor();
        if (accent != null) {
          return (
            light: colorsFromSeed(accent.toARGB32(), Brightness.light),
            dark: colorsFromSeed(accent.toARGB32(), Brightness.dark),
          );
        }
      } catch (_) {
        // Unsupported system colors retain the user's local palette.
      }
      return null;
    });
