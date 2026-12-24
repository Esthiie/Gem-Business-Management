import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Reads the main bead colours from a photo on the phone (no internet).
///
/// This is the trial-build stand-in for the AI photo reading in the SRS
/// (FR-AI-01). It really looks at the picture: it shrinks it, counts the
/// colours, skips the background (colours along the edges) and returns the
/// 3 main colours. Names, emojis and the description are then built from
/// those colours. Step 3 can swap this for a real AI vision service.
class PhotoReading {
  PhotoReading(this.colours);

  /// Main colour names, most common first, e.g. ['Cherry red', 'Pink'].
  final List<String> colours;

  static const palette = <String, Color>{
    'Cherry red': Color(0xFFC0283D),
    'Rose': Color(0xFFE0577A),
    'Pink': Color(0xFFF2B9C6),
    'Blush': Color(0xFFE8B4B8),
    'Orange': Color(0xFFE8833A),
    'Gold': Color(0xFFD3A741),
    'Yellow': Color(0xFFF2D35B),
    'Pearl': Color(0xFFF3EBDD),
    'White': Color(0xFFFAFAFA),
    'Silver': Color(0xFFB9B9C0),
    'Smoke': Color(0xFF7D7D86),
    'Black': Color(0xFF1A1A1F),
    'Brown': Color(0xFF7A4E2D),
    'Sage': Color(0xFF9DB89A),
    'Green': Color(0xFF3E9A57),
    'Sky blue': Color(0xFF9FC9EC),
    'Ocean blue': Color(0xFF2F7FB5),
    'Lilac': Color(0xFFB9A3E0),
    'Purple': Color(0xFF6E4BB0),
  };

  static String _nearest(int r, int g, int b) {
    var best = 'White';
    var bestD = 1 << 30;
    palette.forEach((name, c) {
      // ignore: deprecated_member_use
      final dr = r - c.red;
      // ignore: deprecated_member_use
      final dg = g - c.green;
      // ignore: deprecated_member_use
      final db = b - c.blue;
      // weighted distance (people see green differences more)
      final d = 3 * dr * dr + 4 * dg * dg + 2 * db * db;
      if (d < bestD) {
        bestD = d;
        best = name;
      }
    });
    return best;
  }

  static Future<PhotoReading> read(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 48);
    final frame = await codec.getNextFrame();
    final img = frame.image;
    final data = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
    final w = img.width, h = img.height;
    img.dispose();
    if (data == null) return PhotoReading(['Pink']);

    final inside = <String, int>{};
    final edge = <String, int>{};
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = (y * w + x) * 4;
        if (data.getUint8(i + 3) < 128) continue; // transparent
        final name = _nearest(
            data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
        final onEdge = x < 4 || y < 4 || x >= w - 4 || y >= h - 4;
        (onEdge ? edge : inside)[name] = ((onEdge ? edge : inside)[name] ?? 0) + 1;
      }
    }
    // Background = most common colour along the edges.
    String? background;
    if (edge.isNotEmpty) {
      background =
          edge.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    }
    final total = inside.values.fold<int>(0, (a, b) => a + b);
    final ranked = inside.entries
        .where((e) => e.key != background && e.value >= total * 0.03)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final main = ranked.take(3).map((e) => e.key).toList();
    if (main.isEmpty) main.add(background ?? 'Pink');
    return PhotoReading(main);
  }

  // ---------------- what we build from the colours ----------------

  static const _adjective = {
    'Cherry red': 'Cherry',
    'Rose': 'Rose',
    'Pink': 'Blush',
    'Blush': 'Blush',
    'Orange': 'Amber',
    'Gold': 'Golden',
    'Yellow': 'Sunlit',
    'Pearl': 'Pearl',
    'White': 'Ivory',
    'Silver': 'Silver',
    'Smoke': 'Smoky',
    'Black': 'Midnight',
    'Brown': 'Cocoa',
    'Sage': 'Sage',
    'Green': 'Emerald',
    'Sky blue': 'Skyline',
    'Ocean blue': 'Sapphire',
    'Lilac': 'Lilac',
    'Purple': 'Violet',
  };

  static const _emojiFor = {
    'Cherry red': '🍒',
    'Rose': '🌹',
    'Pink': '🎀',
    'Blush': '🎀',
    'Orange': '🧡',
    'Gold': '👑',
    'Yellow': '🌼',
    'Pearl': '🤍',
    'White': '🤍',
    'Silver': '🩶',
    'Smoke': '🩶',
    'Black': '🖤',
    'Brown': '🤎',
    'Sage': '🍃',
    'Green': '🍀',
    'Sky blue': '🩵',
    'Ocean blue': '💙',
    'Lilac': '💜',
    'Purple': '💜',
  };

  String get _a1 => _adjective[colours.first] ?? 'Royal';
  String get _a2 =>
      colours.length > 1 ? (_adjective[colours[1]] ?? 'Pearl') : 'Pearl';

  /// Three royal-style design names from the colours.
  List<String> get names {
    final list = <String>[
      'Royal $_a1 Regent',
      '$_a1 ${_a2 == _a1 ? 'Bow' : _a2} Blossom',
      '$_a1 Crown Princess',
    ];
    return list.toSet().toList();
  }

  /// Emojis that match the colours (plus a crown for the royal style).
  List<String> get emojis {
    final list = <String>[];
    for (final c in colours) {
      final e = _emojiFor[c];
      if (e != null && !list.contains(e)) list.add(e);
    }
    for (final e in ['👑', '✨', '🎀']) {
      if (list.length >= 4) break;
      if (!list.contains(e)) list.add(e);
    }
    return list.take(4).toList();
  }

  /// "Cherry-red and pink beads with a pearl accent."
  String get colourText {
    final c = colours.map((x) => x.toLowerCase()).toList();
    if (c.length == 1) return '${_cap(c[0])} beads';
    if (c.length == 2) return '${_cap(c[0])} and ${c[1]} beads';
    return '${_cap(c[0])} and ${c[1]} beads with ${_article(c[2])} ${c[2]} accent';
  }

  static String _cap(String s) => s[0].toUpperCase() + s.substring(1);
  static String _article(String s) =>
      'aeiou'.contains(s[0].toLowerCase()) ? 'an' : 'a';

  List<Color> get swatches =>
      [for (final c in colours) palette[c] ?? const Color(0xFFF2B9C6)];
}
