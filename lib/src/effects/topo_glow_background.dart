import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../models/wrapped_theme.dart';

/// The animated state of a [TopoGlowBackground]: time, phase, kick, the
/// smoothed slide position and how much room the content needs.
///
/// A story owns one and advances it from its single ticker, so the glow
/// freezes with everything else when the story pauses. On its own, a
/// [TopoGlowBackground] creates and advances its own.
class TopoGlowController extends ChangeNotifier {
  /// Creates a glow state.
  TopoGlowController({
    TopoGlowPalette palette = TopoGlowPalette.ember,
    double extent = 0.6,
  }) : _palette = palette,
       _targetPalette = palette,
       _extent = extent,
       _targetExtent = extent;

  double _time = 8;
  double _phase = 0;
  double _kick = 0;
  double _slide = 0;
  double _targetSlide = 0;
  double _extent;
  double _targetExtent;
  TopoGlowPalette _palette;
  TopoGlowPalette _targetPalette;
  TopoGlowPalette? _fromPalette;
  double _paletteT = 1;

  /// Seconds of animation so far (`uT`).
  double get time => _time;

  /// Contour phase, 0..1 (`uP`). Runs faster while kicked.
  double get phase => _phase;

  /// Current pulse strength (`uK`). Decays towards 0.
  double get kickStrength => _kick;

  /// Smoothed slide index (`uX`). Drifts the field between slides.
  double get slide => _slide;

  /// Smoothed content height over frame height (`uH`).
  double get extent => _extent;

  /// The colours being painted, fading towards the target palette.
  TopoGlowPalette get palette => _palette;

  /// Pulses the glow. [strength] 1 is a normal beat; a slide change kicks
  /// with 0.8.
  void kick([double strength = 1]) {
    if (strength <= _kick) return;
    _kick = strength;
    notifyListeners();
  }

  /// Sets where the glow drifts to. Values ease in over about a second
  /// unless [immediate].
  void setTarget({
    double? slide,
    double? extent,
    TopoGlowPalette? palette,
    bool immediate = false,
  }) {
    if (slide != null) _targetSlide = slide;
    if (extent != null) _targetExtent = extent.clamp(0.0, 1.0);
    if (palette != null && palette != _targetPalette) {
      _targetPalette = palette;
      _fromPalette = _palette;
      _paletteT = 0;
    }
    if (immediate) {
      _paletteT = 1;
      _fromPalette = null;
      _slide = _targetSlide;
      _extent = _targetExtent;
      _palette = _targetPalette;
    }
    notifyListeners();
  }

  /// Advances the animation by [dt] seconds.
  void advance(double dt) {
    if (dt <= 0) return;
    _time += dt;
    _phase = (_phase + dt * (0.032 + _kick * 0.34)) % 1;
    _kick *= math.exp(-dt * 2.4);
    if (_kick < 0.001) _kick = 0;
    final e = 1 - math.exp(-dt * 3.2);
    _slide += (_targetSlide - _slide) * e;
    _extent += (_targetExtent - _extent) * e;
    final from = _fromPalette;
    if (from != null) {
      _paletteT = math.min(1, _paletteT + dt / 0.9);
      _palette = TopoGlowPalette.lerp(
        from,
        _targetPalette,
        Curves.easeInOut.transform(_paletteT),
      );
      if (_paletteT >= 1) _fromPalette = null;
    }
    notifyListeners();
  }
}

/// Loads the bundled topographic glow shader once. Not exported.
abstract final class TopoGlowProgram {
  static ui.FragmentProgram? _program;
  static Future<ui.FragmentProgram?>? _loading;

  /// The loaded program, or `null` if it is not loaded or unsupported.
  static ui.FragmentProgram? get program => _program;

  /// Loads the program. Completes with `null` where fragment shaders are
  /// unavailable; the glow then paints a gradient.
  static Future<ui.FragmentProgram?> load() => _loading ??= _load();

  static Future<ui.FragmentProgram?> _load() async {
    for (final key in const [
      'packages/wrapped_story/shaders/topo_glow.frag',
      // Used when running this package's own tests.
      'shaders/topo_glow.frag',
    ]) {
      try {
        return _program = await ui.FragmentProgram.fromAsset(key);
      } catch (_) {
        // Try the next key, then fall back to the gradient.
      }
    }
    return null;
  }

  /// Forgets the loaded program. For tests.
  @visibleForTesting
  static void reset() {
    _program = null;
    _loading = null;
  }
}

/// The animated topographic contour glow behind a story: soft bands of
/// colour climb in from the edges and stay clear of the content.
///
/// It is painted by a fragment shader (`shaders/topo_glow.frag`) that works
/// with Impeller, Skia and the web's CanvasKit and Skwasm renderers. Until
/// the shader loads, with [useShader] off, and where shaders are
/// unavailable, it paints a radial gradient in the same colours.
///
/// Inside a story, the story passes its own [controller]. Used alone, the
/// widget animates itself:
///
/// ```dart
/// const TopoGlowBackground(palette: TopoGlowPalette.ocean)
/// ```
///
/// It repaints from its controller without rebuilding, in its own layer,
/// and shows a still frame when the platform asks to reduce motion.
class TopoGlowBackground extends StatefulWidget {
  /// Creates a glow.
  const TopoGlowBackground({
    super.key,
    this.controller,
    this.palette,
    this.extent = 0.6,
    this.useShader = true,
  });

  /// The animated state to paint. `null` creates one that runs on its own.
  final TopoGlowController? controller;

  /// Colours for a glow without a [controller]. Defaults to
  /// [TopoGlowPalette.ember]. With a controller, use
  /// [TopoGlowController.setTarget].
  final TopoGlowPalette? palette;

  /// How much of the height the glow keeps clear, for a glow without a
  /// [controller].
  final double extent;

  /// Whether to use the fragment shader. `false` always paints the
  /// gradient.
  final bool useShader;

  @override
  State<TopoGlowBackground> createState() => _TopoGlowBackgroundState();
}

class _TopoGlowBackgroundState extends State<TopoGlowBackground>
    with SingleTickerProviderStateMixin {
  TopoGlowController? _own;
  Ticker? _ticker;
  Duration _last = Duration.zero;
  ui.FragmentShader? _shader;

  TopoGlowController get _controller => widget.controller ?? _own!;

  @override
  void initState() {
    super.initState();
    _syncOwnController(updateTicker: false);
    if (widget.useShader && TopoGlowProgram.program == null) {
      unawaited(
        TopoGlowProgram.load().then((program) {
          if (mounted && program != null) setState(() {});
        }),
      );
    }
  }

  @override
  void didUpdateWidget(TopoGlowBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) _syncOwnController();
    if (_own != null &&
        (oldWidget.palette != widget.palette ||
            oldWidget.extent != widget.extent)) {
      _own!.setTarget(
        palette: widget.palette ?? TopoGlowPalette.ember,
        extent: widget.extent,
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateTicker();
  }

  void _syncOwnController({bool updateTicker = true}) {
    if (widget.controller == null) {
      _own ??= TopoGlowController(
        palette: widget.palette ?? TopoGlowPalette.ember,
        extent: widget.extent,
      );
    } else {
      _own?.dispose();
      _own = null;
    }
    if (updateTicker) _updateTicker();
  }

  void _updateTicker() {
    if (!mounted) return;
    final animate =
        _own != null &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (animate && _ticker == null) {
      _last = Duration.zero;
      _ticker = createTicker((elapsed) {
        final dt = (elapsed - _last).inMicroseconds / 1e6;
        _last = elapsed;
        _own?.advance(math.min(dt, 0.05));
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
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final program = widget.useShader ? TopoGlowProgram.program : null;
    if (program != null) _shader ??= program.fragmentShader();
    return RepaintBoundary(
      child: CustomPaint(
        painter: _GlowPainter(_controller, program == null ? null : _shader),
        isComplex: true,
        willChange: true,
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.glow, this.shader) : super(repaint: glow);

  final TopoGlowController glow;
  final ui.FragmentShader? shader;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final palette = glow.palette;
    final shader = this.shader;
    if (shader == null) {
      canvas.drawRect(
        rect,
        Paint()..shader = palette.fallbackGradient.createShader(rect),
      );
      return;
    }
    var i = 0;
    shader
      ..setFloat(i++, size.width)
      ..setFloat(i++, size.height)
      ..setFloat(i++, glow.time)
      ..setFloat(i++, glow.phase)
      ..setFloat(i++, glow.kickStrength)
      ..setFloat(i++, glow.slide)
      ..setFloat(i++, glow.extent);
    for (final color in palette.colors) {
      shader
        ..setFloat(i++, color.r)
        ..setFloat(i++, color.g)
        ..setFloat(i++, color.b);
    }
    canvas.drawRect(rect, Paint()..shader = shader);
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) =>
      oldDelegate.glow != glow || oldDelegate.shader != shader;
}
