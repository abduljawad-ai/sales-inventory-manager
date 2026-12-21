import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shopstock/core/formatters.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shopstock/core/models.dart';
import 'package:shopstock/core/theme.dart';
import 'package:shopstock/features/auth/auth_providers.dart';
import 'package:shopstock/features/dashboard/dashboard_providers.dart';
import 'package:shopstock/features/installments/emi_plan_card.dart';
import 'package:shopstock/features/installments/installment_providers.dart';
import 'package:shopstock/features/installments/installments_screen.dart';
import 'package:shopstock/features/installments/plan_detail_screen.dart';
import 'package:shopstock/features/sales/offline_sale_queue.dart';
import 'package:shopstock/features/sales/sales_providers.dart';
import 'package:shopstock/features/udhaar/udhaar_providers.dart';
import 'package:shopstock/features/udhaar/udhaar_screen.dart';
import 'package:shopstock/l10n/gen/app_localizations.dart';
import 'package:shopstock/shared/widgets/filter_pill.dart';
import 'package:shopstock/shared/widgets/v2_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

SupabaseClient _testClient() => SupabaseClient(
  'https://example.supabase.co',
  'test-anon-key',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);


class _FakeProfileNotifier extends AuthProfileNotifier {
  @override
  AppProfile? build() => const AppProfile(
    id: 'u1',
    fullName: 'Owner',
    role: UserRole.admin,
    active: true,
  );
}

class _FakeInstallmentsController extends InstallmentsListController {
  _FakeInstallmentsController(this.rows);

  final List<InstallmentPlanRow> rows;

  @override
  Future<List<InstallmentPlanRow>> build() async => rows;

  @override
  Future<void> refresh() async {}
}

class _FakeUdhaarController extends UdhaarCustomersController {
  _FakeUdhaarController(this.customers);

  final List<UdhaarCustomer> customers;

  @override
  Future<List<UdhaarCustomer>> build() async => customers;

  @override
  Future<void> refresh() async {}
}

class _FakeDashboardController extends DashboardController {
  @override
  Future<DashboardData> build() async => const DashboardData(
    summary: DashboardSummary(
      totalSales: 0,
      saleCount: 0,
      profit: 0,
      lowStockCount: 0,
      byPayment: [],
      byEmployee: [],
    ),
    feed: [],
  );

  @override
  Future<void> refresh() async {}
}

class _FakeUdhaarRepository extends UdhaarRepository {
  _FakeUdhaarRepository() : super(_testClient());

  String? paymentCustomerId;
  double? paymentAmount;
  String? paymentMethodId;
  String? editInstallmentId;
  String? editDueDate;
  double? editAmount;
  String? shiftPlanId;
  int? shiftDays;

  @override
  Future<String> recordCustomerPayment({
    required String clientRef,
    required String customerId,
    required double amount,
    required String paymentMethodId,
    String? note,
    String? paidDate,
  }) async {
    paymentCustomerId = customerId;
    paymentAmount = amount;
    this.paymentMethodId = paymentMethodId;
    return 'pay-1';
  }

  @override
  Future<void> editInstallment({
    required String installmentId,
    String? dueDate,
    double? amount,
  }) async {
    editInstallmentId = installmentId;
    editDueDate = dueDate;
    editAmount = amount;
  }

  @override
  Future<void> shiftInstallmentDates({
    required String planId,
    required int days,
  }) async {
    shiftPlanId = planId;
    shiftDays = days;
  }
}

Installment _inst(
  String planId,
  int seq,
  DateTime due,
  double amount, {
  double paid = 0,
  DateTime? paidDate,
}) => Installment(
  id: 'i$seq',
  planId: planId,
  seq: seq,
  dueDate: due,
  amount: amount,
  paidAmount: paid,
  paidDate: paidDate,
);

EmiPlan _makePlan({
  required String id,
  String customerId = 'c1',
  String saleId = 's1',
  double totalPrice = 10000,
  double downPayment = 0,
  String? downPaymentMethodName,
  double? financedAmount,
  int? months,
  String status = 'active',
  required List<Installment> installments,
  DateTime? createdAt,
}) => EmiPlan(
  id: id,
  saleId: saleId,
  customerId: customerId,
  totalPrice: totalPrice,
  downPayment: downPayment,
  downPaymentMethodName: downPaymentMethodName,
  financedAmount:
      financedAmount ?? installments.fold<double>(0, (sum, i) => sum + i.amount),
  months: months ?? installments.length,
  firstDueDate: installments.isEmpty
      ? DateTime.utc(2026, 1, 1)
      : installments.first.dueDate,
  status: status,
  createdAt: createdAt ?? DateTime.utc(2026, 1, 1),
  installments: installments,
);

List<InstallmentPlanRow> _sampleRows(DateTime today) {
  final aliPlan = _makePlan(
    id: 'pl1',
    customerId: 'c1',
    saleId: 's1',
    totalPrice: 12000,
    downPayment: 2000,
    financedAmount: 10000,
    months: 3,
    installments: [
      _inst('pl1', 1, today.subtract(const Duration(days: 5)), 3000),
      _inst('pl1', 2, today.add(const Duration(days: 2)), 2000),
      _inst('pl1', 3, today.add(const Duration(days: 30)), 5000),
    ],
  );
  final paidPlan = _makePlan(
    id: 'pl2',
    customerId: 'c2',
    saleId: 's2',
    totalPrice: 6000,
    financedAmount: 6000,
    months: 1,
    installments: [
      _inst(
        'pl2',
        1,
        today.subtract(const Duration(days: 10)),
        6000,
        paid: 6000,
        paidDate: today.subtract(const Duration(days: 10)),
      ),
    ],
    createdAt: DateTime.utc(2026, 1, 2),
  );
  final cancelledPlan = _makePlan(
    id: 'pl3',
    customerId: 'c3',
    saleId: 's3',
    totalPrice: 5000,
    financedAmount: 5000,
    months: 1,
    status: 'cancelled',
    installments: [_inst('pl3', 1, today.add(const Duration(days: 15)), 5000)],
    createdAt: DateTime.utc(2026, 1, 3),
  );
  final upcomingPlan = _makePlan(
    id: 'pl4',
    customerId: 'c4',
    saleId: 's4',
    totalPrice: 4000,
    financedAmount: 4000,
    months: 1,
    installments: [_inst('pl4', 1, today.add(const Duration(days: 20)), 4000)],
    createdAt: DateTime.utc(2026, 1, 4),
  );

  return [
    InstallmentPlanRow(
      plan: aliPlan,
      customerName: 'Ali Raza',
      customerCnic: '35202-1234567-1',
      customerPhone: '03001234567',
      lines: const [
        SaleLine(
          productName: 'Samsung A12',
          qty: 1,
          unitPrice: 12000,
          productId: 'p1',
          trackMode: 'unit',
          imei: '111111111111111',
          imei2: '222222222222222',
        ),
      ],
      customerBalance: 12000,
      customerInstallmentUnpaid: 10000,
    ),
    InstallmentPlanRow(
      plan: paidPlan,
      customerName: 'Bilal Khan',
      customerCnic: '3520212345672',
      customerPhone: '03001234568',
      lines: const [
        SaleLine(productName: 'Infinix Hot', qty: 1, unitPrice: 6000),
      ],
      customerBalance: 0,
      customerInstallmentUnpaid: 0,
    ),
    InstallmentPlanRow(
      plan: cancelledPlan,
      customerName: 'Sara Ahmed',
      customerCnic: '3520212345673',
      customerPhone: '03001234569',
      lines: const [
        SaleLine(productName: 'Tecno Spark', qty: 1, unitPrice: 5000),
      ],
      customerBalance: 0,
      customerInstallmentUnpaid: 0,
    ),
    InstallmentPlanRow(
      plan: upcomingPlan,
      customerName: 'Usman Tariq',
      customerCnic: '3520212345674',
      customerPhone: '03001234570',
      lines: const [
        SaleLine(productName: 'Redmi 13', qty: 1, unitPrice: 4000),
      ],
      customerBalance: 4000,
      customerInstallmentUnpaid: 4000,
    ),
  ];
}

Widget _wrap(
  Widget child, {
  List<Override> overrides = const [],
}) => ProviderScope(
  overrides: [
    authProfileProvider.overrideWith(_FakeProfileNotifier.new),
    outboxAfterSyncProvider.overrideWithValue(() async {}),
    ...overrides,
  ],
  child: MaterialApp(
    theme: ShopTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

Widget _wrapRouter(GoRouter router, {List<Override> overrides = const []}) =>
    ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: ShopTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );

void _desktopView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('installment filters and search use dates and normalized fields', () {
    final today = DateTime.utc(2026, 12, 21);
    final overdue = _makePlan(
      id: 'pl-overdue',
      installments: [
        _inst('pl-overdue', 1, today.subtract(const Duration(days: 2)), 3000),
        _inst('pl-overdue', 2, today.add(const Duration(days: 20)), 2000),
      ],
    );
    final upcoming = _makePlan(
      id: 'pl-upcoming',
      installments: [
        _inst('pl-upcoming', 1, today.add(const Duration(days: 5)), 2000),
      ],
    );
    final paid = _makePlan(
      id: 'pl-paid',
      installments: [
        _inst(
          'pl-paid',
          1,
          today.subtract(const Duration(days: 3)),
          2000,
          paid: 2000,
          paidDate: today.subtract(const Duration(days: 3)),
        ),
      ],
    );
    final cancelled = _makePlan(
      id: 'pl-cancelled',
      status: 'cancelled',
      installments: [_inst('pl-cancelled', 1, today.add(const Duration(days: 1)), 2000)],
    );

    expect(matchesInstallmentsFilter(overdue, InstallmentsFilter.overdue, today), isTrue);
    expect(matchesInstallmentsFilter(upcoming, InstallmentsFilter.overdue, today), isFalse);
    expect(matchesInstallmentsFilter(upcoming, InstallmentsFilter.active, today), isTrue);
    expect(matchesInstallmentsFilter(paid, InstallmentsFilter.active, today), isFalse);
    expect(matchesInstallmentsFilter(paid, InstallmentsFilter.paid, today), isTrue);
    expect(matchesInstallmentsFilter(cancelled, InstallmentsFilter.all, today), isTrue);
    expect(matchesInstallmentsFilter(cancelled, InstallmentsFilter.active, today), isFalse);

    final rows = [
      InstallmentPlanRow(
        plan: overdue,
        customerName: 'Ali Raza',
        customerCnic: '35202-1234567-1',
        customerPhone: '03001234567',
        lines: const [
          SaleLine(
            productName: 'Samsung A12',
            qty: 1,
            unitPrice: 5000,
            imei: '111111111111111',
            imei2: '222222222222222',
          ),
        ],
      ),
      InstallmentPlanRow(
        plan: upcoming,
        customerName: 'Bilal Khan',
        customerCnic: '3520212345672',
        customerPhone: '03009999999',
        lines: const [
          SaleLine(productName: 'Infinix Hot 30', qty: 1, unitPrice: 2000),
        ],
      ),
    ];

    expect(
      filterInstallmentRows(
        rows,
        filter: InstallmentsFilter.all,
        query: '3520212345671',
        today: today,
      ).single.plan.id,
      'pl-overdue',
    );
    expect(
      filterInstallmentRows(
        rows,
        filter: InstallmentsFilter.all,
        query: '222222222222222',
        today: today,
      ).single.plan.id,
      'pl-overdue',
    );
    expect(
      filterInstallmentRows(
        rows,
        filter: InstallmentsFilter.all,
        query: 'infinix',
        today: today,
      ).single.plan.id,
      'pl-upcoming',
    );
    expect(
      filterInstallmentRows(
        rows,
        filter: InstallmentsFilter.overdue,
        query: '',
        today: today,
      ).single.plan.id,
      'pl-overdue',
    );
    expect(
      filterInstallmentRows(
        rows,
        filter: InstallmentsFilter.all,
        query: 'nobody',
        today: today,
      ),
      isEmpty,
    );
  });

  test('plain udhaar provider subtracts unpaid installments and keeps reminders', () async {
    final container = ProviderContainer(
      overrides: [
        udhaarCustomersProvider.overrideWith(
          () => _FakeUdhaarController([
            const UdhaarCustomer(
              id: 'c1',
              name: 'Plain Ali',
              phone: '03001111111',
              balance: 5000,
            ),
            UdhaarCustomer(
              id: 'c2',
              name: 'Emi Bilal',
              balance: 9000,
              nextDueDate: DateTime.utc(2026, 12, 20),
              installmentUnpaid: 9000,
            ),
            UdhaarCustomer(
              id: 'c3',
              name: 'Mix Sana',
              phone: '03003333333',
              balance: 10000,
              nextReminderDate: DateTime.utc(2027, 1, 15),
              nextDueDate: DateTime.utc(2026, 12, 20),
              installmentUnpaid: 4000,
            ),
            const UdhaarCustomer(
              id: 'c4',
              name: 'Fully Paid',
              balance: 4000,
              installmentUnpaid: 4000,
            ),
          ]),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(udhaarCustomersProvider.future);
    final plain = container.read(plainUdhaarCustomersProvider).requireValue;

    expect(plain.map((c) => c.id).toList(), ['c3', 'c1']);
    final mix = plain.firstWhere((c) => c.id == 'c3');
    expect(mix.balance, 6000);
    expect(mix.effectiveDueDate, DateTime.utc(2027, 1, 15));
    expect(mix.hasInstallments, isTrue);
    expect(plain.firstWhere((c) => c.id == 'c1').hasInstallments, isFalse);
  });

  testWidgets('Installments page shows KPIs, filters, search, Open and Collect', (
    tester,
  ) async {
    _desktopView(tester);
    final today = shopToday();
    final rows = _sampleRows(today);

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              const Scaffold(body: InstallmentsScreen()),
        ),
        GoRoute(
          path: '/installments/:id',
          builder: (_, state) => Scaffold(
            body: Text('PLAN ${state.pathParameters['id']}'),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      _wrapRouter(
        router,
        overrides: [
          installmentsListProvider.overrideWith(
            () => _FakeInstallmentsController(rows),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // KPIs: 2 active plans (Ali + Usman), outstanding 14,000, due this week
    // 2,000 (Ali's second month), overdue 3,000.
    expect(find.text('Active plans'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Outstanding'), findsOneWidget);
    expect(find.text('Rs 14,000'), findsOneWidget);
    expect(find.text('Due this week'), findsOneWidget);
    expect(find.text('Rs 2,000'), findsOneWidget);
    expect(find.text('1 payment'), findsWidgets); // KPI footer + 1-month plan
    expect(find.text('Overdue'), findsNWidgets(3)); // filter + KPI + row chip
    expect(find.text('Rs 3,000'), findsOneWidget);
    expect(find.text('1 payment overdue'), findsOneWidget);

    // Default Active filter: Ali + Usman.
    expect(find.text('Collect'), findsNWidgets(2));
    expect(find.text('Open'), findsNWidgets(2));
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(find.text('Usman Tariq'), findsOneWidget);
    expect(find.text('Bilal Khan'), findsNothing);
    expect(find.text('Sara Ahmed'), findsNothing);
    expect(find.text('Samsung A12'), findsOneWidget);
    expect(find.text('Rs 10,000'), findsOneWidget);
    expect(find.text('Open'), findsNWidgets(2));

    // Paid-off filter.
    await tester.tap(find.widgetWithText(FilterPill, 'Paid off'));
    await tester.pumpAndSettle();
    expect(find.text('Bilal Khan'), findsOneWidget);
    expect(find.text('Ali Raza'), findsNothing);
    expect(find.text('Collect'), findsNothing);

    // Overdue filter.
    await tester.tap(find.widgetWithText(FilterPill, 'Overdue'));
    await tester.pumpAndSettle();
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(find.text('Usman Tariq'), findsNothing);

    // All filter includes cancelled plan with its status chip.
    await tester.tap(find.widgetWithText(FilterPill, 'All'));
    await tester.pumpAndSettle();
    expect(find.text('Bilal Khan'), findsOneWidget);
    expect(find.text('Sara Ahmed'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);

    // Search by normalized CNIC, IMEI2, and no match.
    final search = find.byType(TextField);
    await tester.enterText(search, '3520212345671');
    await tester.pumpAndSettle();
    expect(find.text('Ali Raza'), findsOneWidget);
    expect(find.text('Bilal Khan'), findsNothing);

    await tester.enterText(search, '222222222222222');
    await tester.pumpAndSettle();
    expect(find.text('Ali Raza'), findsOneWidget);

    await tester.enterText(search, 'no such customer');
    await tester.pumpAndSettle();
    expect(find.text('No payment plans match.'), findsOneWidget);

    await tester.enterText(search, '');
    await tester.pumpAndSettle();

    // Open navigates to plan detail.
    await tester.tap(find.text('Open').first);
    await tester.pumpAndSettle();
    expect(find.text('PLAN pl1'), findsOneWidget);
  });

  testWidgets('Installments page Collect opens shared sheet with combined balance', (
    tester,
  ) async {
    _desktopView(tester);
    final rows = _sampleRows(shopToday());
    final repo = _FakeUdhaarRepository();
    await tester.pumpWidget(
      _wrap(
        const InstallmentsScreen(),
        overrides: [
          installmentsListProvider.overrideWith(
            () => _FakeInstallmentsController(rows),
          ),
          udhaarRepositoryProvider.overrideWithValue(repo),
          paymentMethodsProvider.overrideWith(
            (ref) async => const [
              PaymentMethod(id: 'pm-cash', name: 'Cash', sortOrder: 1),
            ],
          ),
          udhaarCustomersProvider.overrideWith(
            () => _FakeUdhaarController(const []),
          ),
          dashboardControllerProvider.overrideWith(
            _FakeDashboardController.new,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Collect').first);
    await tester.pumpAndSettle();

    expect(find.text('Customer paid'), findsOneWidget);
    expect(find.text('Ali Raza · Owes Rs 12,000'), findsOneWidget);
    expect(
      find.text(
        'Payments go to the oldest unpaid month first, then plain udhaar.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Record payment'));
    await tester.pumpAndSettle();

    expect(repo.paymentCustomerId, 'c1');
    expect(repo.paymentAmount, 12000);
    expect(repo.paymentMethodId, 'pm-cash');
    expect(find.text('Payment recorded.'), findsOneWidget);
  });

  testWidgets('Payment plan detail renders items, schedule, links and payments', (
    tester,
  ) async {
    _desktopView(tester);
    final today = shopToday();
    final plan = _makePlan(
      id: 'pl1',
      customerId: 'c1',
      saleId: 's1',
      totalPrice: 12000,
      downPayment: 2000,
      downPaymentMethodName: 'Cash',
      financedAmount: 10000,
      months: 4,
      installments: [
        _inst(
          'pl1',
          1,
          today.subtract(const Duration(days: 2)),
          2500,
          paid: 2500,
          paidDate: today.subtract(const Duration(days: 3)),
        ),
        _inst('pl1', 2, today.add(const Duration(days: 5)), 2500),
        _inst('pl1', 3, today.add(const Duration(days: 35)), 2500),
        _inst('pl1', 4, today.add(const Duration(days: 65)), 2500),
      ],
      createdAt: DateTime.utc(2026, 1, 1),
    );
    final detail = InstallmentPlanDetail(
      plan: plan,
      customerName: 'Ahmed Raza',
      customerCnic: '3520212345671',
      customerPhone: '03001234567',
      saleLines: const [
        SaleLine(
          productName: 'iPhone 15',
          qty: 1,
          unitPrice: 12000,
          productId: 'p1',
          trackMode: 'unit',
          imei: '999999999999999',
          imei2: '888888888888888',
        ),
      ],
      customerBalance: 9000,
      customerInstallmentUnpaid: 7500,
      payments: [
        InstallmentPaymentHistoryRow(
          installmentId: 'i1',
          installmentSeq: 1,
          amount: 2500,
          createdAt: DateTime.utc(2026, 1, 2, 10),
          paidDate: today.subtract(const Duration(days: 3)),
          methodName: 'Cash',
          note: 'First month',
        ),
      ],
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) =>
              const PlanDetailScreen(planId: 'pl1'),
        ),
        GoRoute(
          path: '/customers/:id',
          builder: (_, state) => Scaffold(
            body: Text('CUSTOMER ${state.pathParameters['id']}'),
          ),
        ),
        GoRoute(
          path: '/sales/:id',
          builder: (_, state) => Scaffold(
            body: Text('SALE ${state.pathParameters['id']}'),
          ),
        ),
        GoRoute(
          path: '/phones/:id',
          builder: (_, state) => Scaffold(
            body: Text('PHONE ${state.pathParameters['id']}'),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      _wrapRouter(
        router,
        overrides: [
          installmentPlanDetailProvider('pl1').overrideWith(
            (ref) async => detail,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payment plan'), findsOneWidget);
    expect(find.text('Ahmed Raza'), findsOneWidget);
    expect(find.text('3520212345671 · 03001234567'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Advance Rs 2,000'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Rs 10,000'), findsOneWidget);
    expect(find.text('4 payments'), findsOneWidget);
    expect(find.text('Paid Rs 2,500 of Rs 10,000'), findsOneWidget);
    expect(find.text('Remaining: Rs 7,500'), findsOneWidget);
    expect(find.byType(EmiPlanCard), findsOneWidget);

    expect(find.text('iPhone 15'), findsOneWidget);
    expect(find.text('999999999999999 · 888888888888888'), findsOneWidget);
    expect(find.text('Phone history'), findsOneWidget);

    expect(find.text('Payment 1'), findsOneWidget);
    expect(find.text('Payment 4'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('Unpaid'), findsNWidgets(3));

    expect(find.text('Cash · Payment 1'), findsOneWidget);
    expect(find.text('First month'), findsOneWidget);
    expect(find.text('Customer profile'), findsOneWidget);
    expect(find.text('View sale'), findsOneWidget);

    // Record payment opens the shared sheet with combined balance + mix note.
    await tester.tap(find.widgetWithText(V2Button, 'Record payment'));
    await tester.pumpAndSettle();
    expect(find.text('Customer paid'), findsOneWidget);
    expect(find.text('Ahmed Raza · Owes Rs 9,000'), findsOneWidget);
    expect(
      find.text(
        'Payments go to the oldest unpaid month first, then plain udhaar.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // Links navigate to customer, sale and phone history.
    await tester.tap(find.text('View sale'));
    await tester.pumpAndSettle();
    expect(find.text('SALE s1'), findsOneWidget);
    router.go('/');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Customer profile'));
    await tester.pumpAndSettle();
    expect(find.text('CUSTOMER c1'), findsOneWidget);
    router.go('/');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Phone history'));
    await tester.pumpAndSettle();
    expect(find.text('PHONE p1'), findsOneWidget);
  });

  testWidgets('Payment plan edit rebalances preview, validates and pushes dates', (
    tester,
  ) async {
    _desktopView(tester);
    final today = shopToday();
    final plan = _makePlan(
      id: 'pl1',
      customerId: 'c1',
      saleId: 's1',
      totalPrice: 10000,
      financedAmount: 10000,
      months: 4,
      installments: [
        _inst(
          'pl1',
          1,
          today.subtract(const Duration(days: 30)),
          2500,
          paid: 2500,
          paidDate: today.subtract(const Duration(days: 32)),
        ),
        _inst('pl1', 2, today.add(const Duration(days: 5)), 2500),
        _inst('pl1', 3, today.add(const Duration(days: 35)), 2500),
        _inst('pl1', 4, today.add(const Duration(days: 65)), 2500),
      ],
    );
    final detail = InstallmentPlanDetail(
      plan: plan,
      customerName: 'Ahmed Raza',
      customerBalance: 7500,
      customerInstallmentUnpaid: 7500,
    );
    final repo = _FakeUdhaarRepository();
    await tester.pumpWidget(
      _wrap(
        const PlanDetailScreen(planId: 'pl1'),
        overrides: [
          installmentPlanDetailProvider('pl1').overrideWith(
            (ref) async => detail,
          ),
          udhaarRepositoryProvider.overrideWithValue(repo),
          installmentsListProvider.overrideWith(
            () => _FakeInstallmentsController(const []),
          ),
          udhaarCustomersProvider.overrideWith(
            () => _FakeUdhaarController(const []),
          ),
          dashboardControllerProvider.overrideWith(
            _FakeDashboardController.new,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // Paid month has no edit action; three unpaid months do.
    expect(find.byTooltip('Edit payment'), findsNWidgets(3));

    await tester.tap(find.byTooltip('Edit payment').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit payment'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '4000');
    await tester.pumpAndSettle();
    expect(find.text('Payment 2 · Rs 4,000'), findsOneWidget);
    expect(find.text('Payment 3 · Rs 1,750'), findsOneWidget);
    expect(find.text('Payment 4 · Rs 1,750'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Save payment'));
    await tester.pumpAndSettle();

    expect(repo.editInstallmentId, 'i2');
    expect(repo.editAmount, 4000);
    expect(repo.editDueDate, isNull);
    expect(find.text('Payment updated.'), findsOneWidget);
    // Let the first SnackBar expire so the next one is not queued behind it.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Too-high amount is blocked with a plain reason.
    await tester.tap(find.byTooltip('Edit payment').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '9000');
    await tester.pumpAndSettle();
    expect(
      find.text('That amount is too high for this plan.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save payment'));
    await tester.pumpAndSettle();
    expect(repo.editAmount, 4000);
    expect(find.text('Edit payment'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();

    // Move all unpaid dates.
    await tester.tap(find.widgetWithText(V2Button, 'Move all unpaid dates'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '30');
    await tester.tap(find.widgetWithText(FilledButton, 'Move dates'));
    await tester.pumpAndSettle();

    expect(repo.shiftPlanId, 'pl1');
    expect(repo.shiftDays, 30);
    expect(find.text('Payment dates moved.'), findsOneWidget);
  });

  testWidgets('Udhaar page hides installment-only customers and uses plain balances', (
    tester,
  ) async {
    _desktopView(tester);
    final today = shopToday();
    final repo = _FakeUdhaarRepository();
    final customers = [
      UdhaarCustomer(
        id: 'c1',
        name: 'Plain Ali',
        phone: '03001111111',
        balance: 5000,
        nextReminderDate: today.subtract(const Duration(days: 3)),
      ),
      UdhaarCustomer(
        id: 'c2',
        name: 'Emi Bilal',
        phone: '03002222222',
        balance: 9000,
        nextDueDate: today.subtract(const Duration(days: 5)),
        installmentUnpaid: 9000,
      ),
      UdhaarCustomer(
        id: 'c3',
        name: 'Mix Sana',
        phone: '03003333333',
        balance: 10000,
        nextReminderDate: today.add(const Duration(days: 2)),
        nextDueDate: today.subtract(const Duration(days: 1)),
        installmentUnpaid: 4000,
      ),
    ];
    await tester.pumpWidget(
      _wrap(
        const UdhaarScreen(),
        overrides: [
          udhaarCustomersProvider.overrideWith(
            () => _FakeUdhaarController(customers),
          ),
          recentRepaymentsProvider.overrideWith((ref) async => []),
          udhaarRepositoryProvider.overrideWithValue(repo),
          paymentMethodsProvider.overrideWith(
            (ref) async => const [
              PaymentMethod(id: 'pm-cash', name: 'Cash', sortOrder: 1),
            ],
          ),
          dashboardControllerProvider.overrideWith(
            _FakeDashboardController.new,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Plain Ali'), findsOneWidget);
    expect(find.text('Mix Sana'), findsOneWidget);
    expect(find.text('Emi Bilal'), findsNothing);

    // Plain balances only: 5,000 + 6,000 = 11,000. Mixed row shows Rs 6,000.
    expect(find.text('Rs 11,000'), findsOneWidget);
    expect(find.text('Rs 5,000'), findsAtLeastNWidgets(1));
    expect(find.text('Rs 6,000'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Rs 10,000'), findsNothing);

    expect(
      find.text('Monthly payment plans are shown in Installments.'),
      findsOneWidget,
    );
    expect(find.text('Open Installments'), findsOneWidget);

    // Mixed customer row shows its plain reminder date (today+2), not the
    // installment due date (overdue); Plain Ali is 3 days overdue.
    expect(find.text('3 days overdue'), findsOneWidget);

    await tester.tap(find.text('Collect'));
    await tester.pumpAndSettle();
    expect(find.text('Mix Sana · Owes Rs 10,000'), findsOneWidget);
    expect(
      find.text(
        'This customer also has a monthly payment plan. Payments go to the oldest unpaid month first.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Record payment'));
    await tester.pumpAndSettle();
    expect(repo.paymentCustomerId, 'c3');
    expect(repo.paymentAmount, 10000);
    expect(find.text('Payment recorded.'), findsOneWidget);
  });
}
