import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import 'home_screen.dart';

/// Abertura com a foto da Onça. Fica na tela por um tempo aleatório de 3 a 5 s.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const title = 'Música da Onça';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..forward();

  late final Animation<double> _photo = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.6, curve: Curves.easeOutCubic),
  );
  late final Animation<double> _title = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.4, 1, curve: Curves.easeOutBack),
  );

  Timer? _timer;
  ui.Image? _leopard;

  @override
  void initState() {
    super.initState();
    final ms = 3000 + Random().nextInt(2001); // 3 a 5 segundos
    _timer = Timer(Duration(milliseconds: ms), _goHome);
    _loadLeopard();
  }

  Future<void> _loadLeopard() async {
    final data = await rootBundle.load('assets/images/leopard.jpg');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    if (mounted) setState(() => _leopard = frame.image);
  }

  void _goHome() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, _, _) => const HomeScreen(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Brilho magenta atrás da foto
            Positioned(
              top: size.height * 0.1,
              child: FadeTransition(
                opacity: _photo,
                child: Container(
                  width: size.width * 1.1,
                  height: size.width * 1.1,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [
                      AppColors.accent.withValues(alpha: 0.42),
                      AppColors.accent.withValues(alpha: 0.12),
                      Colors.transparent,
                    ]),
                  ),
                ),
              ),
            ),
            // Foto
            Positioned(
              left: 0,
              right: 0,
              bottom: size.height * 0.2,
              height: size.height * 0.62,
              child: AnimatedBuilder(
                animation: _photo,
                builder: (_, child) => Opacity(
                  opacity: _photo.value,
                  child: Transform.translate(
                    offset: Offset(0, 40 * (1 - _photo.value)),
                    child: Transform.scale(scale: 0.94 + 0.06 * _photo.value, child: child),
                  ),
                ),
                child: ShaderMask(
                  // Funde a parte de baixo da foto no fundo
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.white, Colors.white, Colors.transparent],
                    stops: [0, 0.7, 1],
                  ).createShader(r),
                  blendMode: BlendMode.dstIn,
                  child: Image.asset(
                    'assets/images/jaguar.png',
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
            // Título
            Positioned(
              left: 16,
              right: 16,
              bottom: size.height * 0.1,
              child: FadeTransition(
                opacity: _title,
                child: ScaleTransition(
                  scale: Tween(begin: 0.7, end: 1.0).animate(_title),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: _LeopardTitle(texture: _leopard),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Música da Onça" em Lilita One, contorno branco e estampa de onça nas letras.
class _LeopardTitle extends StatelessWidget {
  const _LeopardTitle({required this.texture});

  final ui.Image? texture;

  static const _style = TextStyle(fontFamily: 'LilitaOne', fontSize: 50, height: 1.1);

  @override
  Widget build(BuildContext context) {
    final fill = Paint();
    if (texture != null) {
      // Estampa de onça (recortada da roupa da foto) repetida dentro das letras.
      final scale = 0.45;
      fill.shader = ImageShader(
        texture!,
        TileMode.repeated,
        TileMode.repeated,
        Matrix4.diagonal3Values(scale, scale, 1).storage,
      );
    } else {
      fill.color = AppColors.primary;
    }

    return Stack(
      children: [
        // Sombra + contorno branco
        Text(
          SplashScreen.title,
          style: _style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 7
              ..strokeJoin = StrokeJoin.round
              ..color = Colors.white,
            shadows: const [Shadow(color: Colors.black54, blurRadius: 14, offset: Offset(0, 5))],
          ),
        ),
        Text(SplashScreen.title, style: _style.copyWith(foreground: fill)),
      ],
    );
  }
}
