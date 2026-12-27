import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/app_state.dart';
import 'data/pack_storage.dart';
import 'screens/home_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/game_audio.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GameAudio.instance.warmUp();
  runApp(const DerjaGameApp());
}

/// Root widget for the Tunisian derja Secret Word party game.
class DerjaGameApp extends StatefulWidget {
  const DerjaGameApp({super.key, this.appState});

  /// Optional injected state (used by tests or custom storage setups).
  final AppState? appState;

  @override
  State<DerjaGameApp> createState() => _DerjaGameAppState();
}

class _DerjaGameAppState extends State<DerjaGameApp> {
  late final AppState _state;
  late final bool _ownsState;

  @override
  void initState() {
    super.initState();
    _ownsState = widget.appState == null;
    _state = widget.appState ?? AppState(storage: HivePackStorage());
    if (!_state.isLoaded) {
      _state.loadPacks();
    }
  }

  @override
  void dispose() {
    if (_ownsState) {
      _state.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        return MaterialApp(
          title: 'شكون الدخيل؟',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(),
          darkTheme: AppTheme.buildDark(),
          themeMode: _state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          builder: (context, child) {
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarIconBrightness: Brightness.light,
              ),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
            );
          },
          home: WelcomeScreen(state: _state),
        );
      },
    );
  }
}
