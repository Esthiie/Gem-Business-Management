import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../routes.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/event_picker.dart';
import 'sale_detail_screen.dart';

/// Sales record (UI-07): every customer, what they bought and how they paid,
/// grouped by day. Filter by event and by Cash / QR.
class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  String? _eventId; // null = all events
  PayMethod? _method; // null = all

  Future<void> _open(Sale sale) async {
    final deleted = await Navigator.pushNamed(context, Routes.saleDetail,
        arguments: sale.id);
    if (!mounted || deleted is! String) return;
    showToast(context, deleted);
  }

  /// Booth sales and paid custom orders in one history.
  List<_Line> _lines(AppState s, {PayMethod? method}) {
    final list = <_Line>[];
    if (_eventId != 'orders') {
      for (final x in s.salesFor(_eventId, method: method)) {
        list.add(_Line(
            time: x.time,
            group: s.eventById(x.eventId).name,
            amount: x.total,
            items: x.items,
            method: x.method,
            sale: x));
      }
    }
    if (_eventId == null || _eventId == 'orders') {
      for (final o in s.orders.where((o) => o.isPaid)) {
        final m = o.payMethod == 'cash' ? PayMethod.cash : PayMethod.qr;
        if (method != null && m != method) continue;
        list.add(_Line(
            time: o.paidAt ?? o.due,
            group: 'Custom orders',
            amount: o.price,
            items: 1,
            method: m,
            order: o));
      }
    }
    list.sort((a, b) => b.time.compareTo(a.time));
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final all = _lines(s);
    double sum(Iterable<_Line> l) => l.fold(0.0, (a, x) => a + x.amount);
    final cash = all.where((x) => x.method == PayMethod.cash);
    final qr = all.where((x) => x.method == PayMethod.qr);
    final shown = _lines(s, method: _method);

    // Group by day and event (or "Custom orders"), newest first.
    final days = <String, List<_Line>>{};
    for (final x in shown) {
      final key = '${x.time.year}-${x.time.month}-${x.time.day}|${x.group}';
      days.putIfAbsent(key, () => []).add(x);
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const AppHeader(
              title: 'Sales',
              subtitle: 'Sales and payment history',
              backLabel: 'Booth sale',
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    EventPicker(
                      label: 'Showing',
                      stacked: true,
                      options: [
                        EventOption(
                            null, 'All events', '${s.events.length} events'),
                        for (final e in s.events)
                          EventOption(e.id, e.name, e.dates),
                        EventOption('orders', 'Custom orders',
                            'Paid custom orders'),
                      ],
                      selected: _eventId,
                      onSelected: (id) => setState(() => _eventId = id),
                    ),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(
                          child: _Stat('Total', rm(sum(all)),
                              customers(all.length))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: _Stat(
                              'Items sold',
                              '${all.fold<int>(0, (a, x) => a + x.items)}',
                              'pieces')),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                          child: _Stat('Cash', rm(sum(cash)),
                              customers(cash.length),
                              accent: AppColors.greenText)),
                      const SizedBox(width: 8),
                      Expanded(
                          child: _Stat('QR (DuitNow / TNG)', rm(sum(qr)),
                              customers(qr.length),
                              accent: AppColors.purple)),
                    ]),
                    const SizedBox(height: 12),
                    ChoiceChips(
                      options: const ['All', 'Cash', 'QR (TNG / DuitNow)'],
                      selected: (o) =>
                          (o == 'All' && _method == null) ||
                          (o == 'Cash' && _method == PayMethod.cash) ||
                          (o.startsWith('QR') && _method == PayMethod.qr),
                      onSelected: (o) => setState(() => _method = o == 'All'
                          ? null
                          : (o == 'Cash' ? PayMethod.cash : PayMethod.qr)),
                    ),
                    if (shown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 30),
                        child: Text('No sales here yet.',
                            textAlign: TextAlign.center,
                            style: AppText.body(14, color: AppColors.muted)),
                      ),
                    for (final entry in days.entries) ...[
                      const SizedBox(height: 6),
                      Row(children: [
                        Expanded(
                          child: Text(_dayLabel(s, entry.value.first.time),
                              style: AppText.label),
                        ),
                        Text(
                            '${customers(entry.value.length)} · ${rm(sum(entry.value))}',
                            style: AppText.body(12, color: AppColors.muted)),
                      ]),
                      Text(entry.value.first.group,
                          style: AppText.body(11, color: AppColors.muted)),
                      const SizedBox(height: 6),
                      CardBox(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Column(children: [
                          for (var i = 0; i < entry.value.length; i++)
                            if (entry.value[i].sale != null)
                              _SaleRow(
                                sale: entry.value[i].sale!,
                                last: i == entry.value.length - 1,
                                onTap: () => _open(entry.value[i].sale!),
                              )
                            else
                              _OrderRow(
                                order: entry.value[i].order!,
                                method: entry.value[i].method,
                                last: i == entry.value.length - 1,
                              ),
                        ]),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ]),
            ),
          ],
        ),
      ),
    );
  }

  String _dayLabel(AppState s, DateTime d) {
    final label = '${weekday(d)} ${shortDate(d)}'.toUpperCase();
    return sameDay(d, s.today) ? 'TODAY · $label' : label;
  }
}

/// One row of the history: a booth sale or a paid custom order.
class _Line {
  _Line({
    required this.time,
    required this.group,
    required this.amount,
    required this.items,
    required this.method,
    this.sale,
    this.order,
  });
  final DateTime time;
  final String group;
  final double amount;
  final int items;
  final PayMethod method;
  final Sale? sale;
  final CustomOrder? order;
}

/// A paid custom order in the history. Tap to open the order.
class _OrderRow extends StatelessWidget {
  const _OrderRow(
      {required this.order, required this.method, required this.last});
  final CustomOrder order;
  final PayMethod method;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final o = order;
    return InkWell(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => OrderSaleDetailScreen(orderId: o.id))),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(o.customer,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(15, weight: FontWeight.w700)),
                ),
                const SizedBox(width: 6),
                Pill('Custom order',
                    fg: AppColors.purple, bg: AppColors.lavenderTint, radius: 6),
              ]),
              const SizedBox(height: 2),
              Text('${o.type} · ${o.item}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(12, color: AppColors.muted)),
            ]),
          ),
          const SizedBox(width: 10),
          Text(rm(o.price), style: AppText.body(15, weight: FontWeight.w700)),
          if (method == PayMethod.qr && o.proof) ...[
            const SizedBox(width: 6),
            Icon(Icons.receipt_long_outlined, size: 18, color: AppColors.purple),
          ],
          const SizedBox(width: 8),
          PayTag(method),
          Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.muted),
        ]),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.sub, {this.accent});
  final String label;
  final String value;
  final String sub;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return CardBox(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body(12,
                color: accent ?? AppColors.muted, weight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(value, style: AppText.heading(22)),
        Text(sub, style: AppText.body(12, color: AppColors.muted)),
      ]),
    );
  }
}

class _SaleRow extends StatelessWidget {
  const _SaleRow({required this.sale, required this.last, required this.onTap});
  final Sale sale;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final what = sale.lines.map((l) {
      final name = s.designById(l.designId)?.name ?? 'Item';
      return l.qty > 1 ? '$name ×${l.qty}' : name;
    }).join(', ');
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: last
              ? null
              : Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${sale.customer}  · ${clock(sale.time)}',
                  style: AppText.body(15, weight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text('${pcs(sale.items)} · $what',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(12, color: AppColors.muted)),
            ]),
          ),
          const SizedBox(width: 10),
          Text(rm(sale.total), style: AppText.body(15, weight: FontWeight.w700)),
          if (sale.method == PayMethod.qr && sale.proof) ...[
            const SizedBox(width: 6),
            Tooltip(
              message: 'Payment proof saved',
              child: Icon(Icons.receipt_long_outlined,
                  size: 18, color: AppColors.purple),
            ),
          ],
          const SizedBox(width: 8),
          PayTag(sale.method),
          Icon(Icons.chevron_right_rounded,
              size: 18, color: AppColors.muted),
        ]),
      ),
    );
  }
}

/// Small green "Cash" or purple "QR" tag.
class PayTag extends StatelessWidget {
  const PayTag(this.method, {super.key, this.long = false});
  final PayMethod method;
  final bool long;

  @override
  Widget build(BuildContext context) {
    final cash = method == PayMethod.cash;
    return Pill(long ? method.long : method.short,
        fg: cash ? AppColors.greenText : AppColors.purple,
        bg: cash ? AppColors.greenSoft : AppColors.purpleSoft,
        radius: 7);
  }
}
