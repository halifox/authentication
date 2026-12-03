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
              AppGlassListTile(
                icon: CupertinoIcons.doc_text,
                label: l10n.openSourceLicenses,
                showChevron: true,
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
    final style = AppStyle.of(context);
    final bodyStyle = CupertinoTheme.of(context).textTheme.textStyle.copyWith(
      color: style.colorScheme.onSurface,
      fontSize: 17,
      height: 22 / 17,
    );
    final headlineStyle = bodyStyle.copyWith(fontWeight: FontWeight.w600);
    final sections = [
      (title: l10n.guideAddTitle, body: l10n.guideAddBody),
      (title: l10n.guideCodesTitle, body: l10n.guideCodesBody),
      (title: l10n.guideBackupTitle, body: l10n.guideBackupBody),
      (title: l10n.guideMigrationTitle, body: l10n.guideMigrationBody),
    ];
    return AppScaffold(
      scrollUnder: true,
      appBar: CustomAppBar(title: l10n.userGuide),
      body: AppPageList(
        children: [
          const SizedBox(height: 12),
          AppGlassGroup(
            children: [
              for (final section in sections)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        container: true,
                        header: true,
                        headingLevel: 2,
                        child: Text(section.title, style: headlineStyle),
                      ),
                      const SizedBox(height: 8),
                      Semantics(
                        container: true,
                        child: Text(section.body, style: bodyStyle),
                      ),
                    ],
                  ),
                ),
            ],
          ),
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
    final style = AppStyle.of(context);
    final guides = [
      (
        title: 'Google Authenticator',
        body: l10n.googleGuide,
        icon: CupertinoIcons.qrcode,
      ),
      (
        title: 'Authy',
        body: l10n.authyGuide,
        icon: CupertinoIcons.person_crop_circle,
      ),
      (title: 'Steam', body: l10n.steamGuide, icon: CupertinoIcons.lock),
      (
        title: 'Blizzard',
        body: l10n.blizzardGuide,
        icon: CupertinoIcons.shield,
      ),
    ];
    return AppScaffold(
      scrollUnder: true,
      appBar: CustomAppBar(title: l10n.migrationGuides),
      body: AppPageList(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
            child: Text(
              l10n.migrationGuideIntro,
              style: style.textTheme.bodyLarge,
            ),
          ),
          AppGlassGroup(
            children: [
              for (final guide in guides)
                _guideDisclosure(
                  key: ValueKey(guide.title),
                  title: guide.title,
                  icon: guide.icon,
                  childrenPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    AppSelectableText(
                      guide.body,
                      style: style.textTheme.bodyLarge,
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

Widget _guideDisclosure({
  required Key key,
  required String title,
  required IconData icon,
  required EdgeInsetsGeometry childrenPadding,
  required List<Widget> children,
}) => GlassDisclosureGroup(
  key: key,
  title: Text(title),
  headerBuilder: (context, expanded, toggle) => AppGlassListTile(
    label: title,
    icon: icon,
    onTap: toggle,
    showChevron: !expanded,
    trailing: expanded
        ? Icon(
            CupertinoIcons.chevron_down,
            size: 16,
            color: AppStyle.of(context).colorScheme.onSurfaceVariant,
          )
        : null,
  ),
  childrenPadding: childrenPadding,
  children: children,
);

final licensesProvider = FutureProvider.autoDispose<List<LicenseEntry>>(
  (ref) => LicenseRegistry.licenses.toList(),
);

class LicensesScreen extends ConsumerWidget {
  const LicensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    // Keep offscreen license sections lazy while grouping their visible rows.
    const licensesPerSection = 12;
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
                  itemCount:
                      (entries.length + licensesPerSection - 1) ~/
                      licensesPerSection,
                  itemBuilder: (context, index) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AppGlassGroup(
                      children: [
                        for (final entry
                            in entries
                                .skip(index * licensesPerSection)
                                .take(licensesPerSection))
                          _guideDisclosure(
                            key: ObjectKey(entry),
                            title: entry.packages.join(', '),
                            icon: CupertinoIcons.doc_text,
                            childrenPadding: const EdgeInsets.all(16),
                            children: [
                              for (final paragraph in entry.paragraphs)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: AppSelectableText(paragraph.text),
                                ),
                            ],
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
