import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';

/// Saves the app data on the phone so it is still there after the page
/// is refreshed or the app is closed. On the web build this uses the
/// browser's local storage (Safari on Faith's iPhone).
///
/// Step 2 (backend) can replace this with Firestore.
class Storage {
  static const _key = 'gbm_data_v1';

  static Future<Map<String, dynamic>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null; // broken data: start again from the sample data
    }
  }

  /// Saves run one after another, in the order they were asked for, so a
  /// slower older save can never overwrite a newer one (e.g. changing the
  /// email and then dark mode straight away).
  static Future<void> _last = Future.value();

  static Future<void> save(Map<String, dynamic> data) {
    final raw = jsonEncode(data); // snapshot of the data right now
    _last = _last.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, raw);
    }).catchError((_) {});
    return _last;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }

  // ---------- colours and dates ----------
  // ignore: deprecated_member_use
  static int c(Color x) => x.value;
  static Color toC(dynamic v) => Color(v as int);
  static String d(DateTime x) => x.toIso8601String();
  static DateTime toD(dynamic v) => DateTime.parse(v as String);

  // ---------- Design ----------
  static Map<String, dynamic> design(Design x) => {
        'id': x.id,
        'category': x.category,
        'name': x.name,
        'detail': x.detail,
        'price': x.price,
        'qty': x.qty,
        'colour': c(x.colour),
        'lengthCm': x.lengthCm,
        'oneOfAKind': x.oneOfAKind,
        'lowAlert': x.lowAlert,
        'colours': x.colours.map(c).toList(),
        'description': x.description,
        'photo': x.photo == null ? null : base64Encode(x.photo!),
      };

  static Design toDesign(Map<String, dynamic> m) => Design(
        id: m['id'],
        category: m['category'],
        name: m['name'],
        detail: m['detail'] ?? '',
        price: (m['price'] as num).toDouble(),
        qty: m['qty'],
        colour: toC(m['colour']),
        lengthCm: (m['lengthCm'] as num?)?.toDouble(),
        oneOfAKind: m['oneOfAKind'] ?? false,
        lowAlert: m['lowAlert'] ?? 2,
        colours: (m['colours'] as List?)?.map(toC).toList(),
        description: m['description'] ?? '',
        photo: m['photo'] == null ? null : base64Decode(m['photo'] as String),
      );

  // ---------- Sale ----------
  static Map<String, dynamic> sale(Sale x) => {
        'id': x.id,
        'eventId': x.eventId,
        'customerNo': x.customerNo,
        'time': d(x.time),
        'method': x.method.name,
        'proof': x.proof,
        'lines': [
          for (final l in x.lines)
            {'designId': l.designId, 'qty': l.qty, 'unitPrice': l.unitPrice}
        ],
      };

  static Sale toSale(Map<String, dynamic> m) => Sale(
        id: m['id'],
        eventId: m['eventId'],
        customerNo: m['customerNo'],
        time: toD(m['time']),
        method: PayMethod.values.byName(m['method']),
        proof: m['proof'],
        lines: [
          for (final l in (m['lines'] as List))
            SaleLine(l['designId'], l['qty'], (l['unitPrice'] as num).toDouble())
        ],
      );

  // ---------- CustomOrder ----------
  static Map<String, dynamic> order(CustomOrder x) => {
        'id': x.id,
        'customer': x.customer,
        'contact': x.contact,
        'via': x.via,
        'type': x.type,
        'item': x.item,
        'palette': x.palette,
        'lengthCm': x.lengthCm,
        'price': x.price,
        'deposit': x.deposit,
        'due': d(x.due),
        'stage': x.stage,
        'notes': x.notes,
        'pictures': x.pictures,
        'proof': x.proof,
        'payMethod': x.payMethod,
        'paidAt': x.paidAt == null ? null : d(x.paidAt!),
        'colours': x.colours.map(c).toList(),
      };

  static CustomOrder toOrder(Map<String, dynamic> m) => CustomOrder(
        id: m['id'],
        customer: m['customer'],
        contact: m['contact'] ?? '',
        via: m['via'] ?? '',
        type: m['type'] ?? '',
        item: m['item'] ?? '',
        palette: m['palette'] ?? '',
        lengthCm: (m['lengthCm'] as num?)?.toDouble(),
        price: (m['price'] as num).toDouble(),
        deposit: (m['deposit'] as num?)?.toDouble() ?? 0,
        due: toD(m['due']),
        stage: m['stage'],
        notes: m['notes'] ?? '',
        pictures: m['pictures'] ?? 0,
        proof: m['proof'] ?? false,
        payMethod: m['payMethod'] ?? '',
        paidAt: m['paidAt'] == null ? null : toD(m['paidAt']),
        colours: (m['colours'] as List?)?.map(toC).toList(),
      );

  // ---------- CalendarItem ----------
  static Map<String, dynamic> cal(CalendarItem x) => {
        'id': x.id,
        'kind': x.kind.name,
        'date': d(x.date),
        'title': x.title,
        'time': x.time,
        'place': x.place,
        'sub': x.sub,
        'forEventId': x.forEventId,
        'done': x.done,
        'isTask': x.isTask,
      };

  static CalendarItem toCal(Map<String, dynamic> m) => CalendarItem(
        id: m['id'],
        kind: CalendarKind.values.byName(m['kind']),
        date: toD(m['date']),
        title: m['title'],
        time: m['time'] ?? '',
        place: m['place'] ?? '',
        sub: m['sub'] ?? '',
        forEventId: m['forEventId'],
        done: m['done'] ?? false,
        isTask: m['isTask'] ?? false,
      );
}
