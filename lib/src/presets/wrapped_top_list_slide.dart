import 'package:flutter/widgets.dart';

import '../models/wrapped_theme.dart';
import '../motion/reveal_text.dart';
import '../motion/sheen.dart';

/// One row of a [WrappedTopListSlide] or of the highlights on a
/// `WrappedSummaryCardSlide`.
@immutable
class WrappedListItem {
  /// Creates a row.
  const WrappedListItem({
    required this.title,
    this.subtitle,
    this.trailing,
    this.leading,
  });

  /// The main text, such as a song or place.
  final String title;

  /// A line under the title.
  final String? subtitle;

  /// Short text at the end of the row, such as "212 plays" or "Jun 26".
  final String? trailing;

  /// A widget before the text, such as album art. Replaces the rank number.
  final Widget? leading;
}

/// Content for a ranked list slide: top songs, places, workouts.
///
/// ```dart
/// WrappedTopListSlide(
///   eyebrow: 'ON REPEAT',
///   title: 'Your top | songs',
///   highlightIndex: 0,
///   items: const [
///     WrappedListItem(title: 'Golden Hour', subtitle: 'JVKE', trailing: '212'),
///     WrappedListItem(title: 'Flowers', subtitle: 'Miley Cyrus', trailing: '187'),
///   ],
/// )
/// ```
///
/// Rows slide in one after another. The row at [highlightIndex] is filled
/// with the theme's highlight colour and catches a sheen.
class WrappedTopListSlide extends StatelessWidget {
  /// Creates a ranked list.
  const WrappedTopListSlide({
    super.key,
    required this.items,
    this.eyebrow,
    this.title,
    this.highlightIndex,
    this.numbered = true,
    this.delay = Duration.zero,
    this.stagger = const Duration(milliseconds: 400),
    this.highlightColor = const Color(0xFFD97F0B),
    this.cardColor = const Color(0xD92A1D18),
    this.cardBorderColor = const Color(0x26FFE6C2),
  });

  /// The rows, best first.
  final List<WrappedListItem> items;

  /// A short line above the title.
  final String? eyebrow;

  /// The title. `|` breaks the line.
  final String? title;

  /// The row to highlight, or `null` for none.
  final int? highlightIndex;

  /// Whether rows without a `leading` widget show their rank.
  final bool numbered;

  /// Time before the first element moves.
  final Duration delay;

  /// Time between one row and the next.
  final Duration stagger;

  /// Fill of the highlighted row.
  final Color highlightColor;

  /// Fill of the other rows.
  final Color cardColor;

  /// Border of the other rows.
  final Color cardBorderColor;

  @override
  Widget build(BuildContext context) {
    final theme = WrappedTheme.of(context);
    const ms = Duration(milliseconds: 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (eyebrow != null)
          RevealUp(
            delay: delay,
            child: Text(eyebrow!, style: theme.eyebrowStyle),
          ),
        if (title != null) ...[
          const SizedBox(height: 6),
          RevealWordByWord(
            title!,
            style: theme.headingStyle(39),
            delay: delay + ms * 150,
          ),
        ],
        const SizedBox(height: 16),
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: RevealSlide(
              delay: delay + ms * 800 + stagger * i,
              child: _row(theme, i),
            ),
          ),
      ],
    );
  }

  Widget _row(WrappedTheme theme, int i) {
    final item = items[i];
    final hot = i == highlightIndex;
    final ink = hot ? const Color(0xFFFFFFFF) : theme.textColor;
    final sub = hot ? const Color(0xFFFFFFFF) : theme.mutedColor;
    final radius = BorderRadius.circular(12);
    Widget row = Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
      decoration: BoxDecoration(
        color: hot ? highlightColor : cardColor,
        borderRadius: radius,
        border: Border.all(color: hot ? highlightColor : cardBorderColor),
        boxShadow: hot
            ? [
                BoxShadow(
                  color: highlightColor.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          if (item.leading != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: item.leading!,
            )
          else if (numbered)
            SizedBox(
              width: 34,
              child: Text(
                '${i + 1}',
                style: theme.headingStyle(28, color: ink),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme
                      .headingStyle(19.5, color: ink)
                      .copyWith(fontWeight: FontWeight.w500),
                ),
                if (item.subtitle != null)
                  Text(
                    item.subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.labelStyle.copyWith(color: sub),
                  ),
              ],
            ),
          ),
          if (item.trailing != null)
            Text(
              item.trailing!,
              style: theme.labelStyle.copyWith(color: sub, fontSize: 12),
            ),
        ],
      ),
    );
    if (hot) row = DiagonalSheen(borderRadius: radius, child: row);
    return row;
  }
}
