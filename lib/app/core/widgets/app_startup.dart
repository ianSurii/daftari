import '../material.dart';

import '../../data/repositories/transaction_repository.dart';
import '../../data/services/secure_hive_initializer.dart';
import '../../mizani_app.dart';
import '../theme/app_theme.dart';
import 'app_notice.dart';

class AppStartup extends StatefulWidget {
  const AppStartup({super.key});
  @override
  State<AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends State<AppStartup> {
  late Future<TransactionRepository> _repository;

  @override
  void initState() {
    super.initState();
    _repository = SecureHiveInitializer.open();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<TransactionRepository>(
    future: _repository,
    builder: (context, snapshot) {
      if (snapshot.hasData) return MizaniApp(repository: snapshot.requireData);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light, darkTheme: AppTheme.dark,
        home: Scaffold(body: SafeArea(child: Center(
          child: snapshot.hasError
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: AppNotice(
                    title: 'Your local data could not be opened',
                    message: 'Mizani cannot open encrypted storage. Your history '
                        'has not been erased. Try again before importing receipts.',
                    action: 'Retry',
                    onAction: () => setState(() => _repository = SecureHiveInitializer.open()),
                  ),
                )
              : const CircularProgressIndicator(),
        ))),
      );
    },
  );
}
