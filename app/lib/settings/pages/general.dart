part of '../home.dart';

final _generalSettingsPage = SettingsLeapPage<ButterflySettings>(
  displayName: (context) => AppLocalizations.of(context).general,
  icon: PhosphorIconsLight.gear,
  sections: {
    'update': SettingsLeapSection(
      displayName: (context) => AppLocalizations.of(context).update,
      settings: [
        SettingsLeapCustomSetting(
          displayName: (context) => AppLocalizations.of(context).currentVersion,
          builder: _currentVersionSetting,
        ),
        SettingsLeapCustomSetting(
          displayName: (context) =>
              AppLocalizations.of(context).haokeCheckUpdates,
          enabled: (context, state) => !kIsWeb && Platform.isAndroid,
          builder: (context, state) => const HaokeUpdateTile(),
        ),
        SettingsLeapCustomSetting(
          displayName: (context) =>
              AppLocalizations.of(context).upstreamCheckForUpdates,
          enabled: (context, state) => !kIsWeb,
          builder: (context, state) => const _UpdateCheckSetting(),
        ),
      ],
    ),
    'support': SettingsLeapSection(
      settings: [
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).copySystemInfo,
          icon: PhosphorIconsLight.copy,
          onTap: (context) async {
            final info = await SystemInformation.read();
            if (!context.mounted) return;
            saveToClipboard(context, info.text, width: null);
          },
        ),
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).reportBug,
          icon: PhosphorIconsLight.bug,
          onTap: showBugReportDialog,
        ),
      ],
    ),
    'community': SettingsLeapSection(
      settings: [
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).haokeTools,
          hintBuilder: (context) =>
              AppLocalizations.of(context).haokeToolsSubtitle,
          icon: PhosphorIconsLight.globe,
          onTap: (context) => _openUrlSafely(
            context,
            Uri.https('www.haoke.org', '/software/7a318e019c7da837'),
          ),
        ),
        SettingsLeapActionSetting(
          displayName: (context) =>
              AppLocalizations.of(context).haokeSourceCode,
          hintBuilder: (context) =>
              AppLocalizations.of(context).haokeSourceCodeSubtitle,
          icon: PhosphorIconsLight.gitBranch,
          onTap: (context) => _openUrlSafely(
            context,
            Uri.https('github.com', '/zh1414319052-lgtm/butterfly-haoke'),
          ),
        ),
        SettingsLeapActionSetting(
          displayName: (context) =>
              AppLocalizations.of(context).upstreamSourceCode,
          icon: PhosphorIconsLight.code,
          onTap: (context) =>
              _openUrl(Uri.https('github.com', '/LinwoodDev/Butterfly')),
        ),
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).documentation,
          icon: PhosphorIconsLight.article,
          onTap: (context) => _openUrl(Uri.https('butterfly.linwood.dev', '')),
        ),
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).releaseNotes,
          icon: PhosphorIconsLight.flag,
          onTap: (context) => openReleaseNotes(),
        ),
        SettingsLeapActionSetting(
          displayName: (context) => 'Matrix',
          icon: PhosphorIconsLight.users,
          onTap: (context) => _openUrl(Uri.https('go.linwood.dev', 'matrix')),
        ),
        SettingsLeapActionSetting(
          displayName: (context) => 'Discord',
          icon: PhosphorIconsLight.users,
          onTap: (context) => _openUrl(Uri.https('go.linwood.dev', 'discord')),
        ),
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).translate,
          icon: PhosphorIconsLight.translate,
          onTap: (context) =>
              _openUrl(Uri.https('go.linwood.dev', 'butterfly/translate')),
        ),
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).changelog,
          icon: PhosphorIconsLight.arrowCounterClockwise,
          onTap: (context) =>
              _openUrl(Uri.https('butterfly.linwood.dev', 'changelog')),
        ),
      ],
    ),
    'legal': SettingsLeapSection(
      settings: [
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).license,
          icon: PhosphorIconsLight.stack,
          onTap: (context) =>
              _openUrl(Uri.https('go.linwood.dev', 'butterfly/license')),
        ),
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).imprint,
          icon: PhosphorIconsLight.identificationCard,
          onTap: (context) => _openUrl(Uri.https('go.linwood.dev', 'imprint')),
        ),
        SettingsLeapActionSetting(
          displayName: (context) => AppLocalizations.of(context).privacypolicy,
          icon: PhosphorIconsLight.shield,
          onTap: (context) =>
              _openUrl(Uri.https('butterfly.linwood.dev', 'privacypolicy')),
        ),
        SettingsLeapActionSetting(
          displayName: (context) =>
              AppLocalizations.of(context).thirdPartyLicenses,
          icon: PhosphorIconsLight.file,
          onTap: (context) => showLicensePage(context: context),
        ),
      ],
    ),
  },
);

class _Meta {
  const _Meta({
    required this.stableVersion,
    required this.nightlyVersion,
    required this.developVersion,
    required this.mainVersion,
  });

  _Meta.fromJson(Map<String, dynamic> json)
    : stableVersion = json['version']?['stable'] ?? '?',
      nightlyVersion = json['version']?['nightly'] ?? '?',
      developVersion = json['version']?['develop'] ?? '?',
      mainVersion = json['version']?['main'] ?? '?';

  final String stableVersion;
  final String nightlyVersion;
  final String developVersion;
  final String mainVersion;
}

Widget _currentVersionSetting(BuildContext context, ButterflySettings state) {
  return FutureBuilder<String>(
    future: getCurrentVersion(),
    builder: (context, snapshot) {
      final currentVersion = snapshot.data ?? '?';
      final appDisplayName = localizedApplicationName(context);
      final currentVersionName =
          '$appDisplayName · $applicationVersionName $currentVersion\n'
          '${AppLocalizations.of(context).haokeCommunityBuild}';
      return ListTile(
        title: Text(AppLocalizations.of(context).currentVersion),
        subtitle: Text(currentVersionName),
        isThreeLine: true,
        onTap: () => saveToClipboard(context, currentVersion),
      );
    },
  );
}

class _UpdateCheckSetting extends StatefulWidget {
  const _UpdateCheckSetting();

  @override
  State<_UpdateCheckSetting> createState() => _UpdateCheckSettingState();
}

class _UpdateCheckSettingState extends State<_UpdateCheckSetting> {
  Future<_Meta>? _metaFuture;
  final Future<String> _currentVersion = getCurrentVersion();

  void _loadMeta() {
    setState(() {
      _metaFuture = _fetchMeta();
    });
  }

  Future<_Meta> _fetchMeta() async {
    final response = await http.get(
      Uri.parse('https://butterfly.linwood.dev/meta.json'),
    );
    return _Meta.fromJson({...json.decode(response.body)});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _currentVersion,
      builder: (context, snapshot) {
        final currentVersion = snapshot.data ?? '?';
        return FutureBuilder<_Meta>(
          future: _metaFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ListTile(
                title: Text(AppLocalizations.of(context).error),
                subtitle: Text('${snapshot.error}'),
                trailing: ReportBugButton(
                  message: snapshot.error.toString(),
                  stackTrace: snapshot.stackTrace,
                ),
              );
            }
            if (snapshot.connectionState == .waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!snapshot.hasData) {
              return ListTile(
                title: Text(
                  AppLocalizations.of(context).upstreamCheckForUpdates,
                ),
                subtitle: Text(
                  AppLocalizations.of(context).checkForUpdatesWarning,
                ),
                onTap: _loadMeta,
              );
            }

            final meta = snapshot.data!;
            final stableVersion = meta.stableVersion;
            final nightlyVersion = meta.nightlyVersion;
            final isStable = currentVersion == stableVersion;
            final isNightly = currentVersion == nightlyVersion;
            final isDevelop = currentVersion == meta.developVersion;
            final isMain = currentVersion == meta.mainVersion;
            final isError =
                meta.nightlyVersion == '?' || meta.stableVersion == '?';
            final isUpdateAvailable =
                !isError && !isStable && !isNightly && !isDevelop && !isMain;

            return Column(
              children: [
                ListTile(
                  title: Text(AppLocalizations.of(context).stable),
                  subtitle: Text(stableVersion),
                  onTap: () => saveToClipboard(context, stableVersion),
                ),
                ListTile(
                  title: Text(AppLocalizations.of(context).nightly),
                  subtitle: Text(nightlyVersion),
                  onTap: () => saveToClipboard(context, nightlyVersion),
                ),
                const Divider(),
                if (isStable)
                  ListTile(
                    title: Text(AppLocalizations.of(context).usingLatestStable),
                  )
                else if (isNightly || isDevelop || isMain)
                  ListTile(
                    title: Text(
                      AppLocalizations.of(context).usingLatestNightly,
                    ),
                  )
                else if (isError)
                  ListTile(
                    title: Text(AppLocalizations.of(context).error),
                    trailing: const ReportBugButton(),
                  )
                else if (isUpdateAvailable)
                  ListTile(
                    title: Text(
                      AppLocalizations.of(context).upstreamCheckForUpdates,
                    ),
                    subtitle: Text(
                      '${AppLocalizations.of(context).stable}: $stableVersion · ${AppLocalizations.of(context).nightly}: $nightlyVersion',
                    ),
                    leading: const PhosphorIcon(PhosphorIconsLight.info),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

Future<void> _openUrl(Uri uri) => launchUrl(uri, mode: .externalApplication);

Future<void> _openUrlSafely(BuildContext context, Uri uri) async {
  try {
    final launched = await launchUrl(uri, mode: .externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).openLinkFailed)),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).openLinkFailed)),
      );
    }
  }
}
