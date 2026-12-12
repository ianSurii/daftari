import 'package:get/get.dart';

import '../modules/dashboard/bindings/dashboard_binding.dart';
import '../modules/dashboard/views/dashboard_view.dart';
import '../modules/receipt_import/bindings/receipt_import_binding.dart';
import '../modules/receipt_import/views/receipt_import_view.dart';
import '../modules/session_details/bindings/session_details_binding.dart';
import '../modules/session_details/views/session_details_view.dart';
import '../modules/sessions/bindings/sessions_binding.dart';
import '../modules/sessions/views/sessions_view.dart';
import '../modules/transaction_details/bindings/transaction_details_binding.dart';
import '../modules/transaction_details/views/transaction_details_view.dart';

part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const initial = Routes.DASHBOARD;

  static final routes = [
    GetPage(
      name: _Paths.DASHBOARD,
      page: () => const DashboardView(),
      binding: DashboardBinding(),
    ),
    GetPage(
      name: _Paths.RECEIPT_IMPORT,
      page: () => const ReceiptImportView(),
      binding: ReceiptImportBinding(),
    ),
    GetPage(
      name: _Paths.TRANSACTION_DETAILS,
      page: () => const TransactionDetailsView(),
      binding: TransactionDetailsBinding(),
    ),
    GetPage(
      name: _Paths.SESSIONS,
      page: () => const SessionsView(),
      binding: SessionsBinding(),
    ),
    GetPage(
      name: _Paths.SESSION_DETAILS,
      page: () => const SessionDetailsView(),
      binding: SessionDetailsBinding(),
    ),
  ];
}
