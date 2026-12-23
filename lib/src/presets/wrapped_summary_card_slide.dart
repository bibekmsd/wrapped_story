import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../models/wrapped_theme.dart';
import '../motion/motion_state.dart';
import '../motion/reveal_text.dart';
import '../motion/sheen.dart';
import '../widgets/wrapped_chrome.dart';
import '../widgets/wrapped_scope.dart';
import 'wrapped_top_list_slide.dart';

/// A label and value in the side column of a [WrappedSummaryCardSlide],
/// such as "Top genre: Indie pop".
@immutable
class WrappedSummaryStat {
  /// Creates a stat.
  const WrappedSummaryStat(this.label, this.value);

  /// The small label.
  final String label;

  /// The value.
  final String value;
}

/// A coloured tile at the bottom of a [WrappedSummaryCardSlide], such as
/// "MY WORD: Rise".
@immutable
class WrappedSummaryTile {
  /// Creates a tile.
  const WrappedSummaryTile({
    required this.label,
    required this.value,
    this.color = const Color(0xFFA583BD),
    this.labelColor = const Color(0xFFFFF3C4),
    this.valueColor = const Color(0xFFFFFFFF),
    this.sheen = false,
  });

  /// The small label.
  final String label;

  /// The value.
  final String value;

  /// The tile's fill.
  final Color color;

  /// Colour of [label].
  final Color labelColor;

  /// Colour of [value].
  final Color valueColor;

  /// Whether a sheen sweeps across the tile.
  final bool sheen;
}

/// Content for the closing summary slide: a light card that deals in
/// with the year's highlights, stats and tiles, and a share button.
///
/// ```dart
/// WrappedSlide(
///   id: 'summary',
///   title: 'Your year, wrapped',
///   duration: const WrappedDuration.manual(),
///   cues: const [WrappedCue.cannons(Duration(milliseconds: 1300))],
///   builder: (context, slide) => const WrappedSummaryCardSlide(
///     eyebrow: 'YOUR 2026, WRAPPED',
///     owner: "ALEX'S 2026",
///     headline: 'The Fearless Explorer',
///     highlights: [
///       WrappedListItem(title: 'First marathon', subtitle: 'April 14'),
///     ],
///     stats: [WrappedSummaryStat('Top genre', 'Indie pop')],
///     tiles: [WrappedSummaryTile(label: 'MY WORD', value: 'Rise')],
///   ),
/// )
/// ```
///
/// The share button calls `WrappedStoryView.onShare`, where
/// `controller.captureCurrentSlide()` turns the slide into a PNG. To give
/// the card a 3D tilt and holographic shine, wrap it with [cardBuilder],
/// for example in a `TiltShineCard` from `tilt_shine_card`.
class WrappedSummaryCardSlide extends StatelessWidget {
  /// Creates a summary card slide.
  const WrappedSummaryCardSlide({
    super.key,
    this.eyebrow,
    this.owner,
    required this.headline,
    this.highlightsLabel = 'MY TOP MOMENTS',
    this.highlights = const [],
    this.statsLabel = 'MY CODES',
    this.stats = const [],
    this.tiles = const [],
    this.shareLabel = 'Share',
    this.showShareButton = true,
    this.cardColor = const Color(0xFFFFFFFF),
    this.inkColor = const Color(0xFF2A2320),
    this.accentColor = const Color(0xFFA27A35),
    this.labelColor = const Color(0xFF8A5200),
    this.cardBuilder,
    this.delay = Duration.zero,
  });

  /// A short line above the card.
  final String? eyebrow;

  /// The small caption at the top of the card, such as "ALEX'S 2026".
  final String? owner;

  /// The card's title.
  final String headline;

  /// Label above [highlights].
  final String highlightsLabel;

  /// Numbered highlights in the card's left column. Three fit best.
  final List<WrappedListItem> highlights;

  /// Label above [stats].
  final String statsLabel;

  /// Label and value pairs in the card's right column.
  final List<WrappedSummaryStat> stats;

  /// Coloured tiles along the bottom of the card. Two fit best.
  final List<WrappedSummaryTile> tiles;

  /// Text of the share button.
  final String shareLabel;

  /// Whether the share button is shown under the card.
  final bool showShareButton;

  /// The card's fill.
  final Color cardColor;

  /// Main text colour on the card.
  final Color inkColor;

  /// Secondary text colour on the card.
  final Color accentColor;

  /// Colour of the small labels on the card.
  final Color labelColor;

  /// Wraps the finished card, for example to make it tilt and shine.
  final Widget Function(BuildContext context, Widget card)? cardBuilder;

  /// Time before the first element moves.
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    final theme = WrappedTheme.of(context);
    const ms = Duration(milliseconds: 1);
    Widget card = _Deal(delay: delay + ms * 300, child: _card(context, theme));
    final wrap = cardBuilder;
    if (wrap != null) card = wrap(context, card);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (eyebrow != null)
          RevealUp(
            delay: delay,
            child: Text(eyebrow!, style: theme.eyebrowStyle),
          ),
        const SizedBox(height: 17),
        card,
        if (showShareButton) ...[
          const SizedBox(height: 32),
          RevealUp(
            delay: delay + ms * 3400,
            child: Center(
              child: WrappedButton(
                label: shareLabel,
                icon: WrappedGlyph.share,
                height: 44,
                onPressed: () => context
                    .getInheritedWidgetOfExactType<WrappedStoryScope>()
                    ?.controller
                    .share(),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _card(BuildContext context, WrappedTheme theme) {
    const ms = Duration(milliseconds: 1);
    final body = theme.bodyStyle;
    final cap = body.copyWith(
      fontSize: 10.5,
      fontWeight: FontWeight.w600,
      color: labelColor,
    );
    final title = theme
        .headingStyle(15.5, color: inkColor)
        .copyWith(fontWeight: FontWeight.w500, letterSpacing: -0.5);
    final sub = body.copyWith(fontSize: 13, color: accentColor);
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x99000000),
            blurRadius: 50,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: inkColor),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (owner != null)
              Text(
                owner!,
                style: body.copyWith(
                  fontSize: 12,
                  color: const Color(0xFF5B5B5B),
                ),
              ),
            const SizedBox(height: 8),
            RevealWordByWord(
              headline,
              style: theme.headingStyle(25, color: inkColor),
              delay: delay + ms * 900,
            ),
            _GrowLine(delay: delay + ms * 1200, color: inkColor),
            if (highlights.isNotEmpty || stats.isNotEmpty)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (highlights.isNotEmpty)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(highlightsLabel, style: cap),
                          for (var i = 0; i < highlights.length; i++)
                            RevealSlide(
                              delay: delay + ms * 1500 + ms * 300 * i,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 34,
                                      child: Text(
                                        '${i + 1}',
                                        textAlign: TextAlign.center,
                                        style: theme.headingStyle(
                                          34,
                                          color: inkColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            highlights[i].title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: title,
                                          ),
                                          if (highlights[i].subtitle != null)
                                            Text(
                                              highlights[i].subtitle!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: sub,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (stats.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    SizedBox(
                      width: 108,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(statsLabel, style: cap),
                          for (var i = 0; i < stats.length; i++)
                            RevealUp(
                              delay: delay + ms * 1700 + ms * 200 * i,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 7),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(stats[i].label, style: sub),
                                    Text(
                                      stats[i].value,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: title,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            if (tiles.isNotEmpty) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < tiles.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: RevealPop(
                        delay: delay + ms * 2700 + ms * 200 * i,
                        child: _tile(theme, tiles[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tile(WrappedTheme theme, WrappedSummaryTile tile) {
    final radius = BorderRadius.circular(11);
    Widget box = Container(
      height: 86,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(color: tile.color, borderRadius: radius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tile.label,
            style: theme.bodyStyle.copyWith(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: tile.labelColor,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.topStart,
              child: Text(
                tile.value,
                style: theme.headingStyle(
                  tile.value.length > 10 ? 19 : 31,
                  color: tile.valueColor,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    if (tile.sheen) box = DiagonalSheen(borderRadius: radius, child: box);
    return box;
  }
}

/// The card dealing in: flipping up from below in perspective.
class _Deal extends StatefulWidget {
  const _Deal({required this.delay, required this.child});

  final Duration delay;
  final Widget child;

  @override
  State<_Deal> createState() => _DealState();
}

class _DealState extends WrappedMotionState<_Deal> {
  static const _duration = Duration(milliseconds: 1200);

  @override
  double? get settlesAt =>
      (widget.delay + _duration).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final t = progress(widget.delay, _duration, curve: WrappedCurves.ease);
    if (t >= 1) return widget.child;
    final inv = 1 - t;
    final scale = 0.8 + 0.2 * t;
    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 1 / 900)
      ..multiply(Matrix4.translationValues(0, 120 * inv, 0))
      ..multiply(Matrix4.rotationX(-70 * math.pi / 180 * inv))
      ..multiply(Matrix4.diagonal3Values(scale, scale, 1));
    return Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform(
        alignment: Alignment.topCenter,
        transform: matrix,
        child: widget.child,
      ),
    );
  }
}

/// A divider that grows from the leading edge.
class _GrowLine extends StatefulWidget {
  const _GrowLine({required this.delay, required this.color});

  final Duration delay;
  final Color color;

  @override
  State<_GrowLine> createState() => _GrowLineState();
}

class _GrowLineState extends WrappedMotionState<_GrowLine> {
  static const _duration = Duration(milliseconds: 900);

  @override
  double? get settlesAt =>
      (widget.delay + _duration).inMicroseconds /
      Duration.microsecondsPerSecond;

  @override
  Widget buildMotion(BuildContext context) {
    final t = progress(widget.delay, _duration, curve: WrappedCurves.ease);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 9, 0, 13),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: t,
          child: Container(height: 1, color: widget.color),
        ),
      ),
    );
  }
}
