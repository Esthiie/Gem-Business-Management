import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/colour_picker.dart';
import '../widgets/common.dart';

/// Add a design to the collection.
class AddDesignScreen extends StatefulWidget {
  const AddDesignScreen({super.key});

  @override
  State<AddDesignScreen> createState() => _AddDesignScreenState();
}

class _AddDesignScreenState extends State<AddDesignScreen> {
  String _cat = Categories.phoneCharms;
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _length = TextEditingController(); // shows "0" as the hint
  bool _one = false;
  int _qty = 10;
  int _alert = 2;
  List<Color> _colours = [];
  final _desc = TextEditingController();
  final _newCat = TextEditingController();
  bool _hasDesc = false;
  bool _photo = false;
  Uint8List? _photoBytes;
  bool _addingCat = false;
  int _variant = 0;

  bool get _isNecklace => _cat == Categories.necklaces;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _length.dispose();
    _desc.dispose();
    _newCat.dispose();
    super.dispose();
  }

  /// Demo AI description (FR-AI-01) in Faith's royal style, written from
  /// the photo, name, colours and category. Step 3 calls the AI service
  /// instead. Each tap gives another version; Faith can edit the text.
  void _writeDescription() {
    if (!_photo) {
      showToast(context, 'Add a photo first so AI can look at the piece.');
      return;
    }
    final name = _name.text.trim().isEmpty ? 'This piece' : _name.text.trim();
    const kinds = {
      Categories.phoneCharms: 'phone charm',
      Categories.bracelets: 'bracelet',
      Categories.necklaces: 'necklace',
      Categories.lanyards: 'lanyard',
      Categories.hairClips: 'hair clip',
      Categories.earrings: 'pair of earrings',
    };
    final kind = kinds[_cat] ?? _cat.toLowerCase();
    final cols = _colours.isEmpty
        ? 'soft, shimmering beads'
        : '${ColourChooser.paletteText(_colours).toLowerCase().replaceAll(' / ', ', ')} beads';
    final len = _length.text.trim();
    final lenNote =
        _isNecklace && len.isNotEmpty && len != '0' ? ' Length: $len cm.' : '';
    final variants = [
      'Behold $name, a $kind fit for royalty. Hand-strung with $cols, it carries the quiet grace of a crown jewel, made for every queen who shines softly.$lenNote',
      'Presenting $name: $cols arranged with regal care. A $kind worthy of the royal court, made in small batches by Queens.Trinket.$lenNote',
      'By royal decree, $name joins the collection. Graced with $cols, this $kind is crafted for every queen who wears her crown with kindness.$lenNote',
    ];
    _desc.text = variants[_variant % variants.length];
    _variant++;
    setState(() => _hasDesc = true);
  }

  void _addCategory(AppState s) {
    final n = _newCat.text.trim();
    if (!s.addCategory(n)) {
      showToast(context,
          n.isEmpty ? 'Type a category name first.' : '$n is already a category.');
      return;
    }
    setState(() {
      _cat = n;
      _addingCat = false;
      _newCat.clear();
    });
  }

  void _save() {
    final s = context.read<AppState>();
    if (_name.text.trim().isEmpty) {
      showToast(context, 'Give the design a name first.');
      return;
    }
    s.addDesign(Design(
      id: 'd${DateTime.now().millisecondsSinceEpoch}',
      category: _cat,
      name: _name.text.trim(),
      detail: '',
      price: double.tryParse(_price.text) ?? 0,
      qty: _one ? 1 : _qty,
      colour: _colours.isNotEmpty ? _colours.first : AppColors.lavender,
      colours: _colours,
      lengthCm: _isNecklace ? double.tryParse(_length.text) : null,
      oneOfAKind: _one,
      lowAlert: _one ? 0 : _alert,
      description: _desc.text,
      photo: _photoBytes,
    ));
    showToast(context, 'Design saved');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                const AppHeader(title: 'Add design', backLabel: 'Stock'),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Step 2: image_picker for the real camera / gallery.
                        _PhotoBox(
                            hasPhoto: _photo,
                            colours: _colours,
                            bytes: _photoBytes,
                            onTap: () async {
                              final p = await pickPhoto(context);
                              if (p == null || !mounted) return;
                              setState(() {
                                _photoBytes = p;
                                _photo = true;
                              });
                            }),
                        const SizedBox(height: 16),
                        FieldLabel('Category',
                            child: Wrap(children: [
                              for (final c in s.categories)
                                Padding(
                                  padding: const EdgeInsets.only(
                                      right: 8, bottom: 8),
                                  child: SmallChip(
                                      label: c,
                                      on: c == _cat,
                                      onTap: () => setState(() => _cat = c)),
                                ),
                              if (!_addingCat)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: SmallChip(
                                      label: '+ Add category',
                                      on: false,
                                      onTap: () =>
                                          setState(() => _addingCat = true)),
                                ),
                            ])),
                        if (_addingCat) ...[
                          Row(children: [
                            Expanded(
                              child: TextField(
                                controller: _newCat,
                                autofocus: true,
                                onSubmitted: (_) => _addCategory(s),
                                decoration: const InputDecoration(
                                    hintText: 'e.g. Keychain, Ring'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SecondaryButton('Add',
                                height: 48,
                                onPressed: () => _addCategory(s)),
                            IconButton(
                              tooltip: 'Cancel',
                              onPressed: () =>
                                  setState(() => _addingCat = false),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ]),
                          const SizedBox(height: 8),
                        ],
                        const SizedBox(height: 8),
                        LabeledField(
                            label: 'Design name',
                            controller: _name,
                            hint: 'Design name'),
                        const SizedBox(height: 14),
                        FieldLabel('Description (Optional)',
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextField(
                                    controller: _desc,
                                    maxLines: 4,
                                    minLines: 3,
                                    style: AppText.body(14),
                                    decoration: const InputDecoration(
                                        hintText:
                                            'What makes this piece special?'),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(children: [
                                    Expanded(
                                      child: Text(
                                          _hasDesc
                                              ? 'AI looked at your photo · royal style · edit as you like'
                                              : _photo
                                                  ? 'Type your own or let AI write one from the photo'
                                                  : 'Add a photo first, then AI can write one',
                                          style: AppText.body(12,
                                              color: _hasDesc
                                                  ? AppColors.purple
                                                  : AppColors.muted,
                                              weight: FontWeight.w600)),
                                    ),
                                    SecondaryButton(
                                        _hasDesc
                                            ? 'Rewrite with AI'
                                            : 'Write from photo with AI',
                                        height: 40,
                                        icon: Icons.auto_awesome_outlined,
                                        onPressed: _writeDescription),
                                  ]),
                                ])),
                        const SizedBox(height: 14),
                        Row(children: [
                          Expanded(
                              child: LabeledField(
                                  label: 'Price',
                                  controller: _price,
                                  hint: '0.00',
                                  suffix: 'RM',
                                  number: true)),
                          if (_isNecklace) ...[
                            const SizedBox(width: 10),
                            Expanded(
                                child: LabeledField(
                                    label: 'Length (Optional)',
                                    controller: _length,
                                    hint: '0',
                                    suffix: 'cm',
                                    number: true)),
                          ],
                        ]),
                        const SizedBox(height: 14),
                        CardBox(
                          child: SwitchRow(
                            title: 'One-of-a-kind piece',
                            subtitle:
                                'Only 1 made. Marked sold out after it sells.',
                            value: _one,
                            onChanged: (v) => setState(() => _one = v),
                          ),
                        ),
                        const SizedBox(height: 14),
                        CardBox(
                          child: ColourChooser(
                            colours: _colours,
                            onChanged: (c) => setState(() => _colours = c),
                          ),
                        ),
                        const SizedBox(height: 14),
                        CardBox(
                          child: Column(children: [
                            Row(children: [
                              Expanded(
                                  child: Text('Quantity in stock',
                                      style: AppText.body(15,
                                          weight: FontWeight.w600))),
                              _one
                                  ? Text('1 (one-of-a-kind)',
                                      style: AppText.body(14,
                                          weight: FontWeight.w700))
                                  : QtyStepper(
                                      text: '$_qty',
                                      onLess: () => setState(() =>
                                          _qty = (_qty - 1).clamp(0, 999)),
                                      onMore: () =>
                                          setState(() => _qty = _qty + 1)),
                            ]),
                            const Divider(height: 24),
                            // Not needed for a one-of-a-kind piece: greyed out.
                            IgnorePointer(
                              ignoring: _one,
                              child: Opacity(
                                opacity: _one ? 0.45 : 1,
                                child: Row(children: [
                                  Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Low-stock alert at',
                                              style: AppText.body(15,
                                                  weight: FontWeight.w600)),
                                          Text(
                                              _one
                                                  ? 'Not needed for a one-of-a-kind piece'
                                                  : 'Shows on Home and Stock when it drops to this',
                                              style: AppText.body(12,
                                                  color: AppColors.muted)),
                                        ]),
                                  ),
                                  QtyStepper(
                                      text: _one ? '–' : '$_alert',
                                      onLess: () => setState(() =>
                                          _alert = (_alert - 1).clamp(0, 99)),
                                      onMore: () =>
                                          setState(() => _alert = _alert + 1)),
                                ]),
                              ),
                            ),
                          ]),
                        ),
                      ]),
                ),
              ],
            ),
          ),
          FormActions(saveLabel: 'Save design', onSave: _save),
        ]),
      ),
    );
  }
}

class _PhotoBox extends StatelessWidget {
  const _PhotoBox(
      {required this.onTap,
      required this.hasPhoto,
      required this.colours,
      this.bytes});
  final VoidCallback onTap;
  final bool hasPhoto;
  final List<Color> colours;
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) {
    if (hasPhoto) {
      // Stand-in for the photo: a bead strand in the chosen colours.
      final cols = colours.isEmpty
          ? const [Color(0xFFF2B9C6), Color(0xFFF3EBDD), Color(0xFFB9A3E0)]
          : colours;
      return Container(
        height: 150,
        decoration: BoxDecoration(
          color: const Color(0xFFF7F4FC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Stack(children: [
          if (bytes != null)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.memory(bytes!, fit: BoxFit.cover),
              ),
            )
          else
          Center(
            child: Wrap(spacing: 4, runSpacing: 4, children: [
              for (var i = 0; i < 12; i++)
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: cols[i % cols.length],
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x26121212)),
                  ),
                ),
            ]),
          ),
          Positioned(
            right: 10,
            bottom: 10,
            child: Material(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(10),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: onTap,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.photo_camera_outlined, size: 16),
                    const SizedBox(width: 6),
                    Text('Change photo',
                        style: AppText.body(12, weight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      );
    }
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppColors.lavenderTint,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.lavender, width: 1.5),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.photo_camera_outlined, size: 28),
          const SizedBox(height: 6),
          Text('Add photo', style: AppText.body(14, weight: FontWeight.w700)),
          Text('Take or choose one',
              style: AppText.body(12, color: AppColors.muted)),
        ]),
      ),
    );
  }
}
