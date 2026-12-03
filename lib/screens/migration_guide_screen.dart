import 'package:authentication/l10n/generated/app_localizations.dart';
import 'package:authentication/widgets/app_scaffold.dart';
import 'package:authentication/widgets/app_style.dart';
import 'package:authentication/widgets/custom_app_bar.dart';
import 'package:authentication/widgets/glass_inputs.dart';
import 'package:authentication/widgets/glass_surface.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final style = AppStyle.of(context);
    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(title: l10n.aboutApp),
      body: AppPageList(
        children: [
          AppGlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.aboutDescription, style: style.textTheme.bodyLarge),
                const SizedBox(height: 12),
                Text(
                  l10n.aboutPrivacy,
                  style: style.textTheme.bodyMedium?.copyWith(
                    color: style.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppGlassGroup(
            header: Text(l10n.sourceCode),
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: AppSelectableText(
                  'https://github.com/halifox/authentication',
                ),
              ),
              GlassListTile(
                leading: const Icon(CupertinoIcons.doc_text),
                title: Text(l10n.openSourceLicenses),
                trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                onTap: () => Navigator.of(context).push(
                  CupertinoPageRoute<void>(
                    builder: (_) => const LicensesScreen(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class UserGuideScreen extends StatelessWidget {
  const UserGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sections = [
      (
        title: l10n.guideAddTitle,
        body: l10n.guideAddBody,
        icon: CupertinoIcons.plus_circle,
      ),
      (
        title: l10n.guideCodesTitle,
        body: l10n.guideCodesBody,
        icon: CupertinoIcons.lock,
      ),
      (
        title: l10n.guideBackupTitle,
        body: l10n.guideBackupBody,
        icon: CupertinoIcons.archivebox,
      ),
      (
        title: l10n.guideMigrationTitle,
        body: l10n.guideMigrationBody,
        icon: CupertinoIcons.arrow_right_arrow_left,
      ),
    ];
    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(title: l10n.userGuide),
      body: AppPageList(
        children: [
          for (final section in sections) ...[
            AppGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          section.icon,
                          color: AppStyle.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            section.title,
                            style: AppStyle.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    section.body,
                    style: AppStyle.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }
}

class MigrationGuideScreen extends StatelessWidget {
  const MigrationGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final guides = [
      (title: 'Google Authenticator', body: l10n.googleGuide),
      (title: 'Authy', body: l10n.authyGuide),
      (title: 'Steam', body: l10n.steamGuide),
      (title: 'Blizzard', body: l10n.blizzardGuide),
    ];
    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(title: l10n.migrationGuides),
      body: AppPageList(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
            child: Text(
              l10n.migrationGuideIntro,
              style: AppStyle.of(context).textTheme.bodyLarge,
            ),
          ),
          AppGlassGroup(
            children: [
              for (final guide in guides)
                GlassDisclosureGroup(
                  key: ValueKey(guide.title),
                  title: Text(guide.title),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    AppSelectableText(
                      guide.body,
                      style: AppStyle.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

final licensesProvider = FutureProvider.autoDispose<List<LicenseEntry>>(
  (ref) => LicenseRegistry.licenses.toList(),
);

class LicensesScreen extends ConsumerWidget {
  const LicensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      largeTitle: true,
      appBar: CustomAppBar(title: l10n.openSourceLicenses),
      body: AppPageScrollView(
        slivers: [
          ref
              .watch(licensesProvider)
              .when(
                loading: () => const SliverFillRemaining(
                  child: Center(child: GlassProgressIndicator.circular()),
                ),
                error: (_, _) => SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.settingsLoadError,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        AppButton(
                          onPressed: () => ref.invalidate(licensesProvider),
                          child: Text(l10n.screenProtectionRetry),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (entries) => SliverList.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: GlassDisclosureGroup.standalone(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      title: Text(entries[index].packages.join(', ')),
                      childrenPadding: const EdgeInsets.all(16),
                      children: [
                        for (final paragraph in entries[index].paragraphs)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AppSelectableText(paragraph.text),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
