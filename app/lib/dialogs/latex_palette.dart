import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class _LatexSnippet {
  final String tex;
  final String? preview;

  const _LatexSnippet(this.tex, {this.preview});
}

const _kLatexGroups = <(String, List<_LatexSnippet>)>[
  (
    'common',
    [
      _LatexSnippet(r'\frac{a}{b}'),
      _LatexSnippet(r'\sqrt{x}'),
      _LatexSnippet(r'\sqrt[n]{x}'),
      _LatexSnippet(r'x^{2}'),
      _LatexSnippet(r'x_{i}'),
      _LatexSnippet(r'\binom{n}{k}'),
      _LatexSnippet(r'\left( x \right)'),
      _LatexSnippet(r'|x|'),
    ],
  ),
  (
    'calculus',
    [
      _LatexSnippet(r'\int_{a}^{b} f(x)\,dx'),
      _LatexSnippet(r'\sum_{i=1}^{n} a_i'),
      _LatexSnippet(r'\prod_{i=1}^{n} a_i'),
      _LatexSnippet(r'\lim_{x \to 0}'),
      _LatexSnippet(r'\frac{dy}{dx}'),
      _LatexSnippet(r'\frac{\partial f}{\partial x}'),
      _LatexSnippet(r'\infty'),
      _LatexSnippet(r'\nabla'),
    ],
  ),
  (
    'relations',
    [
      _LatexSnippet(r'\leq'),
      _LatexSnippet(r'\geq'),
      _LatexSnippet(r'\neq'),
      _LatexSnippet(r'\approx'),
      _LatexSnippet(r'\equiv'),
      _LatexSnippet(r'\pm'),
      _LatexSnippet(r'\times'),
      _LatexSnippet(r'\div'),
      _LatexSnippet(r'\cdot'),
      _LatexSnippet(r'\in'),
      _LatexSnippet(r'\notin'),
      _LatexSnippet(r'\subset'),
      _LatexSnippet(r'\cup'),
      _LatexSnippet(r'\cap'),
      _LatexSnippet(r'\Rightarrow'),
      _LatexSnippet(r'\Leftrightarrow'),
      _LatexSnippet(r'\forall'),
      _LatexSnippet(r'\exists'),
    ],
  ),
  (
    'greek',
    [
      _LatexSnippet(r'\alpha'),
      _LatexSnippet(r'\beta'),
      _LatexSnippet(r'\gamma'),
      _LatexSnippet(r'\delta'),
      _LatexSnippet(r'\Delta'),
      _LatexSnippet(r'\theta'),
      _LatexSnippet(r'\lambda'),
      _LatexSnippet(r'\mu'),
      _LatexSnippet(r'\pi'),
      _LatexSnippet(r'\sigma'),
      _LatexSnippet(r'\Sigma'),
      _LatexSnippet(r'\phi'),
      _LatexSnippet(r'\omega'),
      _LatexSnippet(r'\Omega'),
    ],
  ),
  (
    'matrix',
    [
      _LatexSnippet(r'\begin{pmatrix} a & b \\ c & d \end{pmatrix}'),
      _LatexSnippet(r'\begin{bmatrix} a & b \\ c & d \end{bmatrix}'),
      _LatexSnippet(
        r'\begin{cases} x & x \ge 0 \\ -x & x < 0 \end{cases}',
      ),
      _LatexSnippet(r'\vec{a}'),
      _LatexSnippet(r'\overline{x}'),
    ],
  ),
];

/// Opens an offline LaTeX formula palette with live rendering preview.
/// Returns the composed LaTeX string, or null if canceled.
Future<String?> showLatexPaletteDialog(
  BuildContext context, {
  String initialTex = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _LatexPaletteDialog(initialTex: initialTex),
  );
}

class _LatexPaletteDialog extends StatefulWidget {
  final String initialTex;

  const _LatexPaletteDialog({this.initialTex = ''});

  @override
  State<_LatexPaletteDialog> createState() => _LatexPaletteDialogState();
}

class _LatexPaletteDialogState extends State<_LatexPaletteDialog> {
  late final TextEditingController _controller;
  int _groupIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _insertSnippet(String tex) {
    final text = _controller.text;
    final selection = _controller.selection;
    final start = selection.isValid ? selection.start.clamp(0, text.length) : text.length;
    final end = selection.isValid ? selection.end.clamp(0, text.length) : text.length;
    final nextText = text.replaceRange(start, end, tex);
    _controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start + tex.length),
    );
  }

  String _groupLabel(AppLocalizations loc, String key) => switch (key) {
    'common' => loc.latexGroupCommon,
    'calculus' => loc.latexGroupCalculus,
    'relations' => loc.latexGroupRelations,
    'greek' => loc.latexGroupGreek,
    'matrix' => loc.latexGroupMatrix,
    _ => key,
  };

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colorScheme = ColorScheme.of(context);
    final snippets = _kLatexGroups[_groupIndex].$2;

    return AlertDialog(
      title: Row(
        spacing: 8,
        children: [
          const PhosphorIcon(PhosphorIconsLight.function),
          Expanded(child: Text(loc.quickLatexPalette)),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) {
                  final raw = value.text.trim();
                  return Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const EdgeInsets.all(12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.45,
                      ),
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: raw.isEmpty
                        ? Text(
                            loc.latexPreviewHint,
                            style: TextTheme.of(context).bodySmall,
                          )
                        : SingleChildScrollView(
                            scrollDirection: .horizontal,
                            child: Math.tex(
                              raw,
                              textStyle: TextTheme.of(context).titleLarge,
                              onErrorFallback: (err) => Text(
                                raw,
                                style: TextStyle(color: colorScheme.error),
                              ),
                            ),
                          ),
                  );
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _controller,
                maxLines: 2,
                minLines: 1,
                decoration: InputDecoration(
                  filled: true,
                  labelText: loc.latexFormulaInput,
                  hintText: r'\frac{a}{b}',
                  suffixIcon: IconButton(
                    icon: const PhosphorIcon(PhosphorIconsLight.x),
                    onPressed: () => _controller.clear(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: .horizontal,
                child: Row(
                  spacing: 6,
                  children: List.generate(_kLatexGroups.length, (i) {
                    return ChoiceChip(
                      label: Text(_groupLabel(loc, _kLatexGroups[i].$1)),
                      selected: _groupIndex == i,
                      onSelected: (_) => setState(() => _groupIndex = i),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: snippets.map((snippet) {
                  return ActionChip(
                    onPressed: () => _insertSnippet(snippet.tex),
                    label: Math.tex(
                      snippet.preview ?? snippet.tex,
                      mathStyle: MathStyle.text,
                      textStyle: TextTheme.of(context).bodyMedium,
                      onErrorFallback: (_) => Text(snippet.tex),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton.icon(
          onPressed: () {
            final result = _controller.text.trim();
            if (result.isEmpty) return;
            Navigator.of(context).pop(result);
          },
          icon: const PhosphorIcon(PhosphorIconsLight.check),
          label: Text(loc.insertFormula),
        ),
      ],
    );
  }
}
