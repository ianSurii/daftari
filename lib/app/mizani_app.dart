import 'core/material.dart';
import 'package:get/get.dart';

import 'core/bindings/app_binding.dart';
import 'core/theme/app_theme.dart';
import 'data/repositories/transaction_repository.dart';
import 'routes/app_pages.dart';

class MizaniApp extends StatelessWidget {
  const MizaniApp({super.key, required this.repository});
  final TransactionRepository repository;

  @override
  Widget build(BuildContext context) => GetMaterialApp(
    title: 'Mizani',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    initialBinding: AppBinding(repository),
    initialRoute: AppPages.initial,
    getPages: AppPages.routes,
  );
}
