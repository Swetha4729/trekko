import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'services/firebase_bootstrap.dart';
import 'services/auth_service.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.init();
  final auth = AuthService();
  await auth.ensureAnonymous();
  runApp(const ProviderScope(child: TrekkoApp()));
}

class TrekkoApp extends StatelessWidget {
  const TrekkoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ShadApp(
      title: 'trekko',
      themeMode: ThemeMode.light,
      theme: ShadThemeData(
        brightness: Brightness.light,
        colorScheme: const ShadZincColorScheme.light(),
      ),
      home: const HomeScreen(),
    );
  }
}
