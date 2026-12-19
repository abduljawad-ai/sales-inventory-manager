import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/formatters.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/features/customers/customer_picker_dialog.dart';
import 'package:shopstock/features/sales/offline_sale_queue.dart';
import 'package:shopstock/features/sales/sale_rules.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('customer choice and sale customer rules', () {
    test('sale customer kind handles saved, typed and unknown', () {
      expect(
        saleCustomerKind(customerId: 'c1', customerName: 'Ali'),
        SaleCustomerKind.saved,
      );
      expect(
        saleCustomerKind(customerName: 'Walk-in friend'),
        SaleCustomerKind.freeText,
      );
      expect(saleCustomerKind(customerName: '  '), SaleCustomerKind.unknown);
      expect(saleCustomerKind(), SaleCustomerKind.unknown);
    });

    test('sale customer display name falls back to Unknown customer', () {
      expect(
        saleCustomerName(
          customerName: null,
          unknownLabel: l10n.unknownCustomerLabel,
        ),
        'Unknown customer',
      );
      expect(
        saleCustomerName(
          customerName: '  ',
          unknownLabel: l10n.unknownCustomerLabel,
        ),
        'Unknown customer',
      );
      expect(
        saleCustomerName(
          customerName: ' Ali ',
          unknownLabel: l10n.unknownCustomerLabel,
        ),
        'Ali',
      );
    });

    test('customer choice constructors keep id, name and phone', () {
      final saved = CustomerChoice.saved(
        const CustomerPickerItem(id: 'c1', name: 'Ali', phone: '03001234567'),
      );
      expect(saved.isSaved, isTrue);
      expect(saved.isUnknown, isFalse);
      expect(saved.customerId, 'c1');
      expect(saved.customerName, 'Ali');
      expect(saved.customerPhone, '03001234567');

      final typed = CustomerChoice.freeText('Bilal');
      expect(typed.isSaved, isFalse);
      expect(typed.isUnknown, isFalse);
      expect(typed.customerId, isNull);
      expect(typed.customerName, 'Bilal');

      final unknown = CustomerChoice.unknown();
      expect(unknown.isSaved, isFalse);
      expect(unknown.isUnknown, isTrue);
      expect(unknown.customerId, isNull);
      expect(unknown.customerName, isNull);
    });

    test('employee can edit own non-credit sale only; admin can edit any', () {
      bool can({
        required bool isAdmin,
        String? userId = 'u1',
        String? soldBy = 'u1',
        bool credit = false,
        bool voided = false,
      }) => canEditSaleCustomer(
        isAdmin: isAdmin,
        currentUserId: userId,
        soldById: soldBy,
        onCredit: credit,
        voided: voided,
      );

      expect(can(isAdmin: true), isTrue);
      expect(can(isAdmin: true, credit: true), isTrue);
      expect(can(isAdmin: true, soldBy: 'u2'), isTrue);
      expect(can(isAdmin: false), isTrue);
      expect(can(isAdmin: false, soldBy: 'u2'), isFalse);
      expect(can(isAdmin: false, credit: true), isFalse);
      expect(can(isAdmin: true, voided: true), isFalse);
      expect(can(isAdmin: false, voided: true), isFalse);
      expect(can(isAdmin: false, userId: null), isFalse);
    });

    test('customer search covers name, phone, CNIC, address and email', () {
      final created = DateTime.utc(2026, 1, 1);
      CustomerRecord rec({
        required String id,
        required String name,
        String? phone,
        String? cnic,
        String? address,
        String? email,
      }) => CustomerRecord(
        id: id,
        name: name,
        phone: phone,
        cnic: cnic,
        address: address,
        email: email,
        createdAt: created,
        updatedAt: created,
      );
      final all = [
        rec(
          id: '1',
          name: 'Ali Raza',
          phone: '03001234567',
          cnic: '35202-1234567-1',
          address: 'Model Town Lahore',
          email: 'ali@example.com',
        ),
        rec(id: '2', name: 'Bilal', phone: '03219999999'),
      ];
      expect(filterCustomers(all, '').length, 2);
      expect(filterCustomers(all, 'ali').single.id, '1');
      expect(filterCustomers(all, '0321').single.id, '2');
      expect(filterCustomers(all, '35202').single.id, '1');
      expect(filterCustomers(all, 'lahore').single.id, '1');
      expect(filterCustomers(all, 'example.com').single.id, '1');
      expect(filterCustomers(all, 'nobody'), isEmpty);
    });

    test('picker search matches only name or phone', () {
      const all = [
        CustomerPickerItem(id: '1', name: 'Ali', phone: '03001234567'),
        CustomerPickerItem(id: '2', name: 'Bilal', phone: '03211112222'),
        CustomerPickerItem(id: '3', name: 'Sara'),
      ];
      expect(filterCustomerPicker(all, '').length, 3);
      expect(filterCustomerPicker(all, 'sara').single.id, '3');
      expect(filterCustomerPicker(all, '0321').single.id, '2');
      expect(filterCustomerPicker(all, 'zzz'), isEmpty);
    });
  });

  group('EMI preview', () {
    test('splits financed amount and adjusts rounding on last payment', () {
      final preview = buildEmiPreview(
        total: 10000,
        downPayment: 2000,
        months: 6,
        firstDueDate: DateTime.utc(2026, 1, 31),
      );
      expect(preview.financed, 8000);
      expect(preview.monthly, 1333.33);
      expect(preview.items.length, 6);
      expect(preview.items.first.seq, 1);
      expect(preview.items.first.amount, 1333.33);
      expect(preview.items.last.amount, closeTo(1333.35, 0.001));
      expect(preview.lastAmount, closeTo(1333.35, 0.001));
      final sum = preview.items.fold<double>(0, (s, i) => s + i.amount);
      expect(sum, closeTo(8000, 0.001));
      expect(preview.items[0].dueDate, DateTime.utc(2026, 1, 31));
      expect(preview.items[1].dueDate, DateTime.utc(2026, 2, 28));
      expect(preview.items[2].dueDate, DateTime.utc(2026, 3, 31));
    });

    test('no schedule when months or financed amount is non-positive', () {
      final zeroMonths = buildEmiPreview(
        total: 5000,
        downPayment: 0,
        months: 0,
        firstDueDate: DateTime.utc(2026, 2, 1),
      );
      expect(zeroMonths.items, isEmpty);
      expect(zeroMonths.monthly, 0);

      final paidOff = buildEmiPreview(
        total: 5000,
        downPayment: 5000,
        months: 6,
        firstDueDate: DateTime.utc(2026, 2, 1),
      );
      expect(paidOff.items, isEmpty);
      expect(paidOff.financed, 0);
    });
  });

  group('udhaar due filters and sorting', () {
    final today = DateTime.utc(2026, 12, 19);
    final customers = [
      const UdhaarCustomer(id: '1', name: 'Overdue', balance: 100)
          .copyWith(nextDueDate: DateTime.utc(2026, 12, 18)),
      const UdhaarCustomer(id: '2', name: 'Today', balance: 200)
          .copyWith(nextDueDate: DateTime.utc(2026, 12, 19)),
      const UdhaarCustomer(id: '3', name: 'Soon', balance: 300)
          .copyWith(nextDueDate: DateTime.utc(2026, 12, 25)),
      const UdhaarCustomer(id: '4', name: 'NoDate', balance: 400),
    ];

    test('filters match overdue, today, upcoming and no date', () {
      List<String> ids(UdhaarDueFilter f) => customers
          .where((c) => matchesUdhaarDueFilter(c, f, today))
          .map((c) => c.id)
          .toList();
      expect(ids(UdhaarDueFilter.all), ['1', '2', '3', '4']);
      expect(ids(UdhaarDueFilter.overdue), ['1']);
      expect(ids(UdhaarDueFilter.dueToday), ['2']);
      expect(ids(UdhaarDueFilter.upcoming), ['3']);
      expect(ids(UdhaarDueFilter.noDate), ['4']);
    });

    test('sort puts earliest due first and no-date last', () {
      final sorted = sortUdhaarByDue(customers);
      expect(sorted.map((c) => c.id).toList(), ['1', '2', '3', '4']);
    });

    test('classify due gives urgency labels', () {
      expect(classifyDue(null, today), DueUrgency.none);
      expect(
        classifyDue(DateTime.utc(2026, 12, 18), today),
        DueUrgency.overdue,
      );
      expect(classifyDue(DateTime.utc(2026, 12, 19), today), DueUrgency.today);
      expect(
        classifyDue(DateTime.utc(2026, 12, 20), today),
        DueUrgency.tomorrow,
      );
      expect(
        classifyDue(DateTime.utc(2026, 12, 21), today),
        DueUrgency.upcoming,
      );
    });
  });

  group('installments and EMI plan', () {
    test('paid timing flags early, on time and late payments', () {
      Installment inst(DateTime due, {double amount = 1000, double paid = 0, DateTime? paidDate}) =>
          Installment(
            id: 'i1',
            planId: 'p1',
            seq: 1,
            dueDate: due,
            amount: amount,
            paidAmount: paid,
            paidDate: paidDate,
          );
      final due = DateTime.utc(2026, 3, 10);
      final early = inst(due, paid: 1000, paidDate: DateTime.utc(2026, 3, 8));
      expect(early.isPaid, isTrue);
      expect(early.paidTiming, InstallmentPaidTiming.early);
      expect(early.paidDayDifference, -2);

      final onTime = inst(due, paid: 1000, paidDate: due);
      expect(onTime.paidTiming, InstallmentPaidTiming.onTime);
      expect(onTime.paidDayDifference, 0);

      final late = inst(due, paid: 1000, paidDate: DateTime.utc(2026, 3, 13));
      expect(late.paidTiming, InstallmentPaidTiming.late);
      expect(late.paidDayDifference, 3);

      final partly = inst(due, paid: 400);
      expect(partly.isPaid, isFalse);
      expect(partly.isPartlyPaid, isTrue);
      expect(partly.isUnpaid, isFalse);
      expect(partly.remainingAmount, 600);
      expect(partly.paidTiming, isNull);

      final unpaid = inst(due);
      expect(unpaid.isUnpaid, isTrue);
      expect(unpaid.paidTiming, isNull);
    });

    test('unpaid due status compares with today', () {
      final inst = Installment(
        id: 'i1',
        planId: 'p1',
        seq: 1,
        dueDate: DateTime.utc(2026, 12, 19),
        amount: 1000,
      );
      expect(inst.timingOn(DateTime.utc(2026, 12, 20)), InstallmentTiming.overdue);
      expect(inst.timingOn(DateTime.utc(2026, 12, 19)), InstallmentTiming.dueToday);
      expect(inst.timingOn(DateTime.utc(2026, 12, 18)), InstallmentTiming.upcoming);
    });

    test('plan parses schedule, remaining balance and next unpaid', () {
      final plan = EmiPlan.fromMap({
        'id': 'p1',
        'sale_id': 's1',
        'customer_id': 'c1',
        'total_price': 12000,
        'down_payment': 2000,
        'down_payment_method_id': 'pm1',
        'financed_amount': 10000,
        'months': 2,
        'first_due_date': '2026-02-01',
        'status': 'active',
        'created_at': '2026-01-15T10:00:00Z',
        'installments': [
          {
            'id': 'i2',
            'plan_id': 'p1',
            'seq': 2,
            'due_date': '2026-03-01',
            'amount': 5000,
            'paid_amount': 0,
            'paid_date': null,
          },
          {
            'id': 'i1',
            'plan_id': 'p1',
            'seq': 1,
            'due_date': '2026-02-01',
            'amount': 5000,
            'paid_amount': 5000,
            'paid_date': '2026-02-01',
          },
        ],
      }, downPaymentMethodName: 'Cash');

      expect(plan.isActive, isTrue);
      expect(plan.downPaymentMethodName, 'Cash');
      expect(plan.installments.map((i) => i.seq).toList(), [1, 2]);
      expect(plan.paidTowardPlan, 5000);
      expect(plan.totalReceived, 7000);
      expect(plan.remainingBalance, 5000);
      expect(plan.isFullyPaid, isFalse);
      expect(plan.nextUnpaid?.id, 'i2');

      final cancelled = EmiPlan.fromMap({
        'id': 'p2',
        'sale_id': 's2',
        'customer_id': 'c1',
        'total_price': 1000,
        'down_payment': 0,
        'financed_amount': 1000,
        'months': 1,
        'first_due_date': '2026-02-01',
        'status': 'cancelled',
        'created_at': '2026-01-15T10:00:00Z',
        'installments': const [],
      });
      expect(cancelled.isCancelled, isTrue);
      expect(cancelled.isFullyPaid, isFalse);
    });
  });

  group('V2 model parsing', () {
    test('customer record parses optional fields and reminder date', () {
      final record = CustomerRecord.fromMap({
        'id': 'c1',
        'name': 'Ali',
        'cnic': '35202-1234567-1',
        'phone': '03001234567',
        'address': 'Lahore',
        'email': 'ali@example.com',
        'notes': 'Friend',
        'opening_balance': 500,
        'balance': 1200,
        'next_reminder_date': '2026-12-25',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-02T00:00:00Z',
      });
      expect(record.name, 'Ali');
      expect(record.cnic, '35202-1234567-1');
      expect(record.balance, 1200);
      expect(record.openingBalance, 500);
      expect(record.nextReminderDate, DateTime.utc(2026, 12, 25));
    });

    test('reminder log and credit ledger entry parse', () {
      final log = ReminderLogEntry.fromMap({
        'id': 7,
        'sale_id': 's1',
        'created_at': '2026-12-19T10:00:00Z',
        'old_date': '2026-12-20',
        'old_note': 'Before',
        'new_date': '2026-12-27',
        'note': 'Asked for more time',
      });
      expect(log.id, 7);
      expect(log.oldDate, DateTime.utc(2026, 12, 20));
      expect(log.newDate, DateTime.utc(2026, 12, 27));
      expect(log.note, 'Asked for more time');

      final entry = CustomerLedgerEntry(
        id: 's1',
        createdAt: DateTime.utc(2026, 12, 19),
        isPayment: false,
        amount: 1000,
        paymentMethodName: 'Udhaar (pay later)',
      );
      expect(entry.isPayment, isFalse);
    });

    test('phone history event profit only when cost is visible', () {
      final sale = PhoneHistoryEvent(
        id: 'e1',
        kind: PhoneEventKind.sale,
        date: DateTime.utc(2026, 12, 19),
        amount: 20000,
        unitCost: 15000,
        qty: 1,
        saleId: 's1',
      );
      expect(sale.isSale, isTrue);
      expect(sale.isPurchase, isFalse);
      expect(sale.profit, 5000);

      final purchase = PhoneHistoryEvent(
        id: 'e2',
        kind: PhoneEventKind.purchase,
        date: DateTime.utc(2026, 12, 10),
        amount: 15000,
        purchaseKind: 'buyback',
      );
      expect(purchase.isPurchase, isTrue);
      expect(purchase.profit, isNull);
      expect(purchase.purchaseKind, 'buyback');
    });

    test('queued sale keeps all V2 fields on round trip', () {
      final queued = QueuedSale(
        clientRef: 'ref-1',
        paymentMethodId: 'pm-udhaar',
        paymentMethodName: 'Udhaar (pay later)',
        items: const [
          QueuedSaleItem(
            productId: 'p1',
            productName: 'Samsung A52 (used)',
            qty: 1,
            unitPrice: 40000,
          ),
        ],
        createdAt: DateTime.utc(2026, 12, 19, 10),
        onCredit: true,
        customerId: 'c1',
        customerName: 'Ali',
        customerPhone: '03001234567',
        note: 'EMI sale',
        nextReminderDate: '2026-12-25',
        reminderNote: 'Call after 5pm',
        downPayment: 10000,
        downPaymentMethodId: 'pm-cash',
        emiMonths: 4,
        emiFirstDue: '2027-01-10',
      );
      final copy = QueuedSale.fromMap(queued.toMap());
      expect(copy.customerId, 'c1');
      expect(copy.customerName, 'Ali');
      expect(copy.nextReminderDate, '2026-12-25');
      expect(copy.reminderNote, 'Call after 5pm');
      expect(copy.downPayment, 10000);
      expect(copy.downPaymentMethodId, 'pm-cash');
      expect(copy.emiMonths, 4);
      expect(copy.emiFirstDue, '2027-01-10');
      expect(copy.onCredit, isTrue);
    });

    test('date helpers format and compare date-only values', () {
      final d = DateTime.utc(2026, 12, 19);
      expect(isoDateOnly(d), '2026-12-19');
      expect(parseDateOnly('2026-12-19'), d);
      expect(daysBetweenDateOnly(DateTime.utc(2026, 12, 21), d), 2);
      expect(formatDateOnly(d), '19 Dec 2026');
      expect(addMonthsClamped(DateTime.utc(2026, 1, 31), 1), DateTime.utc(2026, 2, 28));
    });
  });
}
