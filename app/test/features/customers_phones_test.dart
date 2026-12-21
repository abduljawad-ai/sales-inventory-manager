import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/customers/customer_form_dialog.dart';
import 'package:shopstock/features/customers/customer_profile_screen.dart';
import 'package:shopstock/features/customers/customer_providers.dart';
import 'package:shopstock/features/installments/emi_plan_card.dart';
import 'package:shopstock/features/sales/sale_rules.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeCustomerRepository extends CustomerRepository {
  _FakeCustomerRepository() : super(_testClient());

  Map<String, dynamic>? captured;

  @override
  Future<String> adminCreateCustomer(Map<String, dynamic> fields) async {
    captured = fields;
    return 'c-new';
  }
}

SupabaseClient _testClient() => SupabaseClient(
  'https://example.supabase.co',
  'test-anon-key',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

Widget _wrap(Widget child, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        theme: ShopTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

void main() {
  test('customer and picker search match normalized CNIC', () {
    final created = DateTime.utc(2026, 1, 1);
    final all = [
      CustomerRecord(
        id: '1',
        name: 'Ali Raza',
        cnic: '35202-1234567-1',
        createdAt: created,
        updatedAt: created,
      ),
      CustomerRecord(
        id: '2',
        name: 'Bilal',
        cnic: '3520212345672',
        createdAt: created,
        updatedAt: created,
      ),
    ];
    expect(filterCustomers(all, '3520212345671').single.id, '1');
    expect(filterCustomers(all, '35202-1234567-2').single.id, '2');

    const picker = [
      CustomerPickerItem(
        id: '1',
        name: 'Ali Raza',
        phone: '03001234567',
        cnic: '35202-1234567-1',
      ),
      CustomerPickerItem(id: '2', name: 'Bilal'),
    ];
    expect(filterCustomerPicker(picker, '3520212345671').single.id, '1');
    expect(filterCustomerPicker(picker, '0300').single.id, '1');
    expect(filterCustomerPicker(picker, '999'), isEmpty);
  });

  testWidgets('customer form normalizes CNIC before saving', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final repo = _FakeCustomerRepository();
    await tester.pumpWidget(
      _wrap(
        Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showCustomerFormDialog(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        overrides: [customerRepositoryProvider.overrideWithValue(repo)],
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Ali Raza');
    await tester.enterText(find.byType(TextField).at(1), ' 35202-1234-567-1 ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repo.captured?['name'], 'Ali Raza');
    expect(repo.captured?['cnic'], '3520212345671');
  });

  testWidgets('customer profile shows bought/sold phone IMEIs and links', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final created = DateTime.utc(2026, 1, 1);
    final data = CustomerProfileData(
      customer: CustomerRecord(
        id: 'c1',
        name: 'Ali Raza',
        cnic: '3520212345671',
        createdAt: created,
        updatedAt: created,
      ),
      sales: const [],
      payments: const [],
      plans: [
        EmiPlan(
          id: 'pl1',
          saleId: 's1',
          customerId: 'c1',
          totalPrice: 20000,
          downPayment: 2000,
          financedAmount: 18000,
          months: 3,
          firstDueDate: DateTime.utc(2026, 2, 15),
          status: 'active',
          createdAt: DateTime.utc(2026, 1, 15),
          installments: [
            Installment(
              id: 'i1',
              planId: 'pl1',
              seq: 1,
              dueDate: DateTime.utc(2026, 2, 15),
              amount: 6000,
            ),
            Installment(
              id: 'i2',
              planId: 'pl1',
              seq: 2,
              dueDate: DateTime.utc(2026, 3, 15),
              amount: 6000,
            ),
            Installment(
              id: 'i3',
              planId: 'pl1',
              seq: 3,
              dueDate: DateTime.utc(2026, 4, 15),
              amount: 6000,
            ),
          ],
        ),
      ],
      phonesBought: [
        CustomerPhoneEvent(
          productId: 'p1',
          productName: 'Samsung A12',
          imei: '111111',
          imei2: '222222',
          date: DateTime.utc(2026, 1, 2),
          amount: 18000,
        ),
      ],
      phonesSold: [
        CustomerPhoneEvent(
          productId: 'p2',
          productName: 'iPhone 13',
          imei: '333333',
          date: DateTime.utc(2026, 1, 3),
          amount: 90000,
          saleId: 's1',
        ),
      ],
    );

    await tester.pumpWidget(
      _wrap(
        const CustomerProfileScreen(customerId: 'c1'),
        overrides: [
          customerProfileProvider('c1').overrideWith((ref) async => data),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Samsung A12'), findsOneWidget);
    expect(find.text('111111 · 222222'), findsOneWidget);
    expect(find.text('iPhone 13'), findsOneWidget);
    expect(find.text('333333'), findsOneWidget);
    expect(find.byTooltip('View phone history'), findsNWidgets(2));
    expect(find.byTooltip('View sale'), findsOneWidget);
    expect(find.byType(EmiPlanCard), findsOneWidget);
    expect(find.text('Payment 1'), findsOneWidget);
    expect(find.text('Payment 3'), findsOneWidget);
  });
}
