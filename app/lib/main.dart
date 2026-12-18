import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'providers/session_provider.dart';
import 'screens/get_started_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SecretSantaApp());
}

class SecretSantaApp extends StatelessWidget {
  final SessionProvider? sessionProvider;

  const SecretSantaApp({super.key, this.sessionProvider});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SessionProvider>(
      create: (_) {
        final provider = sessionProvider ?? SessionProvider();
        if (!provider.isInitialized) {
          provider.loadSession();
        }
        return provider;
      },
      child: MaterialApp(
        title: 'Secret Santa+',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.buildTheme(),
        home: const _RootRouter(),
      ),
    );
  }
}

class _RootRouter extends StatelessWidget {
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();

    if (!session.isInitialized) {
      return const Scaffold(
        backgroundColor: AppColors.warmCream,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.crimsonPrimary),
        ),
      );
    }

    if (!session.isAuthenticated) {
      return const LoginScreen();
    }

    if (!session.hasGroup) {
      return const GetStartedScreen();
    }

    return const MainShellScreen();
  }
}
