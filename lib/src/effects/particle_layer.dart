import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../models/wrapped_theme.dart';

class _Mote {
  _Mote(math.Random r)
    : x = r.nextDouble(),
      y = r.nextDouble(),
      radius = 0.6 + r.nextDouble() * 1.3,
      speed = 0.006 + r.nextDouble() * 0.012,
      phase = r.nextDouble() * 6;

  double x;
  double y;
  final double radius;
  final double speed;
  final double phase;
}

class _Paper {
  _Paper({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.shape,
    required this.colors,
    required this.width,
    required this.height,
    required this.angle,
    required this.spin,
    required this.flip,
    required this.flipSpeed,
    required this.sway,
    required this.drag,
  });

  double x;
  double y;
  double vx;
  double vy;
  final int shape; // 0 strip, 1 dot, 2 squiggle
  final (Color, Color) colors;
  final double width;
  final double height;
  double angle;
  final double spin;
  double flip;
  final double flipSpeed;
  double sway;
  final double drag;
  double alpha = 1;
}

/// Gold dust and paper confetti for a story, in logical pixels of the
/// layer.
///
/// Confetti shoots up fast from cannons in the bottom corners, then
/// flutters down slowly, turning to show its darker back. Papers fade back
/// while they pass behind the content band, so text stays readable.
///
/// A story owns one and advances it from its single ticker; reach it
/// through `WrappedController.cannons`, `rain` and `burstFrom`. On its own,
/// a [ParticleLayer] creates and advances its own.
class ParticleController extends ChangeNotifier {
  /// Creates a particle system.
  ParticleController({
    this.colors = WrappedTheme.defaultConfettiColors,
    this.dustColor = const Color(0xFFFFE3AD),
    int dustCount = 12,
    this.designHeight = 720,
    math.Random? random,
  }) : assert(colors.isNotEmpty),
       _random = random ?? math.Random() {
    setDustCount(dustCount);
  }

  final math.Random _random;
  final List<_Mote> _motes = [];
  final List<_Paper> _papers = [];
  double _time = 0;
  double _rain = 0;

  /// Front and back colours of each kind of paper.
  List<(Color, Color)> colors;

  /// Colour of the dust motes.
  Color dustColor;

  /// Height of the story's design grid. Sizes and speeds scale with
  /// `size.height / designHeight`.
  double designHeight;

  /// The size of the layer, set as it lays out.
  Size size = Size.zero;

  /// Current pulse strength; dust rises faster while kicked.
  double kick = 0;

  /// Content height over frame height. Confetti fades back within this
  /// band around the middle.
  double contentExtent = 0.6;

  /// Whether new confetti is accepted. Off while the platform asks to
  /// reduce motion.
  bool confettiEnabled = true;

  /// Number of papers in flight.
  int get paperCount => _papers.length;

  /// Whether confetti is still falling from the top.
  bool get isRaining => _rain > 0;

  /// Number of dust motes.
  int get dustCount => _motes.length;

  double get _scale =>
      size.height <= 0 ? 1 : size.height / math.max(designHeight, 1);

  double _rnd(double a, double b) => a + _random.nextDouble() * (b - a);

  /// Sets how many dust motes float.
  void setDustCount(int count) {
    while (_motes.length > count) {
      _motes.removeLast();
    }
    while (_motes.length < count) {
      _motes.add(_Mote(_random));
    }
  }

  void _add(double x, double y, double vx, double vy) {
    final k = _random.nextDouble();
    final s = _scale;
    _papers.add(
      _Paper(
        x: x,
        y: y,
        vx: vx,
        vy: vy,
        shape: k < 0.76 ? 0 : (k < 0.9 ? 1 : 2),
        colors: colors[_random.nextInt(colors.length)],
        width: _rnd(6, 10) * s,
        height: _rnd(9, 15) * s,
        angle: _rnd(0, 6.3),
        spin: _rnd(-3, 3),
        flip: _rnd(0, 6.3),
        flipSpeed: _rnd(7, 15) * (_random.nextBool() ? -1 : 1),
        sway: _rnd(0, 6.3),
        drag: _rnd(0.8, 1.25),
      ),
    );
  }

  /// Fires [count] papers from the two bottom corners.
  void cannons([int count = 150]) {
    if (!confettiEnabled || size.isEmpty) return;
    final s = _scale;
    for (var i = 0; i < count; i++) {
      final left = i.isEven;
      final angle = _rnd(1.0, 1.5);
      final v = _rnd(520, 1500) * s;
      _add(
        left ? -8 : size.width + 8,
        size.height * 0.97,
        math.cos(angle) * v * (left ? 1 : -1),
        -math.sin(angle) * v,
      );
    }
    notifyListeners();
  }

  /// Lets confetti fall from the top for [length].
  void rain([Duration length = const Duration(milliseconds: 4500)]) {
    if (!confettiEnabled) return;
    _rain = math.max(_rain, length.inMicroseconds / 1e6);
    notifyListeners();
  }

  /// Bursts [count] papers outwards from [position], in the layer's
  /// coordinates.
  void burst(Offset position, {int count = 16}) {
    if (!confettiEnabled || size.isEmpty) return;
    final s = _scale;
    for (var i = 0; i < count; i++) {
      final angle = _rnd(0, 6.3);
      final v = _rnd(90, 330) * s;
      _add(
        position.dx,
        position.dy,
        math.cos(angle) * v,
        math.sin(angle) * v - 190 * s,
      );
    }
    notifyListeners();
  }

  /// Removes all confetti and stops the rain.
  void clear() {
    _papers.clear();
    _rain = 0;
    notifyListeners();
  }

  /// Advances dust and confetti by [dt] seconds.
  void advance(double dt) {
    if (dt <= 0 || size.isEmpty) return;
    _time += dt;
    final w = size.width;
    final h = size.height;
    final s = _scale;

    for (final m in _motes) {
      m.y -= m.speed * dt * (1 + kick * 4);
      if (m.y < -0.02) {
        m.y = 1.02;
        m.x = _random.nextDouble();
      }
    }

    if (_rain > 0) {
      _rain = math.max(0, _rain - dt);
      if (confettiEnabled && _random.nextDouble() < dt * 46) {
        _add(_rnd(0, w), -14, _rnd(-30, 30) * s, _rnd(40, 110) * s);
      }
    }

    _papers.removeWhere((p) => p.y > h + 30 || p.x < -60 || p.x > w + 60);
    final band = contentExtent / 2;
    for (final p in _papers) {
      // Paper shoots up fast, then flutters down slowly.
      final rising = p.vy < 0;
      final k = rising ? 1.55 : 4.6 * p.drag;
      p.vx *= math.exp(-dt * (rising ? 1.5 : 2.2));
      p.vy += (620 * s - k * p.vy) * dt;
      p.sway += dt * 3.2;
      p.x += (p.vx + (p.vy > 0 ? math.sin(p.sway) * 34 * s : 0)) * dt;
      p.y += p.vy * dt;
      p.angle += p.spin * dt;
      p.flip += p.flipSpeed * dt * (p.vy < 0 ? 1.3 : 0.62);
      // Step back where it passes behind the content.
      final away = math.max(0.0, (p.y - h * 0.474).abs() / h - band);
      final near = math.max(0.0, 1 - away / 0.05);
      final behind = near * (p.x < w * 0.86 && p.x > w * 0.05 ? 1 : 0);
      final target = behind > 0 ? 1 - 0.68 * behind : 1.0;
      p.alpha += (target - p.alpha) * math.min(1, dt * 7);
    }
    notifyListeners();
  }

  /// Paints the dust and confetti. Used by [ParticleLayer].
  void paint(Canvas canvas, Size size) {
    final s = size.height / math.max(designHeight, 1);
    final dust = Paint();
    for (final m in _motes) {
      final a = 0.15 + 0.35 * math.sin(_time * 0.8 + m.phase).abs();
      dust.color = dustColor.withValues(alpha: dustColor.a * a);
      canvas.drawCircle(
        Offset(
          (m.x + 0.015 * math.sin(_time * 0.5 + m.phase)) * size.width,
          m.y * size.height,
        ),
        m.radius * s,
        dust,
      );
    }

    final fill = Paint();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6 * s;
    for (final p in _papers) {
      final c = math.cos(p.flip);
      final back = c <= 0;
      final color = back ? p.colors.$2 : p.colors.$1;
      canvas
        ..save()
        ..translate(p.x, p.y)
        ..rotate(p.angle + (p.vy > 0 ? math.sin(p.sway) * 0.35 : 0));
      if (p.shape == 2) {
        line.color = color.withValues(alpha: p.alpha);
        final path = Path();
        for (var i = 0; i <= 24; i++) {
          final u = i / 24 - 0.5;
          final x = math.sin(u * 10 + p.flip * 0.5) * 4 * s * (1 - u * 0.5);
          final y = u * 24 * s;
          i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
        }
        canvas.drawPath(path, line);
      } else {
        canvas.scale(1, math.max(0.07, c.abs()));
        fill.color = color.withValues(alpha: p.alpha);
        _shape(canvas, p, fill);
        if (!back && c > 0.8) {
          fill.color = Color.fromRGBO(255, 255, 255, (c - 0.8) * 2 * p.alpha);
          _shape(canvas, p, fill);
        }
      }
      canvas.restore();
    }
  }

  void _shape(Canvas canvas, _Paper p, Paint paint) {
    if (p.shape == 1) {
      canvas.drawCircle(Offset.zero, p.width * 0.55, paint);
    } else {
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: p.width, height: p.height),
        paint,
      );
    }
  }
}

/// Paints a [ParticleController]'s dust and confetti, without taking taps.
///
/// Inside a story, the story passes its own [controller]. Used alone, the
/// layer animates itself; keep a [controller] to fire confetti:
///
/// ```dart
/// final particles = ParticleController();
/// ParticleLayer(controller: particles, animate: true);
/// particles.cannons(120);
/// ```
///
/// It repaints from its controller without rebuilding, in its own layer.
/// With reduce motion on, dust stands still and no confetti is fired.
class ParticleLayer extends StatefulWidget {
  /// Creates a particle layer.
  const ParticleLayer({super.key, this.controller, this.animate});

  /// The particles to paint. `null` creates dust that runs on its own.
  final ParticleController? controller;

  /// Whether the layer advances the particles itself. Defaults to `true`
  /// without a [controller] and `false` with one (its owner advances it).
  final bool? animate;

  @override
  State<ParticleLayer> createState() => _ParticleLayerState();
}

class _ParticleLayerState extends State<ParticleLayer>
    with SingleTickerProviderStateMixin {
  ParticleController? _own;
  Ticker? _ticker;
  Duration _last = Duration.zero;

  ParticleController get _controller =>
      widget.controller ?? (_own ??= ParticleController());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateTicker();
  }

  @override
  void didUpdateWidget(ParticleLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != null && _own != null) {
      _own!.dispose();
      _own = null;
    }
    _updateTicker();
  }

  void _updateTicker() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final selfDriven = widget.animate ?? widget.controller == null;
    // A story decides this itself; a layer that drives its own particles
    // follows the platform.
    if (selfDriven) _controller.confettiEnabled = !reduce;
    final animate = selfDriven && !reduce;
    if (animate && _ticker == null) {
      _last = Duration.zero;
      _ticker = createTicker((elapsed) {
        final dt = (elapsed - _last).inMicroseconds / 1e6;
        _last = elapsed;
        _controller.advance(math.min(dt, 0.05));
      });
      unawaited(_ticker!.start());
    } else if (!animate && _ticker != null) {
      _ticker!.dispose();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return IgnorePointer(
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            controller.size = constraints.biggest;
            return CustomPaint(
              painter: _ParticlePainter(controller),
              willChange: true,
              child: const SizedBox.expand(),
            );
          },
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.particles) : super(repaint: particles);

  final ParticleController particles;

  @override
  void paint(Canvas canvas, Size size) => particles.paint(canvas, size);

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) =>
      oldDelegate.particles != particles;
}
