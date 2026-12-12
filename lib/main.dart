import 'package:flutter/widgets.dart';

import 'app/core/widgets/app_startup.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppStartup());
}
