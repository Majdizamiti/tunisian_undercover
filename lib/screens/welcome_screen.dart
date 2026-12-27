import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../game.dart';
import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/game_fx.dart';
import '../theme/sidi_bou_widgets.dart';
import 'home_screen.dart';
import 'scoreboard_screen.dart';

/// Detective-themed welcome page matching the case board design with flashlight effect.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _cases = [
    ['كسكسي', 'محمص'],
    ['قهوة', 'تاي'],
    ['بحر', 'بيسين'],
    ['قطوس', 'كلب'],
  ];
  static const _names = ['أمين', 'سارة', 'ياسين', 'مريم'];

  int _round = 0;
  late String _civilWord;
  late String _otherWord;
  late int _badIndex;
  bool _isDone = false;
  int? _hitIndex;
  String _msg = 'دقّ مرّة باش تسمع الكلمة، ومرّة أخرى باش تتّهم';
  final Map<int, bool> _seenMap = {};
  final Map<int, String> _wordMap = {};

  Offset _mousePos = const Offset(150, 150);

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _initCase();
  }

  void _initCase() {
    final pair = _cases[_round % _cases.length];
    _civilWord = pair[0];
    _otherWord = pair[1];
    _badIndex = math.Random().nextInt(4);
    _isDone = false;
    _hitIndex = null;
    _seenMap.clear();
    _wordMap.clear();
    _msg = 'دقّ مرّة باش تسمع الكلمة، ومرّة أخرى باش تتّهم';
    setState(() {});
  }

  void _onSuspectTap(int index) {
    if (_isDone) return;
    unawaited(GameAudio.instance.play(GameSfx.tap));

    if (!(_seenMap[index] ?? false)) {
      _seenMap[index] = true;
      _wordMap[index] = index == _badIndex ? _otherWord : _civilWord;
      setState(() {});
      return;
    }

    if (index != _badIndex) {
      setState(() {
        _msg = '${_names[index]} بريء! عاود ثبّت';
      });
      return;
    }

    _isDone = true;
    _hitIndex = index;
    unawaited(GameAudio.instance.play(GameSfx.sting));
    setState(() {
      _msg = '${_names[index]} هو الدخيل';
    });
  }

  void _handlePointer(PointerEvent event, Size size) {
    setState(() {
      _mousePos = event.localPosition;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14202b),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                children: [
                  // Title
                  const Text(
                    'شكون الدخيل؟',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Lalezar',
                      fontSize: 64,
                      height: 1.2,
                      color: Color(0xFFf7edd5),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'أربعة مشتبه فيهم، وواحد كلمتو مختلفة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Color(0xFFf7edd5),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Case Board with Flashlight Effect
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return Listener(
                          onPointerMove: (e) => _handlePointer(e, constraints.biggest),
                          onPointerDown: (e) => _handlePointer(e, constraints.biggest),
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFd9b877),
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(4),
                                topRight: Radius.circular(16),
                                bottomLeft: Radius.circular(4),
                                bottomRight: Radius.circular(4),
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0xFF8a6a36),
                                  offset: Offset(0, 14),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.fromLTRB(14, 26, 14, 20),
                            child: Stack(
                              children: [
                                Column(
                                  children: [
                                    const Text(
                                      'ملف القضية',
                                      style: TextStyle(
                                        fontFamily: 'Lalezar',
                                        fontSize: 30,
                                        color: Color(0xFF1d1710),
                                      ),
                                    ),
                                    Container(
                                      height: 3,
                                      color: const Color(0xFF1d1710),
                                      margin: const EdgeInsets.symmetric(vertical: 12),
                                    ),
                                    const SizedBox(height: 10),
                                    GridView.count(
                                      crossAxisCount: 2,
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      crossAxisSpacing: 16,
                                      mainAxisSpacing: 16,
                                      childAspectRatio: 0.82,
                                      children: [
                                        for (var i = 0; i < 4; i++)
                                          _buildSuspectCard(i),
                                      ],
                                    ),
                                  ],
                                ),

                                // Flashlight dark overlay with radial gradient cutout
                                Positioned.fill(
                                  child: IgnorePointer(
                                    child: CustomPaint(
                                      painter: _FlashlightPainter(mousePos: _mousePos),
                                    ),
                                  ),
                                ),

                                // Stamp overlay if hit
                                if (_hitIndex != null)
                                  Positioned(
                                    top: 130,
                                    left: 0,
                                    right: 0,
                                    child: Center(
                                      child: PopIn(
                                        durationMs: 350,
                                        fromScale: 2.4,
                                        child: Transform.rotate(
                                          angle: -0.2,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFfffaf0),
                                              border: Border.all(
                                                color: const Color(0xFFb3261e),
                                                width: 6,
                                              ),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'تكشف!',
                                              style: TextStyle(
                                                fontFamily: 'Lalezar',
                                                fontSize: 44,
                                                color: Color(0xFFb3261e),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Message
                  Text(
                    _msg,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFf7edd5),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // New Case button
                  ElevatedButton(
                    onPressed: () {
                      unawaited(GameAudio.instance.play(GameSfx.select));
                      setState(() {
                        _round++;
                        _initCase();
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFb3261e),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    child: const Text(
                      'قضية جديدة',
                      style: TextStyle(
                        fontFamily: 'Lalezar',
                        fontSize: 28,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Full Game Hub & Scoreboard buttons
                  Row(
                    children: [
                      Expanded(
                        child: GradientActionButton(
                          label: 'دخول للعبة',
                          icon: Icons.play_arrow_rounded,
                          gradient: AppColors.goldGradient,
                          foregroundColor: AppColors.ink,
                          minHeight: 52,
                          onPressed: () {
                            unawaited(GameAudio.instance.play(GameSfx.start));
                            Navigator.of(context).push(
                              gameRoute(HomeScreen(state: state)),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            side: const BorderSide(color: Color(0xFFd9b877)),
                            foregroundColor: const Color(0xFFf7edd5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            unawaited(GameAudio.instance.play(GameSfx.whoosh));
                            Navigator.of(context).push(
                              gameRoute(ScoreboardScreen(state: state)),
                            );
                          },
                          icon: Icon(Icons.emoji_events_rounded, color: AppColors.saffron),
                          label: const Text('جدول النقاط'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuspectCard(int index) {
    final seen = _seenMap[index] ?? false;
    final word = _wordMap[index];
    final isHit = _hitIndex == index;
    final rotationAngle = (index.isEven ? -2.0 : 2.0) * math.pi / 180;

    return Transform.rotate(
      angle: rotationAngle,
      child: GestureDetector(
        onTap: () => _onSuspectTap(index),
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFfffaf0),
            borderRadius: BorderRadius.circular(4),
            border: isHit
                ? Border.all(color: const Color(0xFFb3261e), width: 5)
                : null,
            boxShadow: const [
              BoxShadow(
                color: Color(0x55000000),
                offset: Offset(0, 5),
                blurRadius: 10,
              ),
            ],
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF46596b),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: CustomPaint(
                    painter: _SilhouettePainter(),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Center(
                  child: Text(
                    seen ? (word ?? '') : _names[index],
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Color(0xFF1d1710),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlashlightPainter extends CustomPainter {
  const _FlashlightPainter({required this.mousePos});

  final Offset mousePos;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (mousePos.dx / size.width) * 2 - 1,
          (mousePos.dy / size.height) * 2 - 1,
        ),
        radius: 0.65,
        colors: const [
          Colors.transparent,
          Color(0x9E05080C),
          Color(0xEE05080C),
        ],
        stops: const [0.35, 0.65, 1.0],
      ).createShader(rect);

    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant _FlashlightPainter oldDelegate) {
    return oldDelegate.mousePos != mousePos;
  }
}

class _SilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF14202b);
    final w = size.width;
    final h = size.height;

    // Head
    canvas.drawCircle(Offset(w * 0.5, h * 0.42), w * 0.22, paint);

    // Shoulders / Body
    final path = Path()
      ..moveTo(w * 0.14, h)
      ..quadraticBezierTo(w * 0.14, h * 0.65, w * 0.3, h * 0.65)
      ..lineTo(w * 0.7, h * 0.65)
      ..quadraticBezierTo(w * 0.86, h * 0.65, w * 0.86, h)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SilhouettePainter oldDelegate) => false;
}
