import 'core/material.dart';
import 'package:get/get.dart';

import 'core/bindings/app_binding.dart';
import 'core/theme/app_theme.dart';
import 'data/services/secure_hive_initializer.dart';
import 'routes/app_pages.dart';

class DaftariApp extends StatelessWidget {
  const DaftariApp({super.key, required this.stores});
  final LocalStores stores;

  @override
  Widget build(BuildContext context) => GetMaterialApp(
    title: 'Daftari',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    initialBinding: AppBinding(stores),
    initialRoute: AppPages.initial,
    getPages: AppPages.routes,
  );
}
