import 'package:flutter/material.dart';
import 'package:wrapped_story/wrapped_story.dart';

import 'slides.dart';
import 'video_player_adapter.dart';

void main() => runApp(const ExampleApp());

/// The demo app: pick a glow palette, then play the story.
class ExampleApp extends StatelessWidget {
  /// Creates the app.
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'wrapped_story',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFFFFB743),
        brightness: Brightness.dark,
      ),
      home: const HomePage(),
    );
  }
}

/// Lists the palettes and opens the story.
class HomePage extends StatefulWidget {
  /// Creates the home page.
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _palettes = {
    'Ember': TopoGlowPalette.ember,
    'Ocean': TopoGlowPalette.ocean,
    'Aurora': TopoGlowPalette.aurora,
    'Mono': TopoGlowPalette.mono,
  };

  String _palette = 'Ember';

  void _play() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (context) => StoryPage(palette: _palettes[_palette]!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 260,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: TopoGlowBackground(palette: _palettes[_palette]),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Your year, wrapped',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final name in _palettes.keys)
                      ChoiceChip(
                        label: Text(name),
                        selected: name == _palette,
                        onSelected: (_) => setState(() => _palette = name),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _play,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Play story'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The story itself, full screen.
class StoryPage extends StatefulWidget {
  /// Creates the story page.
  const StoryPage({super.key, required this.palette});

  /// The glow colours.
  final TopoGlowPalette palette;

  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage> {
  final _controller = WrappedController();
  final _slides = buildSlides();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _share(WrappedSlide slide, WrappedController controller) async {
    controller.pause();
    final png = await controller.captureCurrentSlide(pixelRatio: 3);
    if (!mounted) return;
    if (png == null) {
      controller
        ..resume()
        ..showToast('Could not capture this slide');
      return;
    }
    // Pass `png` to share_plus here. The example shows it instead.
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Image.memory(png, fit: BoxFit.contain)),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '${(png.length / 1024).round()} KB PNG, ready to share',
              ),
            ),
          ],
        ),
      ),
    );
    controller.resume();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: WrappedStoryView(
        controller: _controller,
        slides: _slides,
        theme: WrappedTheme(glowPalette: widget.palette),
        videoAdapter: const VideoPlayerAdapter(),
        onShare: _share,
        onAction: (action) => _controller.showToast(
          'Action "${action.name}" from slide ${action.slideId}',
        ),
        onSlideViewed: (index, id) => debugPrint('viewed $index $id'),
        onSlideChanged: (index, id, dwell) =>
            debugPrint('changed to $id after ${dwell.inMilliseconds} ms'),
        onDroppedOff: (index, id) => debugPrint('left on $id'),
        onCompleted: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}
