import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/providers/sofra_app_provider.dart';
import 'data/services/firestore_service.dart';
import 'features/shell/main_shell_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  FirestoreService.configureOfflinePersistence();
  runApp(const KilerSofraApp());
}

class KilerSofraApp extends StatelessWidget {
  const KilerSofraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SofraAppProvider>(
      create: (_) => SofraAppProvider(),
      child: MaterialApp(
        title: 'Kiler & Sofra',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const MainShellScreen(),
      ),
    );
  }
}
