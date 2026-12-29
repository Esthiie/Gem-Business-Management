import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Colour chooser used by Add design, New custom order and the order
/// Edit form (v3 design): the chosen colours as circles (tap ✕ to remove),
/// 14 named colour chips, and a "Colour mosaic" panel for any other colour.
class ColourChooser extends StatefulWidget {
  const ColourChooser({
    super.key,
    required this.colours,
    required this.onChanged,
    this.quickPicks, // kept so older calls still compile; not used
    this.title = 'Colours',
  });

  final List<Color> colours;
  final ValueChanged<List<Color>> onChanged;
  final List<Color>? quickPicks;
  final String title;

  /// Named colours Faith uses most.
  static const named = <String, Color>{
    'Pastel pink': Color(0xFFF2B9C6),
    'Blush': Color(0xFFE8B4B8),
    'Rose': Color(0xFFE0577A),
    'Cherry red': Color(0xFFC0283D),
    'Gold': Color(0xFFD3A741),
    'Pearl': Color(0xFFF3EBDD),
    'Ivory': Color(0xFFFFF8E7),
    'Smoke': Color(0xFF9A9AA3),
    'Grey': Color(0xFFC4C4CA),
    'Sage': Color(0xFF9DB89A),
    'Ocean blue': Color(0xFF2F7FB5),
    'Lilac': Color(0xFFB9A3E0),
    'White': Color(0xFFFFFFFF),
    'Black': Color(0xFF121212),
  };

  // Kept for older code that referenced it.
  static const defaultQuickPicks = <Color>[];

  /// Name of a colour, or "custom colour" for one picked in the mosaic.
  static String nameOf(Color c) {
    for (final e in named.entries) {
      if (e.value == c) return e.key;
    }
    return 'custom colour';
  }

  /// "Blush / pearl / smoke" from a list of colours.
  static String paletteText(List<Color> list) {
    final names = <String>[];
    for (final c in list) {
      final n = nameOf(c);
      final word = names.isEmpty ? n : n.toLowerCase();
      if (!names.map((x) => x.toLowerCase()).contains(word.toLowerCase())) {
        names.add(word);
      }
    }
    return names.join(' / ');
  }

  @override
  State<ColourChooser> createState() => _ColourChooserState();
}

class _ColourChooserState extends State<ColourChooser> {
  bool _open = false;
  Color _current = HSLColor.fromAHSL(1, 330, 0.7, 0.72).toColor();

  late final List<Color> _grid = [
    for (var i = 0; i < 12; i++)
      HSLColor.fromAHSL(1, 0, 0, 1 - i / 11).toColor(),
    for (final l in [0.22, 0.34, 0.46, 0.58, 0.72, 0.86])
      for (var h = 0; h < 360; h += 30)
        HSLColor.fromAHSL(1, h.toDouble(), 0.7, l).toColor(),
  ];

  void _toggle(Color c) {
    final list = List<Color>.from(widget.colours);
    if (list.contains(c)) {
      list.remove(c);
    } else {
      list.add(c);
    }
    widget.onChanged(list);
  }

  Widget _dot(Color c, double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0x26121212)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(widget.title,
            style: AppText.body(12,
                color: AppColors.muted, weight: FontWeight.w600)),
        const Spacer(),
        Text(
            '${widget.colours.length} ${widget.colours.length == 1 ? 'colour' : 'colours'}',
            style: AppText.body(12, color: AppColors.muted)),
      ]),
      const SizedBox(height: 8),
      // Chosen colours: tap to remove.
      if (widget.colours.isNotEmpty) ...[
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final c in widget.colours)
            Tooltip(
              message: 'Remove ${ColourChooser.nameOf(c)}',
              child: GestureDetector(
                onTap: () => _toggle(c),
                child: Stack(clipBehavior: Clip.none, children: [
                  _dot(c, 32),
                  Positioned(
                    right: -4,
                    top: -4,
                    child: CircleAvatar(
                      radius: 8,
                      backgroundColor: AppColors.solid,
                      child: Icon(Icons.close, size: 10, color: Colors.white),
                    ),
                  ),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 12),
      ],
      // Named chips.
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final e in ColourChooser.named.entries)
          _chip(e.key, e.value, widget.colours.contains(e.value)),
      ]),
      const SizedBox(height: 10),
      // Mosaic toggle.
      InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _open = !_open),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(children: [
            Icon(Icons.palette_outlined, size: 18, color: AppColors.ink),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Colour mosaic',
                  style: AppText.body(14, weight: FontWeight.w600)),
            ),
            Text(_open ? 'Hide' : 'Pick any colour',
                style: AppText.body(12, color: AppColors.muted)),
            Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                size: 20, color: AppColors.muted),
          ]),
        ),
      ),
      if (_open) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF121212),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Colour mosaic',
                style: AppText.body(13,
                    color: Colors.white, weight: FontWeight.w700)),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 12,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final c in _grid)
                  GestureDetector(
                    onTap: () => setState(() => _current = c),
                    child: Container(
                      decoration: BoxDecoration(
                        color: c,
                        border: c == _current
                            ? Border.all(color: Colors.white, width: 2)
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _current,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white30),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Selected colour',
                    style: AppText.body(13, color: Colors.white)),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.ink),
                onPressed: () {
                  if (!widget.colours.contains(_current)) _toggle(_current);
                  setState(() => _open = false);
                },
                child: const Text('Add colour'),
              ),
            ]),
          ]),
        ),
      ],
    ]);
  }

  Widget _chip(String name, Color c, bool on) {
    return Material(
      color: on ? AppColors.lavenderTint : AppColors.white,
      shape: StadiumBorder(
          side: BorderSide(color: on ? AppColors.purple : AppColors.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => _toggle(c),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            _dot(c, 16),
            const SizedBox(width: 6),
            Text(name,
                style: AppText.body(12,
                    color: on ? AppColors.purple : AppColors.ink,
                    weight: on ? FontWeight.w700 : FontWeight.w500)),
          ]),
        ),
      ),
    );
  }
}
