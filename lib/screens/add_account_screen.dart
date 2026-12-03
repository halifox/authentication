import 'dart:typed_data';

import 'package:authentication/actions/qr_actions.dart';
import 'package:authentication/backup/authpro_import.dart';
import 'package:authentication/backup/backup.dart';
import 'package:authentication/backup/backup_provider.dart';
import 'package:authentication/backup/ente_import.dart';
import 'package:authentication/backup/freeotp_import.dart';
import 'package:authentication/backup/grouped_import.dart';
import 'package:authentication/backup/kdbx_decrypt.dart';
import 'package:authentication/backup/kdbx_import.dart';
import 'package:authentication/backup/lastpass_import.dart';
import 'package:authentication/backup/legacy_import.dart';
import 'package:authentication/backup/totp_auth_import.dart';
import 'package:authentication/backup/twofas_import.dart';
import 'package:authentication/backup/uri_backup_import.dart';
import 'package:authentication/backup/winauth_import.dart';
import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/otp/migration.dart';
import 'package:authentication/otp/otp_provider.dart';
import 'package:authentication/router/app_router.dart';
import 'package:authentication/screens/auth_error_localization.dart';
import 'package:authentication/settings/settings.dart';
import 'package:authentication/settings/settings_provider.dart';
import 'package:authentication/widgets/action_result_sheet.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class _AccountAction {
  const _AccountAction(this.icon, this.label, this.onTap, {this.group = 0});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int group;
}

enum AccountActionPage { add, backupHub, importFile, exportFile }

class AddAccountScreen extends ConsumerWidget {
  /// 创建添加账号页面。
  const AddAccountScreen({
    super.key,
    this.page = AccountActionPage.add,
    this.root = false,
  });
  final AccountActionPage page;
  final bool root;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final busy =
        ref.watch(accountOperationsProvider).isLoading ||
        ref.watch(backupOperationsProvider).isLoading;

    final (title, options) = switch (page) {
      AccountActionPage.add => (
        l10n.add,
        [
          _AccountAction(
            CupertinoIcons.camera,
            l10n.scanQRCode,
            () => _handleScan(context, ref),
          ),
          _AccountAction(
            CupertinoIcons.photo_on_rectangle,
            l10n.uploadQRCode,
            () => _handleUpload(context, ref),
          ),
          _AccountAction(
            CupertinoIcons.keyboard,
            l10n.enterKey,
            () => Navigator.pushNamed(context, AppRoutes.form),
          ),
          _AccountAction(
            CupertinoIcons.arrow_up_doc,
            l10n.importFile,
            () => Navigator.pushNamed(context, AppRoutes.importFile),
            group: 1,
          ),
          _AccountAction(
            CupertinoIcons.question_circle,
            l10n.migrationGuides,
            () => Navigator.pushNamed(context, AppRoutes.migrationGuides),
            group: 1,
          ),
        ],
      ),
      AccountActionPage.backupHub => (
        l10n.backupHubTitle,
        [
          _AccountAction(
            CupertinoIcons.arrow_down_doc,
            l10n.exportAppBackup,
            () => _handleBackup(context, ref),
          ),
          _AccountAction(
            CupertinoIcons.arrow_counterclockwise,
            l10n.restoreAppBackup,
            () => _handleRestore(context, ref),
          ),
          _AccountAction(
            CupertinoIcons.arrow_up_doc,
            l10n.importOtherFormats,
            () => Navigator.pushNamed(context, AppRoutes.importFile),
            group: 1,
          ),
          _AccountAction(
            CupertinoIcons.square_arrow_up,
            l10n.exportOtherFormats,
            () => Navigator.pushNamed(context, AppRoutes.exportFile),
            group: 1,
          ),
          _AccountAction(
            CupertinoIcons.clock,
            l10n.automaticBackup,
            () => Navigator.pushNamed(context, AppRoutes.automaticBackup),
            group: 1,
          ),
        ],
      ),
      AccountActionPage.importFile => (
        l10n.importFile,
        [
          _AccountAction(
            CupertinoIcons.arrow_up_doc,
            l10n.restoreAppBackup,
            () => _handleRestore(context, ref),
          ),
          _AccountAction(
            CupertinoIcons.text_badge_plus,
            l10n.importUriList,
            () => _handleUriImport(context, ref),
            group: 1,
          ),
          _AccountAction(
            CupertinoIcons.lock_open,
            l10n.encryptedUriImport,
            () => _handleUriImport(context, ref, encrypted: true),
            group: 1,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.legacyImport,
            () => _handleLegacyImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.tokenListImport,
            () => _handleTokenListImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.vaultImport,
            () => _handleVaultImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.groupedImport,
            () => _handleGroupedImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.uriBackupImport,
            () => _handleUriBackupImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.freeOtpImport,
            () => _handleFreeOtpImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.totpAuthImport,
            () => _handleTotpAuthImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.winAuthImport,
            () => _handleWinAuthImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.plusImport,
            () => _handleWinAuthImport(context, ref, accountsZip: true),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.lock_open,
            l10n.kdbxImport,
            () => _handleKdbxImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.lastPassImport,
            () => _handleLastPassImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.twoFasImport,
            () => _handleTwoFasImport(context, ref),
            group: 2,
          ),
          _AccountAction(
            CupertinoIcons.doc,
            l10n.authproImport,
            () => _handleAuthproImport(context, ref),
            group: 2,
          ),
        ],
      ),
      AccountActionPage.exportFile => (
        l10n.exportFile,
        [
          _AccountAction(
            CupertinoIcons.arrow_down_doc,
            l10n.exportAppBackup,
            () => _handleBackup(context, ref),
          ),
          _AccountAction(
            CupertinoIcons.list_bullet,
            l10n.exportUriList,
            () => _handleUriExport(context, ref),
            group: 1,
          ),
          _AccountAction(
            CupertinoIcons.globe,
            l10n.exportHtml,
            () => _handleHtmlExport(context, ref),
            group: 1,
          ),
        ],
      ),
    };
    final style = AppStyle.of(context);
    final colors = style.colorScheme;
    final sections = [
      for (final group in {for (final option in options) option.group})
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
                child: Semantics(
                  header: true,
                  child: Text(
                    switch ((page, group)) {
                      (AccountActionPage.add, 0) => l10n.addMethods,
                      (AccountActionPage.add, _) => l10n.settingsHelp,
                      (AccountActionPage.backupHub, 0) => l10n.appBackupGroup,
                      (AccountActionPage.backupHub, _) => l10n.settingsData,
                      (AccountActionPage.importFile, 0) => l10n.appBackupGroup,
                      (AccountActionPage.importFile, 1) => l10n.uriFormats,
                      (AccountActionPage.importFile, _) => l10n.otherSources,
                      (AccountActionPage.exportFile, 0) => l10n.appBackupGroup,
                      (AccountActionPage.exportFile, _) => l10n.plainExports,
                    },
                    style: style.textTheme.labelLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              AppGlassCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (index, option)
                        in options
                            .where((option) => option.group == group)
                            .indexed) ...[
                      if (index > 0)
                        const GlassDivider(indent: 16, endIndent: 16),
                      GlassListTile(
                        leading: SizedBox.square(
                          dimension: group == 0 ? 42 : 32,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: group == 0 && !busy
                                  ? colors.primary
                                  : colors.surfaceContainer,
                              shape: ContinuousRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  group == 0 ? 20 : 14,
                                ),
                              ),
                            ),
                            child: Icon(
                              option.icon,
                              size: group == 0 ? 22 : 17,
                              color: group == 0 && !busy
                                  ? colors.onPrimary
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                        title: Text(option.label),
                        titleStyle: busy
                            ? style.textTheme.bodyLarge?.copyWith(
                                color: colors.onSurfaceVariant,
                              )
                            : group == 0
                            ? style.textTheme.titleMedium
                            : style.textTheme.bodyLarge,
                        trailing: busy ? null : GlassListTile.chevron,
                        onTap: busy ? null : option.onTap,
                      ),
                    ],
                    if (page == AccountActionPage.backupHub && group == 1) ...[
                      const GlassDivider(indent: 16, endIndent: 16),
                      AppSwitchTile(
                        label: l10n.backupReminders,
                        value:
                            ref
                                .watch(settingsProvider)
                                .value?[backupRemindersKey] ??
                            true,
                        onChanged:
                            ref.watch(settingsOperationsProvider).isLoading
                            ? null
                            : (value) => ref
                                  .read(settingsOperationsProvider.notifier)
                                  .update(backupRemindersKey, value),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
    ];

    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(
        title: title,
        leftIcon: root ? null : CupertinoIcons.back,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final twoColumns =
              constraints.maxWidth >= 720 &&
              MediaQuery.textScalerOf(context).scale(16) <= 22;
          if (!twoColumns) return AppPageList(children: sections);
          return AppPageList(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      children: sections.take(sections.length - 1).toList(),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(child: sections.last),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<String?> _scanNext(BuildContext context) async {
    final capture = await Navigator.pushNamed<BarcodeCapture>(
      context,
      AppRoutes.scan,
    );
    if (capture == null || capture.barcodes.isEmpty) return null;
    return capture.barcodes.first.rawValue;
  }

  Future<String?> _uploadNext(BuildContext context) async {
    final file = await pickQrImage();
    if (file == null) return null;
    final size = await file.length();
    if (size != null && size > maxQrImageBytes) {
      throw const FormatException('Image too large.');
    }
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
      if (buffer.length + chunk.length > maxQrImageBytes) {
        throw const FormatException('Image too large.');
      }
      buffer.add(chunk);
    }
    return compute(decodeQrImage, buffer.takeBytes());
  }

  Future<void> _handleScan(BuildContext context, WidgetRef ref) async {
    if (!ref.read(qrPlatformSupportedProvider)) {
      await _showNotSupported(context);
      return;
    }
    final code = await _scanNext(context);
    if (code != null && context.mounted) {
      await _processQrCode(context, ref, code, next: () => _scanNext(context));
    }
  }

  Future<void> _handleUpload(BuildContext context, WidgetRef ref) async {
    try {
      final code = await _uploadNext(context);
      if (code != null && context.mounted) {
        await _processQrCode(
          context,
          ref,
          code,
          next: () => _uploadNext(context),
        );
      }
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          AppLocalizations.of(context)!.tip,
          AppLocalizations.of(context)!.unsupportedQRCode,
        );
      }
    }
  }

  Future<void> _handleMigration(
    BuildContext context,
    WidgetRef ref,
    String code,
    Future<String?> Function()? next,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final collector = MigrationCollector();
    try {
      collector.add(parseMigrationUri(code));
      while (!collector.complete) {
        if (next == null || !context.mounted) return;
        final proceed = await showCupertinoModalPopup<bool>(
          context: context,
          builder: (_) => ActionResultSheet(
            state: 0,
            title: l10n.migrationTitle,
            message: l10n.migrationNext(collector.received, collector.size),
            falseButtonVisible: true,
          ),
        );
        if (proceed != true || !context.mounted) return;
        final nextCode = await next();
        if (nextCode == null || !context.mounted) return;
        collector.add(parseMigrationUri(nextCode));
      }
      final accounts = collector.finish();
      if (!context.mounted) return;
      final preview = await ref
          .read(backupOperationsProvider.notifier)
          .previewAccounts(accounts);
      if (!context.mounted) return;
      final proceed = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (_) => ActionResultSheet(
          state: 0,
          title: l10n.warning,
          message:
              '${l10n.migrationConfirm(accounts.length)}\n\n'
              '${l10n.importAccountCounts(preview.newCount, preview.updateCount)}',
          falseButtonVisible: true,
        ),
      );
      if (proceed != true || !context.mounted) return;
      final count = await ref
          .read(accountOperationsProvider.notifier)
          .importMigration(accounts, expectedRevision: preview.revision);
      if (context.mounted) {
        await _showResult(
          context,
          1,
          l10n.importSuccess,
          l10n.migrationImported(count),
        );
        if (context.mounted) Navigator.pop(context);
      }
    } on ImportPreviewExpired {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.importPreviewExpired,
        );
      }
    } catch (_) {
      if (context.mounted) {
        await _showResult(context, 0, l10n.importFailed, l10n.migrationInvalid);
      }
    }
  }

  Future<void> _processQrCode(
    BuildContext context,
    WidgetRef ref,
    String code, {
    bool forceUpdate = false,
    Future<String?> Function()? next,
  }) async {
    if (Uri.tryParse(code)?.scheme.toLowerCase() == 'otpauth-migration') {
      await _handleMigration(context, ref, code, next);
      return;
    }
    final uri = Uri.tryParse(code);
    if (uri?.scheme.toLowerCase() == 'otpauth' &&
        uri?.host.toLowerCase() == 'yaotp') {
      await Navigator.push(context, externalAccountRoute(code));
      return;
    }
    final result = await ref
        .read(accountOperationsProvider.notifier)
        .scan(code, forceUpdate: forceUpdate);

    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context)!;

    if (result is QrProcessSuccess) {
      if (context.mounted) {
        await _showResult(context, 1, l10n.tip, l10n.addSuccess);
        if (context.mounted) Navigator.pop(context);
      }
    } else if (result is QrProcessConflict) {
      if (context.mounted) {
        final confirm = await showCupertinoModalPopup<bool>(
          context: context,
          builder: (ctx) => ActionResultSheet(
            state: 0,
            title: l10n.warning,
            message: l10n.tokenExists(
              result.pending.issuer,
              result.pending.account,
            ),
            falseButtonVisible: true,
          ),
        );
        if (confirm == true && context.mounted) {
          await _processQrCode(context, ref, code, forceUpdate: true);
        }
      }
    } else if (result is QrProcessError) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.tip,
          result.code.getLocalizedMessage(context),
        );
      }
    }
  }

  Future<String?> _passwordDialog(BuildContext context) async {
    final result =
        await showCupertinoDialog<({String password, bool useAppPassword})>(
          barrierDismissible: true,
          context: context,
          builder: (_) => const _BackupPasswordDialog(export: false),
        );
    return result?.password;
  }

  Future<void> _handleRestore(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      if (!context.mounted) return;
      String? password;
      if (Backup.isEncrypted(bytes)) {
        password = await _passwordDialog(context);
        if (password == null || !context.mounted) return;
      }
      final document = password == null
          ? await decodeBackupDocument(bytes, null)
          : await _decryptWithProgress(
              context,
              () => decodeBackupDocument(bytes, password),
            );
      if (!context.mounted) return;
      final preview = await ref
          .read(backupOperationsProvider.notifier)
          .previewAccounts(document.accounts);
      if (!context.mounted) return;
      final proceed = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (_) => ActionResultSheet(
          state: 0,
          title: l10n.warning,
          message:
              '${l10n.backupSettingsWarning}\n\n'
              '${l10n.importAccountCounts(preview.newCount, preview.updateCount)}',
          falseButtonVisible: true,
        ),
      );
      if (proceed != true || !context.mounted) return;
      await ref
          .read(backupOperationsProvider.notifier)
          .importDocument(document, expectedRevision: preview.revision);
      if (context.mounted) {
        await _showResult(context, 1, l10n.importSuccess, l10n.backupImported);
      }
    } on ImportPreviewExpired {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.importPreviewExpired,
        );
      }
    } catch (_) {
      if (context.mounted) {
        await _showResult(context, 0, l10n.importFailed, l10n.backupFileError);
      }
    }
  }

  Future<void> _handleBackup(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final enabled = await ref.read(passwordEnabledProvider.future);
      if (!context.mounted) return;
      final choice =
          await showCupertinoDialog<({String password, bool useAppPassword})>(
            barrierDismissible: true,
            context: context,
            builder: (_) =>
                _BackupPasswordDialog(export: true, canUseAppPassword: enabled),
          );
      if (choice == null || !context.mounted) return;
      final saved = await ref
          .read(backupOperationsProvider.notifier)
          .exportFile(
            choice.password.isEmpty ? null : choice.password,
            useAppPassword: choice.useAppPassword,
          );
      if (context.mounted && saved) {
        await _showResult(
          context,
          1,
          l10n.exportSuccess,
          kIsWeb ? l10n.backupDownloadStarted : l10n.backupSaved,
        );
      }
    } on InvalidAppPassword {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.exportFailed,
          l10n.backupAppPasswordInvalid,
        );
      }
    } catch (_) {
      if (context.mounted) {
        await _showResult(context, 0, l10n.exportFailed, l10n.exportFailed);
      }
    }
  }

  Future<void> _handleLegacyImport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final format = await showAppChoiceSheet<LegacyBackupFormat>(
      context: context,
      title: l10n.legacyImportFormat,
      options: {
        LegacyBackupFormat.plain: l10n.legacyPlain,
        LegacyBackupFormat.encrypted: l10n.legacyEncrypted,
        LegacyBackupFormat.encryptedOld: l10n.legacyEncryptedOld,
      },
    );
    if (format == null || !context.mounted) return;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      String? password;
      if (format != LegacyBackupFormat.plain) {
        password = await _passwordDialog(context);
        if (password == null || !context.mounted) return;
      }
      final plaintext = format == LegacyBackupFormat.plain
          ? await decryptLegacyBackup(bytes, format)
          : await _decryptWithProgress(
              context,
              () => decryptLegacyBackup(bytes, format, password: password),
            );
      final document = parseLegacyBackup(plaintext);
      if (!context.mounted) return;
      await _confirmImportedAccounts(context, ref, document);
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.legacyImportError,
        );
      }
    }
  }

  Future<void> _handleTokenListImport(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final document = parseTokenListBackup(bytes);
      await _confirmImportedAccounts(context, ref, document);
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.tokenListImportError,
        );
      }
    }
  }

  Future<void> _handleUriBackupImport(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      String? password;
      if (isUriBackupEncrypted(bytes)) {
        password = await _passwordDialog(context);
        if (password == null || !context.mounted) return;
      }
      final plaintext = password == null
          ? await decryptUriBackup(bytes)
          : await _decryptWithProgress(
              context,
              () => decryptUriBackup(bytes, password: password),
            );
      final document = parseUriBackup(plaintext);
      if (!context.mounted) return;
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: l10n.uriBackupImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.uriBackupImportError,
        );
      }
    }
  }

  Future<void> _handleGroupedImport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      String? password;
      if (isGroupedBackupEncrypted(bytes)) {
        password = await _passwordDialog(context);
        if (password == null || !context.mounted) return;
      }
      final document = await _decryptWithProgress(
        context,
        () => parseGroupedBackupAsync(bytes, password: password),
        message: l10n.backupProcessing,
      );
      if (!context.mounted) return;
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: l10n.groupedImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.groupedImportError,
        );
      }
    }
  }

  Future<void> _handleFreeOtpImport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final password = await _passwordDialog(context);
      if (password == null || !context.mounted) return;
      final document = await _decryptWithProgress(
        context,
        () => parseFreeOtpBackup(bytes, password),
      );
      if (!context.mounted) return;
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: l10n.freeOtpImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.freeOtpImportError,
        );
      }
    }
  }

  Future<void> _handleTotpAuthImport(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final password = await _passwordDialog(context);
      if (password == null || !context.mounted) return;
      final document = parseTotpAuthBackup(bytes, password);
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: l10n.totpAuthImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.totpAuthImportError,
        );
      }
    }
  }

  Future<void> _handleKdbxImport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final password = await _passwordDialog(context);
      if (password == null || !context.mounted) return;
      final document = await _decryptWithProgress(
        context,
        () async => parseKdbxPayloadAsync(await decryptKdbx(bytes, password)),
      );
      if (!context.mounted) return;
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: l10n.kdbxImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(context, 0, l10n.importFailed, l10n.kdbxImportError);
      }
    }
  }

  Future<void> _handleWinAuthImport(
    BuildContext context,
    WidgetRef ref, {
    bool accountsZip = false,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      String? password;
      if (isWinAuthZip(bytes) || accountsZip) {
        password = await _passwordDialog(context);
        if (password == null || !context.mounted) return;
      }
      final document = password == null
          ? parseWinAuthBackup(bytes, accountsZip: accountsZip)
          : await _decryptWithProgress(
              context,
              () => parseWinAuthBackupAsync(
                bytes,
                password: password,
                accountsZip: accountsZip,
              ),
            );
      if (!context.mounted) return;
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: accountsZip
            ? l10n.plusImportWarning(document.accounts.length)
            : l10n.winAuthImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.winAuthImportError,
        );
      }
    }
  }

  Future<void> _handleLastPassImport(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final document = parseLastPassBackup(bytes);
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: l10n.lastPassImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.lastPassImportError,
        );
      }
    }
  }

  Future<void> _handleTwoFasImport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final encrypted = isTwoFasEncrypted(bytes);
      String? password;
      if (encrypted) {
        password = await _passwordDialog(context);
        if (password == null || !context.mounted) return;
      }
      final document = password == null
          ? await parseTwoFasBackup(bytes)
          : await _decryptWithProgress(
              context,
              () => parseTwoFasBackup(bytes, password: password),
            );
      if (!context.mounted) return;
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: l10n.twoFasImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.twoFasImportError,
        );
      }
    }
  }

  Future<void> _handleAuthproImport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final kind = authproEncryption(bytes);
      String? password;
      if (kind != AuthproEncryption.none) {
        password = await _passwordDialog(context);
        if (password == null || !context.mounted) return;
      }
      final document = await _decryptWithProgress(context, () async {
        final plaintext = password == null
            ? bytes
            : await decryptAuthpro(bytes, password: password);
        return compute(parseAuthpro, plaintext);
      }, message: l10n.backupProcessing);
      if (!context.mounted) return;
      await _confirmImportedAccounts(
        context,
        ref,
        document,
        warning: kind == AuthproEncryption.legacy
            ? l10n.authproLegacyWarning(document.accounts.length)
            : l10n.authproImportWarning(document.accounts.length),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.authproImportError,
        );
      }
    }
  }

  Future<void> _handleVaultImport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final result = parseVaultBackup(bytes);
      await _confirmImportedAccounts(
        context,
        ref,
        result.document,
        warning: l10n.vaultImportWarning(
          result.document.accounts.length,
          result.skipped,
        ),
      );
    } catch (_) {
      if (context.mounted) {
        await _showResult(context, 0, l10n.importFailed, l10n.vaultImportError);
      }
    }
  }

  Future<void> _confirmImportedAccounts(
    BuildContext context,
    WidgetRef ref,
    LegacyImport document, {
    String? warning,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final preview = await ref
        .read(backupOperationsProvider.notifier)
        .previewLegacyImport(document);
    if (!context.mounted) return;
    final proceed = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (_) => ActionResultSheet(
        state: 0,
        title: l10n.warning,
        message:
            '${warning ?? l10n.legacyImportWarning(document.accounts.length)}\n\n'
            '${l10n.importAccountCounts(preview.newCount, preview.updateCount)}',
        falseButtonVisible: true,
      ),
    );
    if (proceed != true || !context.mounted) return;
    late final int count;
    try {
      count = await ref
          .read(backupOperationsProvider.notifier)
          .importLegacyAccounts(document, expectedRevision: preview.revision);
    } on ImportPreviewExpired {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.importPreviewExpired,
        );
      }
      return;
    }
    if (context.mounted) {
      await _showResult(
        context,
        1,
        l10n.importSuccess,
        l10n.migrationImported(count),
      );
    }
  }

  Future<T> _decryptWithProgress<T>(
    BuildContext context,
    Future<T> Function() action, {
    String? message,
  }) async {
    final navigator = Navigator.of(context);
    final l10n = AppLocalizations.of(context)!;
    final route = CupertinoDialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: AppDialog(
          content: Semantics(
            liveRegion: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GlassProgressIndicator.circular(),
                const SizedBox(height: 16),
                Text(
                  message ?? l10n.backupDecrypting,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    navigator.push(route);
    await WidgetsBinding.instance.endOfFrame;
    try {
      return await action();
    } finally {
      if (navigator.mounted && route.isActive) navigator.removeRoute(route);
    }
  }

  Future<void> _handleUriImport(
    BuildContext context,
    WidgetRef ref, {
    bool encrypted = false,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      var bytes = await ref.read(backupOperationsProvider.notifier).pickFile();
      if (bytes == null || !context.mounted) return;
      if (encrypted) {
        final password = await _passwordDialog(context);
        if (password == null || !context.mounted) return;
        bytes = await _decryptWithProgress(
          context,
          () => decryptEnteBackup(bytes!, password),
        );
        if (!context.mounted) return;
      }
      // Validate the complete file before presenting the conflict policy.
      final accounts = decodeUriList(bytes, detectSteam: encrypted);
      final preview = await ref
          .read(backupOperationsProvider.notifier)
          .previewAccounts(accounts);
      if (!context.mounted) return;
      final proceed = await showCupertinoModalPopup<bool>(
        context: context,
        builder: (_) => ActionResultSheet(
          state: 0,
          title: l10n.warning,
          message:
              '${l10n.backupReplaceWarning}\n\n'
              '${encrypted ? '${l10n.encryptedUriWarning}\n\n' : ''}'
              '${l10n.importAccountCounts(preview.newCount, preview.updateCount)}',
          falseButtonVisible: true,
        ),
      );
      if (proceed != true || !context.mounted) return;
      await ref
          .read(backupOperationsProvider.notifier)
          .importUriFile(
            bytes,
            expectedRevision: preview.revision,
            detectSteam: encrypted,
          );
      if (context.mounted) {
        await _showResult(context, 1, l10n.importSuccess, l10n.backupImported);
      }
    } on ImportPreviewExpired {
      if (context.mounted) {
        await _showResult(
          context,
          0,
          l10n.importFailed,
          l10n.importPreviewExpired,
        );
      }
    } catch (_) {
      if (context.mounted) {
        await _showResult(context, 0, l10n.importFailed, l10n.backupFileError);
      }
    }
  }

  Future<void> _handleUriExport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final proceed = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (_) => ActionResultSheet(
        state: 0,
        title: l10n.warning,
        message: l10n.uriPlainWarning,
        falseButtonVisible: true,
      ),
    );
    if (proceed != true || !context.mounted) return;
    try {
      final saved = await ref
          .read(backupOperationsProvider.notifier)
          .exportUriFile();
      if (context.mounted && saved) {
        await _showResult(
          context,
          1,
          l10n.exportSuccess,
          kIsWeb ? l10n.backupDownloadStarted : l10n.backupSaved,
        );
      }
    } catch (_) {
      if (context.mounted) {
        await _showResult(context, 0, l10n.exportFailed, l10n.exportFailed);
      }
    }
  }

  Future<void> _handleHtmlExport(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final proceed = await showCupertinoModalPopup<bool>(
      context: context,
      builder: (_) => ActionResultSheet(
        state: 0,
        title: l10n.warning,
        message: l10n.htmlPlainWarning,
        falseButtonVisible: true,
      ),
    );
    if (proceed != true || !context.mounted) return;
    try {
      final saved = await ref
          .read(backupOperationsProvider.notifier)
          .exportHtmlFile(
            title: l10n.htmlBackupTitle,
            warning: l10n.htmlPlainWarning,
          );
      if (context.mounted && saved) {
        await _showResult(
          context,
          1,
          l10n.exportSuccess,
          kIsWeb ? l10n.backupDownloadStarted : l10n.backupSaved,
        );
      }
    } catch (_) {
      if (context.mounted) {
        await _showResult(context, 0, l10n.exportFailed, l10n.htmlExportFailed);
      }
    }
  }

  Future<void> _showResult(
    BuildContext context,
    int state,
    String title,
    String message,
  ) async {
    return await showCupertinoModalPopup(
      context: context,
      builder: (ctx) =>
          ActionResultSheet(state: state, title: title, message: message),
    );
  }

  Future<void> _showNotSupported(BuildContext context) async {
    await _showResult(
      context,
      0,
      AppLocalizations.of(context)!.tip,
      AppLocalizations.of(context)!.platformNotSupported,
    );
  }
}

class _BackupPasswordDialog extends HookWidget {
  const _BackupPasswordDialog({
    required this.export,
    this.canUseAppPassword = false,
  });
  final bool export;
  final bool canUseAppPassword;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final password = useTextEditingController();
    final confirmation = useTextEditingController();
    final obscured = useState(true);
    final useAppPassword = useState(false);
    useListenable(password);
    useListenable(confirmation);
    final requiresConfirmation = export && !useAppPassword.value;
    final mismatch = requiresConfirmation && password.text != confirmation.text;
    final style = AppStyle.of(context);
    final passwordLabel = useAppPassword.value
        ? l10n.passwordCurrent
        : export
        ? l10n.backupPasswordHint
        : l10n.backupPasswordRequired;

    Widget passwordField({
      required String label,
      required TextEditingController controller,
      required TextInputAction inputAction,
      bool showVisibilityAction = false,
      String? error,
    }) => AppTextField(
      key: ValueKey(label),
      label: label,
      controller: controller,
      errorText: error,
      sensitive: true,
      obscureText: obscured.value,
      suffixIcon: showVisibilityAction
          ? Icon(obscured.value ? CupertinoIcons.eye_slash : CupertinoIcons.eye)
          : null,
      onSuffixTap: showVisibilityAction
          ? () => obscured.value = !obscured.value
          : null,
      suffixTooltip: obscured.value ? l10n.revealPassword : l10n.hidePassword,
      textInputAction: inputAction,
      onSubmitted: (_) {
        if (inputAction == TextInputAction.next) {
          FocusScope.of(context).nextFocus();
        } else {
          FocusScope.of(context).unfocus();
        }
      },
    );

    return AppDialog(
      title: l10n.backupPasswordTitle,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (canUseAppPassword) ...[
              AppGlassGroup(
                children: [
                  AppSwitchTile(
                    label: l10n.backupUseAppPassword,
                    subtitle: Text(l10n.backupUseAppPasswordHint),
                    value: useAppPassword.value,
                    onChanged: (value) {
                      useAppPassword.value = value;
                      obscured.value = true;
                      password.clear();
                      confirmation.clear();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            passwordField(
              label: passwordLabel,
              controller: password,
              showVisibilityAction: true,
              inputAction: requiresConfirmation
                  ? TextInputAction.next
                  : TextInputAction.done,
            ),
            if (requiresConfirmation) ...[
              const SizedBox(height: 16),
              passwordField(
                label: l10n.backupPasswordConfirm,
                controller: confirmation,
                inputAction: TextInputAction.done,
                error: mismatch ? l10n.backupPasswordMismatch : null,
              ),
              if (password.text.isEmpty) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: AppGlassCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          CupertinoIcons.exclamationmark_triangle,
                          color: style.colorScheme.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.backupPlainWarning,
                            style: style.textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
      actions: [
        GlassDialogAction(
          onPressed: () => Navigator.pop(context),
          label: l10n.cancel,
        ),
        GlassDialogAction(
          isPrimary: true,
          onPressed:
              mismatch ||
                  ((!export || useAppPassword.value) && password.text.isEmpty)
              ? null
              : () => Navigator.pop(context, (
                  password: password.text,
                  useAppPassword: useAppPassword.value,
                )),
          label: l10n.ok,
        ),
      ],
    );
  }
}
