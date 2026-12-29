import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/bead_ring.dart';
import '../widgets/colour_picker.dart';
import '../widgets/common.dart';

/// Stock (UI-10): Faith's collection of finished designs by category.
class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  String _cat = 'All';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final q = _query.toLowerCase();

    return Stack(children: [
      Column(children: [
        const AppHeader(title: 'Stock'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(children: [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search_rounded, color: AppColors.muted),
                hintText: 'Search by name or colour',
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _collection(s, q),
        ),
      ]),
      Positioned(
        right: 20,
        bottom: 16,
        child: FloatingActionButton.extended(
          heroTag: 'stockFab',
          backgroundColor: AppColors.solid,
          foregroundColor: AppColors.onSolid,
          shape: const StadiumBorder(),
          onPressed: () => Navigator.pushNamed(context, Routes.addDesign),
          icon: const Icon(Icons.add_rounded),
          label: Text('Add design',
              style: AppText.body(15,
                  color: AppColors.onSolid, weight: FontWeight.w700)),
        ),
      ),
    ]);
  }

  Widget _collection(AppState s, String q) {
    final cats = _cat == 'All' ? s.categories : [_cat];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
      children: [
        ChoiceChips(
          options: ['All', ...s.categories],
          selected: (c) => c == _cat,
          onSelected: (c) => setState(() => _cat = c),
        ),
        for (final c in cats) ..._categorySection(s, c, q),
      ],
    );
  }

  List<Widget> _categorySection(AppState s, String c, String q) {
    final items = s
        .designsIn(c)
        .where((d) =>
            q.isEmpty ||
            d.name.toLowerCase().contains(q) ||
            d.detail.toLowerCase().contains(q))
        .toList();
    if (items.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 2),
        child: SectionLabel(
            '$c · ${items.length} ${items.length == 1 ? 'design' : 'designs'}'),
      ),
      for (final d in items) _DesignRow(design: d),
    ];
  }
}

class _DesignRow extends StatelessWidget {
  const _DesignRow({required this.design});
  final Design design;

  @override
  Widget build(BuildContext context) {
    final d = design;
    Widget trailing;
    if (d.isOut) {
      trailing = Pill('Sold out',
          fg: AppColors.white, bg: AppColors.pinkText, radius: 7);
    } else if (d.isLow) {
      trailing = Pill('${d.qty} left',
          fg: AppColors.pinkText, bg: AppColors.pinkSoft, radius: 7);
    } else {
      trailing = Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('${d.qty}', style: AppText.body(15, weight: FontWeight.w700)),
        Text('in stock', style: AppText.body(11, color: AppColors.muted)),
      ]);
    }
    return InkWell(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (_) => _EditDesignSheet(design: d),
      ),
      child: Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.line))),
      child: Row(children: [
        DesignThumb(design: d),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(
                  child: Text(d.name,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(15, weight: FontWeight.w600))),
              if (d.oneOfAKind) ...[
                const SizedBox(width: 6),
                Pill('1 of 1',
                    fg: AppColors.ink, bg: AppColors.lavenderTint, radius: 6),
              ],
            ]),
            Text(d.meta, style: AppText.body(13, color: AppColors.muted)),
          ]),
        ),
        trailing,
        const SizedBox(width: 4),
        Icon(Icons.chevron_right_rounded, color: AppColors.muted, size: 20),
      ]),
      ),
    );
  }
}

/// Tap a design in Stock: change stock, name and price, or delete it.
class _EditDesignSheet extends StatefulWidget {
  const _EditDesignSheet({required this.design});
  final Design design;

  @override
  State<_EditDesignSheet> createState() => _EditDesignSheetState();
}

class _EditDesignSheetState extends State<_EditDesignSheet> {
  late final _name = TextEditingController(text: widget.design.name);
  late final _price = TextEditingController(
      text: widget.design.price == widget.design.price.roundToDouble()
          ? widget.design.price.toStringAsFixed(0)
          : widget.design.price.toStringAsFixed(2));
  late int _qty = widget.design.qty;
  late Uint8List? _photo = widget.design.photo;
  late List<Color> _cols = List.of(widget.design.colours);

  Future<void> _changePhoto() async {
    final p = await pickPhoto(context);
    if (p != null && mounted) setState(() => _photo = p);
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  void _save() {
    final s = context.read<AppState>();
    final d = widget.design;
    final name = _name.text.trim();
    final price = double.tryParse(_price.text.trim());
    if (name.isEmpty) {
      showToast(context, 'Add the design name first.');
      return;
    }
    if (price == null || price <= 0) {
      showToast(context, 'Type a price, e.g. 15');
      return;
    }
    d.name = name;
    d.price = price;
    d.qty = _qty;
    d.photo = _photo;
    d.colours = List.of(_cols);
    if (_cols.isNotEmpty) d.colour = _cols.first;
    s.updateDesign(d);
    final m = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    m.showSnackBar(SnackBar(content: Text('$name saved')));
  }

  Future<void> _delete() async {
    final s = context.read<AppState>();
    final d = widget.design;
    final ok = await confirmDelete(context, 'Delete ${d.name}?',
        'It will be removed from Stock and Booth sale. Past sales keep their totals. This can’t be undone.');
    if (!ok || !mounted) return;
    final m = ScaffoldMessenger.of(context);
    s.deleteDesign(d);
    Navigator.pop(context);
    m.showSnackBar(SnackBar(content: Text('${d.name} deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.design;
    final maxH = MediaQuery.of(context).size.height * 0.85;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxH),
      child: Padding(
      padding: EdgeInsets.fromLTRB(
          20, 12, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                        color: AppColors.line,
                        borderRadius: BorderRadius.circular(3))),
              ),
              const SizedBox(height: 14),
              Text('Edit design', style: AppText.heading(21)),
              const SizedBox(height: 14),
              // Picture
              FieldLabel('Picture',
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 84,
                        height: 84,
                        child: _photo != null
                            ? Image.memory(_photo!, fit: BoxFit.cover)
                            : ColoredBox(
                                color: AppColors.lavenderTint,
                                child: Center(
                                    child: BeadRing(
                                        colour: _cols.isNotEmpty
                                            ? _cols.first
                                            : d.colour,
                                        size: 40)),
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SecondaryButton(
                                _photo == null ? 'Add photo' : 'Change photo',
                                height: 40,
                                icon: Icons.photo_camera_outlined,
                                onPressed: _changePhoto),
                            if (_photo != null) ...[
                              const SizedBox(height: 6),
                              TextButton(
                                onPressed: () => setState(() => _photo = null),
                                child: Text('Remove photo',
                                    style: AppText.body(13,
                                        color: AppColors.pinkText,
                                        weight: FontWeight.w700)),
                              ),
                            ],
                          ]),
                    ),
                  ])),
              const SizedBox(height: 14),
              FieldLabel('Design name',
                  child: TextField(controller: _name)),
              const SizedBox(height: 12),
              FieldLabel('Price (RM)',
                  child: TextField(
                      controller: _price,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true))),
              const SizedBox(height: 14),
              ColourChooser(
                colours: _cols,
                onChanged: (c) => setState(() => _cols = c),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: Text('In stock',
                      style: AppText.body(15, weight: FontWeight.w600)),
                ),
                QtyStepper(
                  text: _qty == 0 ? 'Sold out' : '$_qty',
                  onLess: () =>
                      setState(() => _qty = (_qty - 1).clamp(0, 9999)),
                  onMore: () => setState(() => _qty++),
                ),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                  child: SecondaryButton('Cancel',
                      onPressed: () => Navigator.pop(context)),
                ),
                const SizedBox(width: 10),
                Expanded(
                    flex: 2, child: PrimaryButton('Save', onPressed: _save)),
              ]),
              const SizedBox(height: 6),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: AppColors.red),
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text('Delete design',
                    style: AppText.body(14,
                        color: AppColors.red, weight: FontWeight.w700)),
              ),
            ]),
        ),
      ),
      ),
    );
  }
}
