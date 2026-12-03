import 'package:authentication/actions/icon_pack_provider.dart';
import 'package:authentication/actions/icon_selection_provider.dart';
import 'package:authentication/backup/backup_provider.dart';
import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/storage/icon_data.dart';
import 'package:authentication/widgets/account_icon.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_quality.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class IconSelectionScreen extends ConsumerWidget {
  const IconSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final icons = ref.watch(filteredIconsProvider);
    final packs = ref.watch(iconPacksProvider);
    final query = ref.watch(iconSearchQueryProvider).trim().toLowerCase();
    final busy =
        ref.watch(iconPackOperationsProvider).isLoading ||
        ref.watch(backupOperationsProvider).isLoading;

    final style = AppStyle.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final itemHeight = 68 + 18 * textScale;

    Widget iconOption(String name, String icon) => AppTooltip(
      message: name,
      child: GlassButton.custom(
        style: GlassButtonStyle.transparent,
        surfaceStyle: GlassSurfaceStyle.solid,
        shape: const LiquidRoundedRectangle(borderRadius: 16),
        label: name,
        enabled: !busy,
        onTap: () => Navigator.pop(context, icon),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AccountIcon(
                icon: icon,
                size: 28,
                color: style.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              ExcludeSemantics(
                child: Text(
                  name,
                  style: style.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Widget loading() => const SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: GlassProgressIndicator.circular()),
      ),
    );

    Widget error(VoidCallback retry) => SliverToBoxAdapter(
      child: AppGlassCard(
        child: Column(
          children: [
            Text(l10n.iconLoadError, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            AppButton(
              onPressed: retry,
              child: Text(l10n.screenProtectionRetry),
            ),
          ],
        ),
      ),
    );

    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(title: l10n.selectIcon),
      body: AppPageScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                GlassSearchBar(
                  useOwnLayer: true,
                  quality: appGlassQuality,
                  placeholder: l10n.search,
                  clearButtonSemanticLabel: l10n.clearSearch,
                  cancelButtonSemanticLabel: l10n.cancel,
                  onChanged: (value) =>
                      ref.read(iconSearchQueryProvider.notifier).update(value),
                ),
                AppGlassGroup(
                  children: [
                    AppGlassListTile(
                      icon: CupertinoIcons.photo_on_rectangle,
                      label: l10n.chooseCustomIcon,
                      showChevron: !busy,
                      onTap: busy ? null : () => _chooseImage(context, ref),
                    ),
                    AppGlassListTile(
                      icon: CupertinoIcons.arrow_up_doc,
                      label: l10n.importIconPack,
                      showChevron: !busy,
                      onTap: busy ? null : () => _importPack(context, ref),
                    ),
                  ],
                ),
                if (busy) const GlassProgressIndicator.linear(),
                const SizedBox(height: 4),
              ],
            ),
          ),
          icons.when(
            loading: loading,
            error: (_, _) => error(() => ref.invalidate(filteredIconsProvider)),
            data: (builtIn) => packs.when(
              loading: loading,
              error: (_, _) => error(() => ref.invalidate(iconPacksProvider)),
              data: (items) {
                final matchingPacks = [
                  for (final pack in items)
                    (
                      pack: pack,
                      icons: pack.icons.entries.where(
                        (entry) => entry.key.toLowerCase().contains(query),
                      ),
                    ),
                ];
                return SliverMainAxisGroup(
                  slivers: [
                    if (matchingPacks.any((entry) => entry.icons.isNotEmpty))
                      SliverPadding(
                        padding: const EdgeInsets.only(bottom: 16),
                        sliver: SliverToBoxAdapter(
                          child: AppGlassGroup(
                            children: [
                              for (final (pack: pack, icons: entries)
                                  in matchingPacks)
                                if (entries.isNotEmpty)
                                  GlassDisclosureGroup(
                                    key: ValueKey((pack.name, query)),
                                    title: Text(pack.name),
                                    initiallyExpanded: query.isNotEmpty,
                                    headerBuilder:
                                        (
                                          context,
                                          expanded,
                                          toggle,
                                        ) => AppGlassListTile(
                                          label: pack.name,
                                          icon: CupertinoIcons.folder,
                                          subtitle: pack.description.isEmpty
                                              ? null
                                              : Text(pack.description),
                                          onTap: toggle,
                                          trailing: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AppBarIconButton(
                                                inContent: true,
                                                tooltip: l10n.delete,
                                                onPressed: busy
                                                    ? null
                                                    : () => _deletePack(
                                                        context,
                                                        ref,
                                                        pack.name,
                                                      ),
                                                icon: CupertinoIcons.trash,
                                              ),
                                              if (expanded)
                                                Icon(
                                                  CupertinoIcons.chevron_down,
                                                  color: style
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                                  size: 14,
                                                )
                                              else
                                                GlassListTile.chevron,
                                            ],
                                          ),
                                        ),
                                    children: [
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final entry in entries)
                                            SizedBox(
                                              width: 80,
                                              height: itemHeight,
                                              child: iconOption(
                                                entry.key,
                                                entry.value,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                            ],
                          ),
                        ),
                      ),
                    if (builtIn.isNotEmpty)
                      SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 110,
                          mainAxisExtent: itemHeight,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: builtIn.length,
                        itemBuilder: (context, index) {
                          final file = builtIn[index];
                          return AppGlassCard(
                            padding: EdgeInsets.zero,
                            child: iconOption(
                              file.replaceAll('.svg', ''),
                              'assets/icons/$file',
                            ),
                          );
                        },
                      )
                    else if (matchingPacks.every(
                      (entry) => entry.icons.isEmpty,
                    ))
                      SliverToBoxAdapter(
                        child: AppGlassCard(
                          child: Center(
                            child: Text(
                              l10n.noData,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _chooseImage(BuildContext context, WidgetRef ref) async {
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final icon = await compute(makeCustomIcon, bytes);
      if (context.mounted) Navigator.pop(context, icon);
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, AppLocalizations.of(context)!.invalidCustomIcon);
      }
    }
  }

  Future<void> _importPack(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final bytes = await ref
          .read(backupOperationsProvider.notifier)
          .pickFile();
      if (bytes == null || !context.mounted) return;
      final pack = await ref
          .read(iconPackOperationsProvider.notifier)
          .parse(bytes);
      if (!context.mounted) return;
      final proceed = await showCupertinoDialog<bool>(
        barrierDismissible: true,
        context: context,
        builder: (dialogContext) => AppDialog(
          title: l10n.importIconPack,
          content: Text(
            l10n.iconPackImportConfirm(pack.name, pack.icons.length),
          ),
          actions: [
            GlassDialogAction(
              onPressed: () => Navigator.pop(dialogContext, false),
              label: l10n.cancel,
            ),
            GlassDialogAction(
              onPressed: () => Navigator.pop(dialogContext, true),
              label: l10n.ok,
              isPrimary: true,
            ),
          ],
        ),
      );
      if (proceed != true || !context.mounted) return;
      await ref.read(iconPackOperationsProvider.notifier).save(pack);
      if (context.mounted) {
        showAppToast(context, l10n.iconPackImported);
      }
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, l10n.iconPackError);
      }
    }
  }

  Future<void> _deletePack(
    BuildContext context,
    WidgetRef ref,
    String name,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final proceed = await showCupertinoDialog<bool>(
      barrierDismissible: true,
      context: context,
      builder: (dialogContext) => AppDialog(
        title: l10n.delete,
        content: Text(l10n.iconPackDeleteConfirm(name)),
        actions: [
          GlassDialogAction(
            onPressed: () => Navigator.pop(dialogContext, false),
            label: l10n.cancel,
          ),
          GlassDialogAction(
            onPressed: () => Navigator.pop(dialogContext, true),
            label: l10n.delete,
            isDestructive: true,
          ),
        ],
      ),
    );
    if (proceed != true || !context.mounted) return;
    try {
      await ref.read(iconPackOperationsProvider.notifier).delete(name);
    } catch (_) {
      if (context.mounted) {
        showAppToast(context, l10n.iconPackError);
      }
    }
  }
}
