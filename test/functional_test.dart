// Functional test cases from the Software Testing Document, Section 2.1.
// Each test name starts with its Test ID (TC-xx) so the results can be
// copied straight into the LOGTEST / STD table.
//
// Run:  flutter test test/functional_test.dart --reporter expanded

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gem_business_management/models/models.dart';
import 'package:gem_business_management/state/app_state.dart';

/// Lets the background save (shared_preferences) finish.
Future<void> settle() => Future.delayed(const Duration(milliseconds: 50));

Design newDesign(AppState s,
        {String name = 'Test charm',
        String category = Categories.phoneCharms,
        int qty = 5,
        int lowAlert = 2,
        bool one = false}) =>
    Design(
      id: s.newDesignId(),
      category: category,
      name: name,
      detail: 'Test',
      price: 12,
      qty: qty,
      colour: const Color(0xFFF2B9C6),
      lowAlert: lowAlert,
      oneOfAKind: one,
    );

CustomOrder newOrder(String id, {String pay = '', bool proof = false}) =>
    CustomOrder(
      id: id,
      customer: 'Test customer',
      contact: '@test',
      via: 'Instagram',
      type: Categories.bracelets,
      item: 'Rose bracelet',
      palette: 'Rose / pearl',
      lengthCm: null,
      price: 18,
      due: DateTime(2026, 12, 31),
      stage: 0,
      payMethod: pay,
      proof: proof,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  // ---------------- FR-01 User management ----------------
  group('FR-01 User management', () {
    test('TC-01 FR-01-02 shop name and nickname are updated', () {
      final s = AppState();
      s.updateProfile(shop: 'Queens Trinket Co', nick: 'Kak Faith');
      expect(s.shopName, 'Queens Trinket Co');
      expect(s.nickname, 'Kak Faith');
    });

    test('TC-05 FR-01-02 profile and dark mode are kept after reopening',
        () async {
      final s = AppState();
      s.updateProfile(mail: 'faith@gmail.com');
      s.setThemeMode('Dark');
      await settle();
      final again = AppState();
      await again.load();
      expect(again.email, 'faith@gmail.com');
      expect(again.themeMode, 'Dark');
    });
  });

  // ---------------- FR-02 Inventory ----------------
  group('FR-02 Inventory and stock', () {
    test('TC-07 FR-02-01 a valid new design is added to its category', () {
      final s = AppState();
      final before = s.designsIn(Categories.phoneCharms).length;
      s.addDesign(newDesign(s, name: 'Moon charm'));
      expect(s.designsIn(Categories.phoneCharms).length, before + 1);
      expect(s.designs.any((d) => d.name == 'Moon charm'), isTrue);
    });

    test('TC-09 FR-02-01 new category: added once, duplicate and empty refused',
        () {
      final s = AppState();
      expect(s.addCategory('Keychains'), isTrue);
      expect(s.addCategory('keychains'), isFalse); // same name, any case
      expect(s.addCategory('   '), isFalse); // empty
      expect(s.categories.where((c) => c == 'Keychains').length, 1);
    });

    test('TC-10 FR-02-02 filtering by category returns only that category',
        () {
      final s = AppState();
      final list = s.designsIn(Categories.bracelets);
      expect(list, isNotEmpty);
      expect(list.every((d) => d.category == Categories.bracelets), isTrue);
    });

    test('TC-11 FR-02-03 low-stock boundary: at alert = low, above = not low',
        () {
      final s = AppState();
      final d = newDesign(s, qty: 2, lowAlert: 2);
      expect(d.isLow, isTrue); // exactly at the alert level
      d.qty = 3;
      expect(d.isLow, isFalse); // one above
      d.qty = 0;
      expect(d.isLow, isFalse); // sold out is shown as Sold out, not low
      expect(d.isOut, isTrue);
    });

    test('TC-12 FR-02-03 a one-of-a-kind piece never shows a low-stock alert',
        () {
      final s = AppState();
      final d = newDesign(s, qty: 1, lowAlert: 2, one: true);
      expect(d.isLow, isFalse);
    });

    test('TC-13 FR-02 stock cannot go below 0 when edited', () {
      final s = AppState();
      final d = newDesign(s, qty: 3);
      s.addDesign(d);
      s.changeStock(d, -5);
      expect(d.qty, 0);
      s.changeStock(d, 4);
      expect(d.qty, 4);
    });

    test('TC-14 FR-02 a deleted design is removed and skipped in best sellers',
        () {
      final s = AppState();
      final d = s.designById('d2')!;
      s.deleteDesign(d);
      expect(s.designById('d2'), isNull);
      expect(s.ranking(null).any((e) => e.key == 'd2'), isFalse);
    });

    test('TC-15 FR-02 a category that still has designs cannot be removed', () {
      final s = AppState();
      expect(s.removeCategory(Categories.bracelets), isFalse);
      s.addCategory('Rings');
      expect(s.removeCategory('Rings'), isTrue);
    });
  });

  // ---------------- FR-03 Booth sales ----------------
  group('FR-03 Convention POS', () {
    test('TC-16 FR-03-01 a cash sale deducts stock and records Cash', () {
      final s = AppState();
      final d = s.designById('d2')!;
      final before = d.qty;
      final sale = s.recordSale('xkid', {'d2': 2}, PayMethod.cash)!;
      expect(d.qty, before - 2);
      expect(sale.method, PayMethod.cash);
      expect(sale.total, 2 * d.price);
    });

    test('TC-17 FR-03-01 an empty cart does not create a sale', () {
      final s = AppState();
      final count = s.sales.length;
      expect(s.recordSale('xkid', {}, PayMethod.cash), isNull);
      expect(s.recordSale('xkid', {'d2': 0}, PayMethod.qr), isNull);
      expect(s.sales.length, count);
    });

    test('TC-18 FR-03-01 selling the last pieces leaves stock at 0, not below',
        () {
      final s = AppState();
      final d = s.designById('d2')!;
      s.recordSale('xkid', {'d2': d.qty + 3}, PayMethod.cash);
      expect(d.qty, 0);
      expect(d.isOut, isTrue);
    });

    test('TC-19 FR-03-01 QR sales keep payment proof, cash sales do not', () {
      final s = AppState();
      final qr = s.recordSale('xkid', {'d3': 1}, PayMethod.qr)!;
      final cash = s.recordSale('xkid', {'d3': 1}, PayMethod.cash)!;
      expect(qr.proof, isTrue);
      expect(cash.proof, isFalse);
    });

    test('TC-20 FR-03-03 best sellers are sorted from most to fewest sold', () {
      final s = AppState();
      final r = s.ranking('xkid');
      for (var i = 1; i < r.length; i++) {
        expect(r[i - 1].value >= r[i].value, isTrue);
      }
    });

    test('TC-21 FR-03-03 Cash and QR filters split all sales', () {
      final s = AppState();
      final all = s.salesFor(null).length;
      final cash = s.salesFor(null, method: PayMethod.cash).length;
      final qr = s.salesFor(null, method: PayMethod.qr).length;
      expect(cash + qr, all);
    });

    test('TC-22 FR-03 deleting a sale puts the pieces back in stock', () {
      final s = AppState();
      final d = s.designById('d2')!;
      final before = d.qty;
      final sale = s.recordSale('xkid', {'d2': 2}, PayMethod.cash)!;
      s.deleteSale(sale);
      expect(d.qty, before);
      expect(s.saleById(sale.id), isNull);
    });

    test('TC-23 FR-03-04 a sale is still there after the app is reopened',
        () async {
      final s = AppState();
      final sale = s.recordSale('dm', {'d2': 1}, PayMethod.qr)!;
      await settle();
      final again = AppState();
      await again.load();
      expect(again.saleById(sale.id), isNotNull);
      expect(again.designById('d2')!.qty, s.designById('d2')!.qty);
    });
  });

  // ---------------- FR-04 Custom orders ----------------
  group('FR-04 Custom orders', () {
    test('TC-24 FR-04-01 a new order starts as New at the top of the list', () {
      final s = AppState();
      final id = s.addOrder((id) => newOrder(id));
      expect(s.orders.first.id, id);
      expect(s.orderById(id)!.status, 'New');
    });

    test('TC-25 FR-04-02 stages go New → In progress → Ready → Completed and stop',
        () {
      final s = AppState();
      final o = s.orderById(s.addOrder((id) => newOrder(id)))!;
      s.nextStage(o);
      expect(o.status, 'In progress');
      s.nextStage(o);
      s.nextStage(o);
      expect(o.status, 'Ready');
      s.nextStage(o);
      expect(o.status, 'Completed');
      s.nextStage(o); // boundary: already completed
      expect(o.stage, 4);
    });

    test('TC-26 FR-04-02 undo cannot go back past New', () {
      final s = AppState();
      final o = s.orderById(s.addOrder((id) => newOrder(id)))!;
      s.previousStage(o);
      expect(o.stage, 0);
    });

    test('TC-27 FR-04 cash payment counts as paid without a picture', () {
      final o = newOrder('x', pay: 'cash');
      expect(o.isPaid, isTrue);
      expect(o.proof, isFalse);
    });

    test('TC-28 FR-04 DuitNow/TNG is paid only once the screenshot is added',
        () {
      final o = newOrder('x', pay: 'qr');
      expect(o.isPaid, isFalse);
      o.proof = true;
      expect(o.isPaid, isTrue);
    });

    test('TC-29 FR-04 a deleted order is removed', () {
      final s = AppState();
      final o = s.orderById('o11')!;
      s.deleteOrder(o);
      expect(s.orderById('o11'), isNull);
    });
  });

  // ---------------- FR-05 Calendar ----------------
  group('FR-05 Event schedule and calendar', () {
    test('TC-31 FR-05-01 a new event is saved in date order', () {
      final s = AppState();
      s.addCalendarItem(CalendarItem(
          id: s.newCalendarId(),
          kind: CalendarKind.event,
          date: DateTime(2027, 1, 2),
          title: 'New Year Pop-Up'));
      expect(s.calendar.any((c) => c.title == 'New Year Pop-Up'), isTrue);
      for (var i = 1; i < s.calendar.length; i++) {
        expect(!s.calendar[i].date.isBefore(s.calendar[i - 1].date), isTrue);
      }
    });

    test('TC-34 FR-05-01 deleting an event also deletes its stock check', () {
      final s = AppState();
      final ev = s.calendar.firstWhere((c) => c.title == 'Miri Makers Bazaar');
      s.deleteCalendarItem(ev);
      expect(s.calendar.any((c) => c.title == 'Miri Makers Bazaar'), isFalse);
      expect(s.calendar.any((c) => c.sub == 'For Miri Makers Bazaar'), isFalse);
    });

    test('TC-35 FR-05-03 a stock check can be ticked and unticked', () {
      final s = AppState();
      final task = s.calendar.firstWhere((c) => c.isTask && !c.done);
      s.toggleTask(task);
      expect(task.done, isTrue);
      s.toggleTask(task);
      expect(task.done, isFalse);
    });

    test('TC-36 FR-05-01 an event from the Assistant is added once with a stock check 7 days before',
        () {
      final s = AppState();
      final date = DateTime(2026, 12, 5);
      final e = EventSuggestion(
          id: 'xmas',
          name: 'Christmas Bazaar',
          when: '5–6 Dec',
          where: 'Kuching',
          note: '',
          date: date);
      s.addSuggestionToCalendar(e);
      s.addSuggestionToCalendar(e); // second tap: no duplicate
      expect(s.calendar.where((c) => c.title == 'Christmas Bazaar').length, 1);
      expect(s.inCalendar('Christmas Bazaar', date), isTrue);
      final check = s.calendar
          .firstWhere((c) => c.sub == 'For Christmas Bazaar');
      expect(check.date, date.subtract(const Duration(days: 7)));
    });
  });
}
