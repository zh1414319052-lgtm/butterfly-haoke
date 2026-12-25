part of 'page.dart';

class _QuickstartHomeView extends StatefulWidget {
  final ExternalStorage? remote;
  final bool isMobile;
  final VoidCallback onReload;

  const _QuickstartHomeView({
    this.remote,
    required this.onReload,
    required this.isMobile,
  });

  @override
  State<_QuickstartHomeView> createState() => _QuickstartHomeViewState();
}

class _QuickstartHomeViewState extends State<_QuickstartHomeView> {
  final ScrollController _scrollController = .new();
  late TemplateFileSystem _templateSystem;
  Future<List<({NoteData file, String remote})>>? _templatesFuture;

  @override
  void initState() {
    super.initState();
    _templateSystem = context.read<ButterflyFileSystem>().buildTemplateSystem(
      widget.remote,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _templatesFuture = _fetchTemplates();
      });
    });
  }

  @override
  void didUpdateWidget(covariant _QuickstartHomeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.remote != widget.remote) {
      _templateSystem = context.read<ButterflyFileSystem>().buildTemplateSystem(
        widget.remote,
      );
      setState(() {
        _templatesFuture = _fetchTemplates();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<List<({NoteData file, String remote})>> _fetchTemplates() async {
    if (!mounted) return [];
    final settings = context.read<SettingsCubit>().state;
    final favorites = settings.favoriteTemplates;
    final fileSystem = context.read<ButterflyFileSystem>();
    final coreTemplates = await DocumentDefaults.getCoreTemplates(context);

    final result = <({NoteData file, String remote})>[];

    for (final location in favorites) {
      final remote = location.remote;
      if (remote == null) {
        final template = coreTemplates.firstWhereOrNull(
          (e) => e.name == location.path,
        );
        if (template == null) continue;
        result.add((file: template, remote: settings.defaultRemote));
        continue;
      }
      final templateSystem = fileSystem.buildTemplateSystem(
        settings.getRemote(remote),
      );
      final file = await templateSystem.getFile(location.path);
      if (file == null) continue;
      result.add((file: file, remote: remote));
    }

    if (result.isEmpty) {
      for (final template in coreTemplates.take(4)) {
        result.add((file: template, remote: settings.defaultRemote));
      }
    }

    return result;
  }

  Widget _buildSmallActionButton(
    HaokeAtelierPalette palette, {
    required PhosphorIconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.controlSurface,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          border: Border.all(color: palette.cardRim, width: 1),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: const BorderRadius.all(Radius.circular(9)),
          child: InkWell(
            borderRadius: const BorderRadius.all(Radius.circular(9)),
            onTap: onPressed,
            child: SizedBox(
              width: 28,
              height: 28,
              child: Center(
                child: PhosphorIcon(
                  icon,
                  size: 15,
                  color: palette.inkSecondary,
                  textDirection: .ltr,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = HaokeAtelierPalette.of(context);
    final loc = AppLocalizations.of(context);

    if (widget.isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Text(
                  loc.quickstart,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: palette.ink,
                  ),
                ),
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.accentChipBg,
                    borderRadius: const BorderRadius.all(Radius.circular(99)),
                  ),
                  child: Text(
                    loc.quickstartTemplatesBadge,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: palette.accentText,
                    ),
                  ),
                ),
                const Spacer(),
                _buildSmallActionButton(
                  palette,
                  icon: PhosphorIconsLight.slidersHorizontal,
                  tooltip: loc.advanced,
                  onPressed: () => showDialog(
                    context: context,
                    builder: (ctx) => const TemplateDialog(),
                  ),
                ),
                const SizedBox(width: 6),
                _buildSmallActionButton(
                  palette,
                  icon: PhosphorIconsLight.arrowClockwise,
                  tooltip: loc.refresh,
                  onPressed: () => setState(() {
                    _templatesFuture = _fetchTemplates();
                  }),
                ),
              ],
            ),
          ),
          FutureBuilder<List<({NoteData file, String remote})>>(
            future: _templatesFuture,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(snapshot.error.toString()),
                );
              }
              if (snapshot.connectionState == .waiting ||
                  snapshot.connectionState == .none) {
                return const SizedBox(
                  height: 118,
                  child: Center(
                    child: SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              }
              final templates = snapshot.data ?? [];
              if (templates.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.cardSurface,
                      borderRadius: const BorderRadius.all(Radius.circular(16)),
                      border: Border.all(color: palette.cardRim),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            loc.noTemplates,
                            style: TextStyle(color: palette.inkSecondary),
                          ),
                        ),
                        FilledButton(
                          onPressed: () async {
                            await _templateSystem.initialize(force: true);
                            setState(() {
                              _templatesFuture = _fetchTemplates();
                            });
                            widget.onReload();
                          },
                          child: Text(LeapLocalizations.of(context).reset),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return SizedBox(
                height: 120,
                child: ListView.separated(
                  controller: _scrollController,
                  scrollDirection: .horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: templates.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final e = templates[index];
                    final data = e.file;
                    final thumbnail =
                        context.read<SettingsCubit>().state.showThumbnails
                        ? data.getThumbnail()
                        : null;
                    final metadata = data.getMetadata();
                    return _WarmTemplateCard(
                      index: index,
                      name: (metadata?.name.isNotEmpty ?? false)
                          ? metadata!.name
                          : (data.name ?? ''),
                      description: metadata?.description ?? '',
                      thumbnail: thumbnail,
                      onTap: () => openNewDocument(
                        context,
                        false,
                        template: data,
                        remote: e.remote,
                        autoSave: false,
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      );
    }

    return Card(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    loc.quickstart,
                    style: TextTheme.of(context).headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  icon: const PhosphorIcon(PhosphorIconsLight.wrench),
                  tooltip: loc.advanced,
                  onPressed: () => showDialog(
                    context: context,
                    builder: (ctx) => const TemplateDialog(),
                  ),
                ),
                IconButton(
                  icon: const PhosphorIcon(
                    PhosphorIconsLight.arrowClockwise,
                    textDirection: .ltr,
                  ),
                  tooltip: loc.refresh,
                  onPressed: () => setState(() {
                    _templatesFuture = _fetchTemplates();
                  }),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<({NoteData file, String remote})>>(
              future: _templatesFuture,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(snapshot.error.toString());
                }
                if (snapshot.connectionState == .waiting ||
                    snapshot.connectionState == .none) {
                  return const Center(child: CircularProgressIndicator());
                }
                final templates = snapshot.data ?? [];
                if (templates.isEmpty) {
                  return Column(
                    crossAxisAlignment: .center,
                    children: [
                      Text(
                        loc.noTemplates,
                        style: TextTheme.of(context).bodyLarge,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () async {
                          await _templateSystem.initialize(force: true);
                          setState(() {
                            _templatesFuture = _fetchTemplates();
                          });
                          widget.onReload();
                        },
                        child: Text(LeapLocalizations.of(context).reset),
                      ),
                    ],
                  );
                }
                return Column(
                  children: templates.map((e) {
                    final data = e.file;
                    final thumbnail =
                        context.read<SettingsCubit>().state.showThumbnails
                        ? data.getThumbnail()
                        : null;
                    final metadata = data.getMetadata()!;
                    return AssetCard(
                      metadata: metadata,
                      thumbnail: thumbnail,
                      onTap: () => openNewDocument(
                        context,
                        false,
                        template: data,
                        remote: e.remote,
                        autoSave: false,
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WarmTemplateCard extends StatelessWidget {
  final int index;
  final String name;
  final String description;
  final Uint8List? thumbnail;
  final VoidCallback onTap;

  const _WarmTemplateCard({
    required this.index,
    required this.name,
    required this.description,
    required this.thumbnail,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = HaokeAtelierPalette.of(context);
    final lowerName = name.toLowerCase();
    final isDarkCard =
        lowerName.contains('dark') ||
        lowerName.contains('black') ||
        name.contains('黑') ||
        name.contains('深') ||
        name.contains('暗');
    final isRuled =
        lowerName.contains('ruled') ||
        lowerName.contains('line') ||
        name.contains('横线') ||
        name.contains('横格') ||
        name.contains('笔记');
    final isGrid =
        lowerName.contains('grid') ||
        lowerName.contains('dot') ||
        lowerName.contains('square') ||
        name.contains('方格') ||
        name.contains('网格') ||
        name.contains('点阵');

    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final subtitle = description.trim().isNotEmpty
        ? description.trim()
        : isDarkCard && isRuled
        ? (isZh ? '暗色横格' : 'Dark ruled')
        : isDarkCard && isGrid
        ? (isZh ? '暗色网格' : 'Dark grid')
        : isDarkCard
        ? (isZh ? '护眼暗纸' : 'Dark paper')
        : isRuled
        ? (isZh ? '标准横线' : 'Ruled sheet')
        : isGrid
        ? (isZh ? '自由网格' : 'Grid sheet')
        : (isZh ? '空白画布' : 'Blank canvas');

    return SizedBox(
      width: 112,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.cardSurface,
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          border: Border.all(color: palette.cardRim, width: 1),
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: const BorderRadius.all(Radius.circular(16)),
          child: InkWell(
            borderRadius: const BorderRadius.all(Radius.circular(16)),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 62,
                    width: double.infinity,
                    foregroundDecoration: BoxDecoration(
                      border: Border.all(
                        color: palette.brightness == Brightness.dark
                            ? const Color(0x1EFFF4E0)
                            : const Color(0x181F1B16),
                        width: 1,
                      ),
                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                      child: thumbnail != null && thumbnail!.isNotEmpty
                          ? Image.memory(
                              thumbnail!,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) => _PaperSwatchPreview(
                                isDark: isDarkCard,
                                isRuled: isRuled,
                                isGrid: isGrid,
                                variant: index,
                              ),
                            )
                          : _PaperSwatchPreview(
                              isDark: isDarkCard,
                              isRuled: isRuled,
                              isGrid: isGrid,
                              variant: index,
                            ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      name.isEmpty ? 'Template' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w700,
                        color: palette.ink,
                        height: 1.2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.8,
                        color: palette.inkMuted,
                        height: 1.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaperSwatchPreview extends StatelessWidget {
  final bool isDark;
  final bool isRuled;
  final bool isGrid;
  final int variant;

  const _PaperSwatchPreview({
    required this.isDark,
    required this.isRuled,
    required this.isGrid,
    required this.variant,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PaperSwatchPainter(
        isDark: isDark,
        isRuled: isRuled,
        isGrid: isGrid,
        variant: variant,
      ),
    );
  }
}

class _PaperSwatchPainter extends CustomPainter {
  final bool isDark;
  final bool isRuled;
  final bool isGrid;
  final int variant;

  const _PaperSwatchPainter({
    required this.isDark,
    required this.isRuled,
    required this.isGrid,
    required this.variant,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bg = isDark
        ? const Color(0xFF181D27)
        : (isRuled ? const Color(0xFFFFFDF8) : const Color(0xFFFFFFFF));
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);

    if (isGrid || isDark) {
      final linePaint = Paint()
        ..color = isDark ? const Color(0xFF2C3648) : const Color(0xFFE2E8F0)
        ..strokeWidth = 0.9;
      for (double y = 14; y < size.height; y += 14) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      }
      for (double x = 18; x < size.width; x += 18) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
      }
      return;
    }

    if (isRuled || variant % 3 == 1) {
      final rulePaint = Paint()
        ..color = const Color(0xFFCBD5E1)
        ..strokeWidth = 0.9;
      for (double y = 14; y < size.height; y += 12) {
        canvas.drawLine(Offset(8, y), Offset(size.width - 8, y), rulePaint);
      }
      final marginPaint = Paint()
        ..color = const Color(0x73F87171)
        ..strokeWidth = 1.0;
      canvas.drawLine(Offset(20, 0), Offset(20, size.height), marginPaint);
      return;
    }

    // Minimal warm amber ink stroke preview on clean white sheet
    final strokePaint = Paint()
      ..color = const Color(0xB3E5A93B)
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.40,
        size.height * 0.25,
        size.width * 0.58,
        size.height * 0.54,
      )
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.72,
        size.width * 0.84,
        size.height * 0.36,
      );
    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(_PaperSwatchPainter old) =>
      old.isDark != isDark ||
      old.isRuled != isRuled ||
      old.isGrid != isGrid ||
      old.variant != variant;
}
