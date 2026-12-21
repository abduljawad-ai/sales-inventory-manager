import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/customers/customer_providers.dart';
import '../features/dashboard/dashboard_providers.dart';
import '../features/installments/installment_providers.dart';
import '../features/inventory/inventory_providers.dart';
import '../features/inventory/stock_lookup_providers.dart';
import '../features/phones/phone_providers.dart';
import '../features/reports/reports_providers.dart';
import '../features/sales/offline_sale_queue.dart';
import '../features/sales/sales_providers.dart';
import '../features/udhaar/udhaar_providers.dart';
import 'models.dart';

/// Fetches the screens' main lists while online so a later cold start offline
/// has something to show. Errors are ignored: warm-up never blocks the app.
Future<void> warmOfflineCache(WidgetRef ref, AppProfile profile) async {
  Future<T?> safe<T>(Future<T> Function() load) async {
    try {
      return await load();
    } catch (_) {
      return null;
    }
  }

  if (profile.isAdmin) {
    await safe(() => ref.read(dashboardControllerProvider.future));
    final stock = await safe(
      () => ref.read(stockControllerProvider.future),
    );
    await safe(() => ref.read(categoriesProvider.future));
    await safe(() => ref.read(paymentMethodsProvider.future));
    await safe(() => ref.read(mySalesControllerProvider.future));
    await safe(() => ref.read(adminCustomersProvider.future));
    await safe(() => ref.read(udhaarCustomersProvider.future));
    final plans = await safe(
      () => ref.read(installmentsListProvider.future),
    );
    await safe(() => ref.read(reportsControllerProvider.future));

    // Detail snapshots for the rows currently in the lists (capped).
    if (stock != null) {
      var phones = 0;
      var other = 0;
      for (final p in stock) {
        if (p.trackMode == TrackMode.unit && phones < 20) {
          phones++;
          await safe(() => ref.read(productDetailProvider(p.id).future));
          await safe(() => ref.read(phoneHistoryProvider(p.id).future));
        } else if (p.trackMode != TrackMode.unit && other < 20) {
          other++;
          await safe(() => ref.read(productDetailProvider(p.id).future));
        }
      }
    }
    if (plans != null) {
      for (final row in plans.take(20)) {
        await safe(
          () => ref.read(installmentPlanDetailProvider(row.plan.id).future),
        );
      }
    }
  } else {
    await safe(() => ref.read(employeeStockProvider.future));
    await safe(() => ref.read(paymentMethodsProvider.future));
    await safe(() => ref.read(customerPickerProvider.future));
    await safe(() => ref.read(mySalesControllerProvider.future));
  }

  // Pending outbox is local state; touching it starts auto-sync triggers.
  await safe(() => ref.read(offlineOutboxProvider.future));
}
