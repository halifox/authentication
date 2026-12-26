import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/account.dart';
import 'package:authentication/screens/add_account_screen.dart';
import 'package:authentication/screens/categories_screen.dart';
import 'package:authentication/screens/icon_selection_screen.dart';
import 'package:authentication/screens/main_navigation_screen.dart';
import 'package:authentication/screens/migration_guide_screen.dart';
import 'package:authentication/screens/qr_scanner_screen.dart';
import 'package:authentication/screens/settings_screen.dart';
import 'package:authentication/screens/token_form_screen.dart';
import 'package:authentication/screens/token_list_screen.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:flutter/cupertino.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class AppRoutes {
  static const home = '/';
  static const searchResults = '/search-results';
  static const backupHub = '/backup';
  static const add = '/add';
  static const importFile = '/add/import';
  static const exportFile = '/settings/export';
  static const settings = '/settings';
  static const settingsHideCodeAfter = '/settings/hide-code-after';
  static const settingsCodeGrouping = '/settings/code-grouping';
  static const settingsTheme = '/settings/theme';
  static const settingsAccent = '/settings/accent';
  static const settingsLanguage = '/settings/language';
  static const settingsAccountView = '/settings/account-view';
  static const categories = '/categories';
  static const form = '/form';
  static const scan = '/scan';
  static const icons = '/icons';
  static const migrationGuides = '/migration-guides';
  static const userGuide = '/user-guide';
  static const about = '/about';
  static const automaticBackup = '/automatic-backup';
  static const password = '/password';
}

Route<void> externalAccountRoute(String name) {
  OtpAccount? account;
  int? pinLength;
  try {
    if (name.length > 65536) throw const FormatException();
    if (Uri.parse(name).host.toLowerCase() == 'yaotp') {
      final parsed = parseYandexProvisioning(name);
      account = parsed.account;
      pinLength = parsed.pinLength;
    } else {
      account = parseOtpUri(name, detectSteam: true)..validate();
    }
  } catch (_) {
    // Never include an external URI or parsing exception in the UI or route.
  }
  final parsedAccount = account;
  return CupertinoPageRoute<void>(
    settings: const RouteSettings(name: '/external-account'),
    builder: (context) => parsedAccount == null
        ? AppScaffold(
            appBar: CustomAppBar(
              title: AppLocalizations.of(context)!.externalAccount,
            ),
            body: AppPageScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Text(
                      AppLocalizations.of(context)!.externalAccountInvalid,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          )
        : TokenFormScreen(
            initialEntry: parsedAccount,
            expectedPinLength: pinLength,
            returnToOrigin: true,
          ),
  );
}

Route<dynamic> onGenerateRoute(RouteSettings settings) {
  final Widget screen = switch (settings.name) {
    AppRoutes.home => const MainNavigationScreen(),
    AppRoutes.searchResults => TokenListScreen(
      searchQuery:
          (settings.arguments as ({String query, int categoryId})).query,
      initialCategory:
          (settings.arguments as ({String query, int categoryId})).categoryId,
    ),
    AppRoutes.add => const AddAccountScreen(),
    AppRoutes.backupHub => const AddAccountScreen(
      page: AccountActionPage.backupHub,
    ),
    AppRoutes.importFile => const AddAccountScreen(
      page: AccountActionPage.importFile,
    ),
    AppRoutes.exportFile => const AddAccountScreen(
      page: AccountActionPage.exportFile,
    ),
    AppRoutes.settings => const SettingsScreen(),
    AppRoutes.settingsHideCodeAfter => const SettingOptionsScreen(
      SettingChoice.hideCodeAfter,
    ),
    AppRoutes.settingsCodeGrouping => const SettingOptionsScreen(
      SettingChoice.codeGrouping,
    ),
    AppRoutes.settingsTheme => const SettingOptionsScreen(SettingChoice.theme),
    AppRoutes.settingsAccent => const SettingOptionsScreen(
      SettingChoice.accent,
    ),
    AppRoutes.settingsLanguage => const SettingOptionsScreen(
      SettingChoice.language,
    ),
    AppRoutes.settingsAccountView => const SettingOptionsScreen(
      SettingChoice.accountView,
    ),
    AppRoutes.categories => const CategoriesScreen(),
    AppRoutes.form => TokenFormScreen(
      initialEntry: settings.arguments as OtpAccount?,
    ),
    AppRoutes.scan => const QrScannerScreen(),
    AppRoutes.icons => const IconSelectionScreen(),
    AppRoutes.migrationGuides => const MigrationGuideScreen(),
    AppRoutes.userGuide => const UserGuideScreen(),
    AppRoutes.about => const AboutScreen(),
    AppRoutes.automaticBackup => const AutomaticBackupScreen(),
    AppRoutes.password => const PasswordScreen(),
    _ => const _UnavailableRouteScreen(),
  };
  if (settings.name == AppRoutes.icons) {
    return CupertinoPageRoute<String>(
      settings: settings,
      builder: (_) => screen,
    );
  }
  if (settings.name == AppRoutes.scan) {
    return CupertinoPageRoute<BarcodeCapture>(
      settings: settings,
      builder: (_) => screen,
    );
  }
  final safeSettings = screen is _UnavailableRouteScreen
      ? const RouteSettings(name: '/unavailable')
      : settings;
  return CupertinoPageRoute<void>(
    settings: safeSettings,
    builder: (_) => screen,
  );
}

class _UnavailableRouteScreen extends StatelessWidget {
  const _UnavailableRouteScreen();

  static void _leave(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      appBar: CustomAppBar(title: l10n.tip, leftOnPressed: _leave),
      body: AppPageScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(l10n.pageUnavailable, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  AppButton(
                    onPressed: () => _leave(context),
                    child: Text(
                      CupertinoLocalizations.of(context).backButtonLabel,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
