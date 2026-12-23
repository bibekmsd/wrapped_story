import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wrapped_story/wrapped_story.dart';

void main() {
  group('WrappedController without a story', () {
    test('starts on the initial slide and moves freely', () {
      final c = WrappedController(initialIndex: 2);
      addTearDown(c.dispose);
      expect(c.index, 2);
      expect(c.isAttached, isFalse);
      expect(c.length, 0);
      expect(c.currentSlide, isNull);

      c.next();
      expect(c.index, 3);
      c.previous();
      expect(c.index, 2);
      c.jumpTo(-4);
      expect(c.index, 0);
      expect(c.lastNavigation, WrappedNavigationCause.programmatic);
    });

    test('pause reasons combine', () {
      final c = WrappedController();
      addTearDown(c.dispose);
      var notified = 0;
      c.addListener(() => notified++);

      expect(c.isPaused, isFalse);
      c.pause();
      expect(c.isPaused, isTrue);
      expect(c.isPausedByUser, isTrue);
      c.hold(true);
      c.resume();
      expect(c.isPaused, isTrue, reason: 'still held');
      c.hold(false);
      expect(c.isPaused, isFalse);
      c.openOverview();
      expect(c.isPaused, isTrue);
      c.closeOverview();
      expect(c.isPaused, isFalse);
      c.togglePause();
      expect(c.isPausedByUser, isTrue);
      c.togglePause();
      expect(notified, 8);

      // Repeating a state does not notify.
      c.resume();
      c.hold(false);
      expect(notified, 8);
    });

    test('mute', () {
      final c = WrappedController(muted: true);
      addTearDown(c.dispose);
      expect(c.isMuted, isTrue);
      c.toggleMute();
      expect(c.isMuted, isFalse);
      c.setMuted(true);
      expect(c.isMuted, isTrue);
    });

    test('emit, share and capture do nothing while detached', () async {
      final c = WrappedController();
      addTearDown(c.dispose);
      c
        ..emit('checkout')
        ..share();
      expect(await c.captureCurrentSlide(), isNull);
    });

    test('toast', () {
      final c = WrappedController();
      addTearDown(c.dispose);
      c.showToast('Link copied');
      expect(c.toast.value, 'Link copied');
    });

    test('kick reaches the glow and decays', () {
      final c = WrappedController();
      addTearDown(c.dispose);
      c.kick(1.2);
      expect(c.glow.kickStrength, 1.2);
      c.kick(0.5);
      expect(c.glow.kickStrength, 1.2, reason: 'a weaker kick is ignored');
      c.glow.advance(1);
      expect(c.glow.kickStrength, closeTo(1.2 * math.exp(-2.4), 1e-6));
    });
  });

  group('ParticleController', () {
    ParticleController make() {
      final p = ParticleController(random: math.Random(1))
        ..size = const Size(405, 720);
      addTearDown(p.dispose);
      return p;
    }

    test('cannons fire, papers fall out of view', () {
      final p = make();
      p.cannons(40);
      expect(p.paperCount, 40);
      for (var i = 0; i < 400; i++) {
        p.advance(0.05);
      }
      expect(p.paperCount, 0);
    });

    test('burst and rain', () {
      final p = make();
      p.burst(const Offset(200, 400), count: 12);
      expect(p.paperCount, 12);
      p.rain(const Duration(seconds: 1));
      expect(p.isRaining, isTrue);
      for (var i = 0; i < 30; i++) {
        p.advance(0.05);
      }
      expect(p.isRaining, isFalse);
      p.clear();
      expect(p.paperCount, 0);
    });

    test('disabled confetti fires nothing', () {
      final p = make()..confettiEnabled = false;
      p
        ..cannons(10)
        ..burst(Offset.zero)
        ..rain();
      expect(p.paperCount, 0);
      expect(p.isRaining, isFalse);
    });

    test('dust count', () {
      final p = make();
      expect(p.dustCount, 12);
      p.setDustCount(3);
      expect(p.dustCount, 3);
    });
  });

  group('models', () {
    test('WrappedDuration resolves', () {
      const fixed = WrappedDuration.fixed(Duration(seconds: 3));
      expect(
        fixed.resolve(const Duration(seconds: 9)),
        const Duration(seconds: 3),
      );
      expect(const WrappedDuration.manual().resolve(null), isNull);
      expect(const WrappedDuration.manual().isManual, isTrue);
      const match = WrappedDuration.matchVideo(
        fallback: Duration(seconds: 5),
        extra: Duration(milliseconds: 500),
      );
      expect(match.resolve(null), const Duration(seconds: 5));
      expect(
        match.resolve(const Duration(seconds: 2)),
        const Duration(milliseconds: 2500),
      );
      expect(fixed, const WrappedDuration.fixed(Duration(seconds: 3)));
    });

    test('slides know about sound and images', () {
      final image = WrappedSlide.image(
        id: 'photo',
        image: const AssetImage('a.png'),
        preloadImages: const [AssetImage('b.png')],
      );
      expect(image.imagesToPrecache, hasLength(2));
      expect(image.hasSound, isFalse);

      final video = WrappedSlide.video(
        id: 'clip',
        video: const WrappedVideoSource.network('https://example.com/a.mp4'),
      );
      expect(video.hasSound, isTrue);
      expect(video.duration.kind, WrappedDurationKind.matchVideo);
      expect(const WrappedSlide(id: 'quiet', sound: false).hasSound, isFalse);
    });

    test('sources compare by value', () {
      expect(
        const WrappedVideoSource.asset('a.mp4', looping: true),
        const WrappedVideoSource.asset('a.mp4', looping: true),
      );
      expect(
        const WrappedVideoSource.asset('a.mp4'),
        isNot(const WrappedVideoSource.asset('a.mp4', looping: true)),
      );
      expect(
        const WrappedMediaSource.network('u'),
        isNot(const WrappedVideoSource.network('u')),
      );
    });

    test('palettes lerp and compare', () {
      const a = TopoGlowPalette.ember;
      const b = TopoGlowPalette.ocean;
      expect(TopoGlowPalette.lerp(a, b, 0), a);
      expect(TopoGlowPalette.lerp(a, b, 1), b);
      final mid = TopoGlowPalette.lerp(a, b, 0.5);
      expect(mid, isNot(a));
      expect(mid.colors, hasLength(8));
    });

    test('theme copyWith and equality', () {
      const theme = WrappedTheme();
      expect(theme.copyWith(), theme);
      final ocean = theme.copyWith(glowPalette: TopoGlowPalette.ocean);
      expect(ocean, isNot(theme));
      expect(ocean.glowPalette, TopoGlowPalette.ocean);
      expect(
        const WrappedGestureConfig().copyWith(swipeThreshold: 60),
        const WrappedGestureConfig(swipeThreshold: 60),
      );
      expect(
        const WrappedChromeTheme().copyWith(showFooter: false).showFooter,
        isFalse,
      );
      expect(
        const WrappedLabels().slide(2, 9, 'Top songs'),
        'Slide 3 of 9: Top songs',
      );
    });

    test('actions compare by value', () {
      const a = WrappedAction(name: 'buy', slideIndex: 1, slideId: 'x');
      expect(a, const WrappedAction(name: 'buy', slideIndex: 1, slideId: 'x'));
      expect(a.toString(), contains('buy'));
    });
  });
}
