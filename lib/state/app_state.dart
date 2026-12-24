import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/models.dart';
import 'storage.dart';

/// All app data lives here (Provider). Screens read it with
/// `context.watch<AppState>()` and change it through the methods below.
///
/// Step 2: swap the demo lists for Firestore collections. The method names
/// can stay the same so the screens do not need to change.
class AppState extends ChangeNotifier {
  AppState() {
    _loadSample();
  }

  void _loadSample() {
    designs = DemoData.designs();
    sales = DemoData.sales();
    orders = DemoData.orders();
    calendar = DemoData.calendar();
    events = DemoData.pastEvents();
    soldByEvent = DemoData.soldByEvent();
  }

  // ---------------- saving on the phone ----------------
  /// Call once when the app starts (see main.dart). Loads what Faith saved
  /// last time; the first time it keeps the sample data.
  Future<void> load() async {
    final m = await Storage.load();
    if (m == null) return;
    try {
      designs = [for (final x in m['designs'] as List) Storage.toDesign(x)];
      sales = [for (final x in m['sales'] as List) Storage.toSale(x)];
      orders = [for (final x in m['orders'] as List) Storage.toOrder(x)];
      calendar = [for (final x in m['calendar'] as List) Storage.toCal(x)];
      soldByEvent = {
        for (final e in (m['soldByEvent'] as Map).entries)
          e.key as String: Map<String, int>.from(e.value as Map)
      };
      shopName = m['shopName'] ?? shopName;
      nickname = m['nickname'] ?? nickname;
      faceId = m['faceId'] ?? faceId;
      themeMode = m['themeMode'] ?? themeMode;
      email = m['email'] ?? email;
      emailPending = m['emailPending'] ?? '';
      logoRemoved = m['logoRemoved'] ?? logoRemoved;
      if (m['categories'] != null) {
        categories = List<String>.from(m['categories'] as List);
      }
      _nextDesign = m['nextDesign'] ?? _nextDesign;
      _nextSale = m['nextSale'] ?? _nextSale;
      _nextOrder = m['nextOrder'] ?? _nextOrder;
      _nextCal = m['nextCal'] ?? _nextCal;
      if (m['addedSuggestions'] != null) {
        addedSuggestions
          ..clear()
          ..addAll(List<String>.from(m['addedSuggestions'] as List));
      }
    } catch (_) {
      _loadSample(); // saved data is from an older version: start again
    }
    notifyListeners();
  }

  void _save() {
    Storage.save({
      'designs': designs.map(Storage.design).toList(),
      'sales': sales.map(Storage.sale).toList(),
      'orders': orders.map(Storage.order).toList(),
      'calendar': calendar.map(Storage.cal).toList(),
      'soldByEvent': soldByEvent,
      'shopName': shopName,
      'nickname': nickname,
      'faceId': faceId,
      'themeMode': themeMode,
      'email': email,
      'emailPending': emailPending,
      'logoRemoved': logoRemoved,
      'categories': categories,
      'nextDesign': _nextDesign,
      'nextSale': _nextSale,
      'nextOrder': _nextOrder,
      'nextCal': _nextCal,
      'addedSuggestions': addedSuggestions.toList(),
    });
  }

  /// Settings > Start again with sample data.
  Future<void> resetToSample() async {
    await Storage.clear();
    _loadSample();
    addedSuggestions.clear();
    shopName = 'Queens.Trinket';
    nickname = 'Faith';
    categories = List.of(Categories.all);
    faceId = true;
    themeMode = 'Light';
    logoRemoved = false;
    email = 'faith@queenstrinket.com';
    emailPending = '';
    notifyListeners();
  }

  final DateTime today = DemoData.today;

  // ---------------- bottom tabs ----------------
  /// 0 Home, 1 Stock, 2 Orders, 3 Calendar, 4 AI Assistant.
  int tab = 0;

  void goToTab(int i) {
    tab = i;
    notifyListeners();
  }

  // ---------------- profile & settings ----------------
  String shopName = 'Queens.Trinket';
  String nickname = 'Faith';
  String email = 'faith@queenstrinket.com';
  bool faceId = true;

  /// New email waiting for the owner to tap the confirmation link.
  /// The login email only changes after confirmEmailChange().
  String emailPending = '';

  void requestEmailChange(String mail) {
    emailPending = mail;
    _save();
    notifyListeners();
  }

  void cancelEmailChange() {
    emailPending = '';
    _save();
    notifyListeners();
  }

  /// Demo stand-in for tapping the link in the email.
  void confirmEmailChange() {
    if (emailPending.isEmpty) return;
    email = emailPending;
    emailPending = '';
    _save();
    notifyListeners();
  }

  /// True after Settings > Logo > Remove photo (shows initials instead).
  bool logoRemoved = false;

  void setLogoRemoved(bool v) {
    logoRemoved = v;
    _save();
    notifyListeners();
  }

  void updateProfile({String? shop, String? nick, String? mail}) {
    if (shop != null) shopName = shop;
    if (nick != null) nickname = nick;
    if (mail != null) email = mail;
    _save();
    notifyListeners();
  }

  /// 'Light', 'Dark' or 'Match device' (Settings > Appearance).
  String themeMode = 'Light';

  void setThemeMode(String m) {
    themeMode = m;
    _save();
    notifyListeners();
  }

  void setFaceId(bool v) {
    faceId = v;
    _save();
    notifyListeners();
  }

  // ---------------- offline / sync ----------------
  /// Demo switch (Settings > Data). When offline, changes queue up and the
  /// header shows "Offline · n to sync".
  bool online = false;
  int pendingSync = 3;
  String lastSynced = '2 min ago';

  void setOnline(bool v) {
    online = v;
    if (online) {
      pendingSync = 0;
      lastSynced = 'just now';
    }
    notifyListeners();
  }

  void _changed() {
    if (!online) pendingSync++;
    _save();
    notifyListeners();
  }

  // ---------------- categories ----------------
  /// Faith can add her own categories (Add design, Settings).
  List<String> categories = List.of(Categories.all);

  /// Adds a category. Returns false when it is empty or already there.
  bool addCategory(String name) {
    final n = name.trim();
    if (n.isEmpty ||
        categories.any((c) => c.toLowerCase() == n.toLowerCase())) {
      return false;
    }
    categories.add(n);
    _changed();
    return true;
  }

  /// Removes a category. Returns false when designs still use it.
  bool removeCategory(String name) {
    if (designs.any((d) => d.category == name) || categories.length <= 1) {
      return false;
    }
    categories.remove(name);
    _changed();
    return true;
  }

  // ---------------- collection ----------------
  late List<Design> designs;

  Design? designById(String id) {
    for (final d in designs) {
      if (d.id == id) return d;
    }
    return null;
  }

  List<Design> designsIn(String category) =>
      designs.where((d) => d.category == category).toList();

  List<Design> get lowDesigns => designs.where((d) => d.isLow).toList();

  int _nextDesign = 100;

  /// A new id for a design added by Faith.
  String newDesignId() => 'd${_nextDesign++}';

  void addDesign(Design d) {
    designs.add(d);
    _changed();
  }

  /// Save changes made to a design (name, price, stock ...).
  void updateDesign(Design d) => _changed();

  /// Change stock by [by] pieces (e.g. +1 or -1). Never goes below 0.
  void changeStock(Design d, int by) {
    d.qty = (d.qty + by).clamp(0, 9999);
    _changed();
  }

  /// Remove a design from the collection. Past sales keep their totals.
  void deleteDesign(Design d) {
    designs.remove(d);
    _changed();
  }

  // ---------------- sales & best sellers ----------------
  late List<EventInfo> events;
  late Map<String, Map<String, int>> soldByEvent;
  late List<Sale> sales;
  int _nextSale = 100;

  /// Today's convention (the live booth).
  EventInfo get liveEvent => events.first;

  EventInfo eventById(String id) =>
      events.firstWhere((e) => e.id == id, orElse: () => events.first);

  Sale? saleById(String id) {
    for (final x in sales) {
      if (x.id == id) return x;
    }
    return null;
  }

  /// Sales for one event (or all when [eventId] is null), newest first.
  List<Sale> salesFor(String? eventId, {PayMethod? method}) => sales
      .where((x) =>
          (eventId == null || x.eventId == eventId) &&
          (method == null || x.method == method))
      .toList()
    ..sort((a, b) => b.time.compareTo(a.time));

  List<Sale> get salesToday =>
      sales.where((x) => sameDay(x.time, today)).toList();

  /// Booth sale: deducts stock, adds to best sellers and saves the customer
  /// with how they paid. Returns the new sale.
  Sale? recordSale(String eventId, Map<String, int> cart, PayMethod method) {
    final lines = <SaleLine>[];
    final sold = soldByEvent.putIfAbsent(eventId, () => {});
    cart.forEach((id, q) {
      final d = designById(id);
      if (d == null || q <= 0) return;
      d.qty = (d.qty - q).clamp(0, 1 << 30);
      sold[id] = (sold[id] ?? 0) + q;
      lines.add(SaleLine(id, q, d.price));
    });
    if (lines.isEmpty) return null;
    final no = sales
            .where((x) => x.eventId == eventId)
            .fold(0, (m, x) => x.customerNo > m ? x.customerNo : m) +
        1;
    final now = DateTime.now();
    final sale = Sale(
      id: 's${_nextSale++}',
      eventId: eventId,
      customerNo: no,
      time: DateTime(today.year, today.month, today.day, now.hour, now.minute),
      lines: lines,
      method: method,
    );
    sales.insert(0, sale);
    _changed();
    return sale;
  }

  /// Delete a wrong sale: the pieces go back into stock and the totals
  /// and best sellers are recalculated.
  void deleteSale(Sale sale) {
    final sold = soldByEvent[sale.eventId];
    for (final l in sale.lines) {
      final d = designById(l.designId);
      if (d != null) d.qty += l.qty;
      if (sold != null && sold.containsKey(l.designId)) {
        sold[l.designId] = (sold[l.designId]! - l.qty).clamp(0, 1 << 30);
      }
    }
    sales.remove(sale);
    _changed();
  }

  /// Add or replace the payment screenshot of a QR sale.
  void setSaleProof(Sale sale, bool has) {
    sale.proof = has;
    _changed();
  }

  /// Units sold per design for one event, or all events when [eventId] is null.
  Map<String, int> soldFor(String? eventId) {
    if (eventId != null) return Map.of(soldByEvent[eventId] ?? {});
    final all = <String, int>{};
    for (final m in soldByEvent.values) {
      m.forEach((k, v) => all[k] = (all[k] ?? 0) + v);
    }
    return all;
  }

  double revenueFor(String? eventId) {
    double sum = 0;
    soldFor(eventId).forEach((id, q) => sum += q * (designById(id)?.price ?? 0));
    return sum;
  }

  int unitsFor(String? eventId) =>
      soldFor(eventId).values.fold(0, (a, b) => a + b);

  /// Ranked (designId, units) pairs, best first.
  List<MapEntry<String, int>> ranking(String? eventId) {
    final list = soldFor(eventId)
        .entries
        .where((e) => e.value > 0 && designById(e.key) != null)
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  /// Events that have best-seller history.
  List<EventInfo> get rankedEvents =>
      events.where((e) => soldByEvent.containsKey(e.id)).toList();

  // ---------------- custom orders ----------------
  late List<CustomOrder> orders;
  int _nextOrder = 15;

  CustomOrder? orderById(String id) {
    for (final o in orders) {
      if (o.id == id) return o;
    }
    return null;
  }

  List<CustomOrder> get activeOrders => orders.where((o) => !o.isDone).toList();

  int daysLeft(CustomOrder o) => o.due.difference(today).inDays;

  bool isOverdue(CustomOrder o) => !o.isDone && daysLeft(o) < 0;
  bool isDueSoon(CustomOrder o) =>
      !o.isDone && daysLeft(o) >= 0 && daysLeft(o) <= 4;

  void nextStage(CustomOrder o) {
    o.stage = (o.stage + 1).clamp(0, 4);
    _changed();
  }

  void previousStage(CustomOrder o) {
    o.stage = (o.stage - 1).clamp(0, 4);
    _changed();
  }

  void updateOrder(CustomOrder o) => _changed();

  String addOrder(CustomOrder Function(String id) build) {
    final id = 'o${_nextOrder++}';
    orders.insert(0, build(id));
    _changed();
    return id;
  }

  void deleteOrder(CustomOrder o) {
    orders.remove(o);
    _changed();
  }

  // ---------------- calendar ----------------
  late List<CalendarItem> calendar;
  int _nextCal = 100;

  String newCalendarId() => 'c${_nextCal++}';

  void addCalendarItem(CalendarItem item) {
    calendar.add(item);
    calendar.sort((a, b) => a.date.compareTo(b.date));
    _changed();
  }

  /// Remove an event, stock check or reminder. Deleting an event also
  /// removes the stock check that was made for it.
  void deleteCalendarItem(CalendarItem item) {
    calendar.remove(item);
    if (item.kind == CalendarKind.event) {
      calendar.removeWhere((c) =>
          c.kind == CalendarKind.stock &&
          (c.forEventId == item.id || c.sub == 'For ${item.title}'));
    }
    _changed();
  }

  void toggleTask(CalendarItem item) {
    item.done = !item.done;
    _changed();
  }

  /// The stock-check task linked to an event, if any.
  CalendarItem? stockCheckFor(String eventId) {
    for (final c in calendar) {
      if (c.forEventId == eventId) return c;
    }
    return null;
  }

  // ---------------- AI assistant (demo) ----------------
  final Set<String> savedTrends = {'pearl'};
  final Set<String> hiddenTrends = {};
  final Set<String> addedSuggestions = {};

  void toggleSavedTrend(String id) {
    savedTrends.contains(id) ? savedTrends.remove(id) : savedTrends.add(id);
    notifyListeners();
  }

  void hideTrend(String id) {
    hiddenTrends.add(id);
    notifyListeners();
  }

  void undoHiddenTrends() {
    hiddenTrends.clear();
    notifyListeners();
  }

  /// Adds a found event to the calendar, plus a stock check one week
  /// before it (same as adding an event by hand).
  /// True when the calendar already has this event (same name and day).
  bool inCalendar(String name, DateTime date) => calendar.any((c) =>
      c.kind == CalendarKind.event && c.title == name && sameDay(c.date, date));

  void addSuggestionToCalendar(EventSuggestion s) {
    if (inCalendar(s.name, s.date)) return;
    addedSuggestions.add(s.id);
    calendar.add(CalendarItem(
      id: newCalendarId(),
      kind: CalendarKind.event,
      date: s.date,
      title: s.name,
      time: s.when,
      place: s.where,
    ));
    calendar.add(CalendarItem(
      id: newCalendarId(),
      kind: CalendarKind.stock,
      date: s.date.subtract(const Duration(days: 7)),
      title: 'Stock check',
      sub: 'For ${s.name}',
      isTask: true,
    ));
    calendar.sort((a, b) => a.date.compareTo(b.date));
    _changed();
  }

  /// Day the Calendar tab should jump to next time it is shown
  /// (e.g. after "View" on an event added from the Assistant).
  DateTime? calendarFocus;

  void showInCalendar(DateTime day) {
    calendarFocus = day;
    tab = 3;
    notifyListeners();
  }
}
