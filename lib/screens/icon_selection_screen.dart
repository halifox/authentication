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

    return AppScaffold(
      appBar: CustomAppBar(title: l10n.selectIcon),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              children: [
                AppButton(
                  onPressed: busy ? null : () => _chooseImage(context, ref),
                  icon: const Icon(CupertinoIcons.photo_on_rectangle),
                  prominent: false,
                  child: Text(l10n.chooseCustomIcon),
                ),
                AppButton(
                  onPressed: busy ? null : () => _importPack(context, ref),
                  icon: const Icon(CupertinoIcons.arrow_up_doc),
                  prominent: false,
                  child: Text(l10n.importIconPack),
                ),
              ],
            ),
          ),
          if (busy) const GlassProgressIndicator.linear(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: GlassSearchBar(
              surfaceStyle: GlassSurfaceStyle.solid,
              placeholder: l10n.search,
              clearButtonSemanticLabel: l10n.clearSearch,
              cancelButtonSemanticLabel: l10n.cancel,
              onChanged: (value) =>
                  ref.read(iconSearchQueryProvider.notifier).update(value),
            ),
          ),
          Expanded(
            child: icons.when(
              loading: () =>
                  const Center(child: GlassProgressIndicator.circular()),
              error: (_, _) => Center(child: Text(l10n.iconLoadError)),
              data: (builtIn) => packs.when(
                loading: () =>
                    const Center(child: GlassProgressIndicator.circular()),
                error: (_, _) => Center(child: Text(l10n.iconLoadError)),
                data: (items) => CupertinoScrollbar(
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      for (final pack in items)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: AppGlassCard(
                              padding: EdgeInsets.zero,
                              child: GlassDisclosureGroup(
                                key: ValueKey('${pack.name}:$query'),
                                initiallyExpanded: query.isNotEmpty,
                                title: Text(pack.name),
                                subtitle: pack.description.isEmpty
                                    ? null
                                    : Text(pack.description),
                                trailing: AppBarIconButton(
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
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final entry in pack.icons.entries)
                                        if (query.isEmpty ||
                                            entry.key.toLowerCase().contains(
                                              query,
                                            ))
                                          AppTooltip(
                                            message: entry.key,
                                            child: GlassButton.custom(
                                              style:
                                                  GlassButtonStyle.transparent,
                                              quality: appGlassQuality,
                                              label: entry.key,
                                              onTap: () => Navigator.pop(
                                                context,
                                                entry.value,
                                              ),
                                              child: SizedBox(
                                                width: 72,
                                                child: Column(
                                                  children: [
                                                    AccountIcon(
                                                      icon: entry.value,
                                                      size: 48,
                                                    ),
                                                    Text(
                                                      entry.key,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.all(16),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 60,
                                crossAxisSpacing: 16,
                                mainAxisSpacing: 16,
                              ),
                          itemCount: builtIn.length,
                          itemBuilder: (context, index) {
                            final path = 'assets/icons/${builtIn[index]}';
                            return GlassButton.custom(
                              style: GlassButtonStyle.transparent,
                              quality: appGlassQuality,
                              label: builtIn[index].replaceAll('.svg', ''),
                              onTap: () => Navigator.pop(context, path),
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppStyle.of(context)
                                      .colorScheme
                                      .surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: AccountIcon(icon: path),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
