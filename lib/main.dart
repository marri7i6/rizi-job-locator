import 'package:material_ui/material_ui.dart';
import 'core/app_constants.dart';
import 'core/app_theme.dart';
import 'screens/home_shell.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();

  final storage = StorageService();
  await storage.init();

  runApp(RiziKohluApp(storage: storage));
}

class RiziKohluApp extends StatelessWidget {
  final StorageService storage;

  const RiziKohluApp({super.key, required this.storage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: HomeShell(storage: storage),
    );
  }
}
