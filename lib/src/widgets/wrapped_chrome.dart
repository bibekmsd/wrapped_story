import 'package:flutter/widgets.dart';

import '../controller/wrapped_controller.dart';
import '../models/wrapped_theme.dart';
import '../motion/motion_state.dart';
import '../motion/sheen.dart';
import 'wrapped_scope.dart';

/// Simple line icons drawn by [WrappedIcon], so stories need no icon font.
enum WrappedGlyph {
  /// An arrow pointing forward.
  arrowForward,

  /// An arrow leaving a tray.
  share,

  /// A cross.
  close,

  /// A chevron pointing down.
  chevronDown,

  /// A speaker with sound waves.
  volumeOn,

  /// A crossed-out speaker.
  volumeOff,

  /// A check mark.
  check,

  /// A plus sign.
  plus,
}

/// A line icon from [WrappedGlyph], drawn with paths.
class WrappedIcon extends StatelessWidget {
  /// Creates an icon.
  const WrappedIcon(
    this.glyph, {
    super.key,
    this.size = 16,
    this.color,
    this.strokeWidth = 1.8,
  });

  /// Which icon.
  final WrappedGlyph glyph;

  /// Width and height.
  final double size;

  /// Stroke colour, or `null` for the surrounding text colour.
  final Color? color;

  /// Stroke width at a 16-unit icon size.
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final color =
        this.color ??
        DefaultTextStyle.of(context).style.color ??
        const Color(0xFFFFFFFF);
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _GlyphPainter(glyph, color, strokeWidth),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color, this.strokeWidth);

  final WrappedGlyph glyph;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 16, size.height / 16);
    final p = Path();
    switch (glyph) {
      case WrappedGlyph.arrowForward:
        p
          ..moveTo(1, 8)
          ..lineTo(15, 8)
          ..moveTo(10, 3.5)
          ..lineTo(15, 8)
          ..lineTo(10, 12.5);
      case WrappedGlyph.share:
        p
          ..moveTo(8, 10)
          ..lineTo(8, 1)
          ..moveTo(4.5, 4.5)
          ..lineTo(8, 1)
          ..lineTo(11.5, 4.5)
          ..moveTo(1, 10)
          ..lineTo(1, 13.5)
          ..quadraticBezierTo(1, 15, 2.5, 15)
          ..lineTo(13.5, 15)
          ..quadraticBezierTo(15, 15, 15, 13.5)
          ..lineTo(15, 10);
      case WrappedGlyph.close:
        p
          ..moveTo(2, 2)
          ..lineTo(14, 14)
          ..moveTo(14, 2)
          ..lineTo(2, 14);
      case WrappedGlyph.chevronDown:
        p
          ..moveTo(1.5, 4.5)
          ..lineTo(8, 11)
          ..lineTo(14.5, 4.5);
      case WrappedGlyph.volumeOn:
      case WrappedGlyph.volumeOff:
        p
          ..moveTo(1.5, 6)
          ..lineTo(4.5, 6)
          ..lineTo(8.5, 2.5)
          ..lineTo(8.5, 13.5)
          ..lineTo(4.5, 10)
          ..lineTo(1.5, 10)
          ..close();
        if (glyph == WrappedGlyph.volumeOn) {
          p
            ..moveTo(11, 5.5)
            ..quadraticBezierTo(12.5, 8, 11, 10.5)
            ..moveTo(13, 3.5)
            ..quadraticBezierTo(16, 8, 13, 12.5);
        } else {
          p
            ..moveTo(11, 5.5)
            ..lineTo(15, 10.5)
            ..moveTo(15, 5.5)
            ..lineTo(11, 10.5);
        }
      case WrappedGlyph.check:
        p
          ..moveTo(2, 8.5)
          ..lineTo(6.5, 13)
          ..lineTo(14.5, 3.5);
      case WrappedGlyph.plus:
        p
          ..moveTo(8, 1)
          ..lineTo(8, 15)
          ..moveTo(1, 8)
          ..lineTo(15, 8);
    }
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.strokeWidth != strokeWidth;
}

/// The look of a [WrappedButton].
enum WrappedButtonStyle {
  /// A filled pill in the theme's highlight colour, for the main action.
  cta,

  /// A dark translucent pill, like the footer buttons.
  glass,

  /// Text in the accent colour with no fill, like "Tap to begin".
  text,
}

/// A button for slides, built without Material so it fits any app.
///
/// It can do any of these when pressed, in this order: call [onPressed],
/// send [action] to `WrappedStoryView.onAction`, burst confetti from itself
/// ([burst]), and go to the next slide ([next]).
///
/// ```dart
/// WrappedButton(
///   label: 'Get my 2027 set',
///   action: 'checkout',
///   burst: true,
/// )
/// ```
///
/// Taps on it never move the story. It is focusable, and Enter or Space
/// presses it.
class WrappedButton extends StatefulWidget {
  /// Creates a button.
  const WrappedButton({
    super.key,
    this.label,
    this.child,
    this.icon,
    this.onPressed,
    this.action,
    this.payload,
    this.burst = false,
    this.next = false,
    this.style = WrappedButtonStyle.cta,
    this.sheen,
    this.expand = false,
    this.height = 50,
    this.semanticLabel,
  }) : assert(label != null || child != null || icon != null);

  /// The button's text.
  final String? label;

  /// Content instead of [label].
  final Widget? child;

  /// An icon after the label.
  final WrappedGlyph? icon;

  /// Called when pressed.
  final VoidCallback? onPressed;

  /// The action sent to `WrappedStoryView.onAction` when pressed.
  final String? action;

  /// Data sent with [action].
  final Object? payload;

  /// Whether pressing bursts confetti from the button and pulses the glow.
  final bool burst;

  /// Whether pressing goes to the next slide.
  final bool next;

  /// The look.
  final WrappedButtonStyle style;

  /// Whether a sheen sweeps across it. Defaults to on for
  /// [WrappedButtonStyle.cta].
  final bool? sheen;

  /// Whether it fills the available width.
  final bool expand;

  /// Height for [WrappedButtonStyle.cta] and [WrappedButtonStyle.glass].
  final double height;

  /// Read by screen readers instead of [label].
  final String? semanticLabel;

  @override
  State<WrappedButton> createState() => _WrappedButtonState();
}

class _WrappedButtonState extends State<WrappedButton> {
  bool _down = false;
  bool _focused = false;

  void _press() {
    widget.onPressed?.call();
    final controller = context
        .getInheritedWidgetOfExactType<WrappedStoryScope>()
        ?.controller;
    if (controller == null) return;
    final action = widget.action;
    if (action != null) controller.emit(action, payload: widget.payload);
    if (widget.burst) controller.burstFrom(context);
    if (widget.next) controller.next();
  }

  @override
  Widget build(BuildContext context) {
    final theme = WrappedTheme.of(context);
    final style = widget.style;
    final fg = switch (style) {
      WrappedButtonStyle.cta => theme.onHighlightColor,
      WrappedButtonStyle.glass => theme.chrome.glassContentColor,
      WrappedButtonStyle.text => theme.accentColor,
    };
    final label = widget.label;
    Widget content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.child != null) Flexible(child: widget.child!),
        if (label != null)
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.bodyStyle.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (widget.icon != null) ...[
          if (label != null || widget.child != null) const SizedBox(width: 9),
          WrappedIcon(widget.icon!, size: 15, color: fg),
        ],
      ],
    );
    content = DefaultTextStyle.merge(
      style: TextStyle(color: fg),
      child: content,
    );
    final radius = BorderRadius.circular(widget.height / 2);
    if (style != WrappedButtonStyle.text) {
      content = Container(
        height: widget.height,
        padding: const EdgeInsets.symmetric(horizontal: 19),
        decoration: BoxDecoration(
          color: style == WrappedButtonStyle.cta
              ? theme.highlightColor
              : theme.chrome.glassColor,
          borderRadius: radius,
          border: Border.all(
            color: style == WrappedButtonStyle.cta
                ? theme.highlightColor
                : theme.chrome.glassBorderColor,
          ),
        ),
        alignment: Alignment.center,
        child: content,
      );
      if (widget.sheen ?? style == WrappedButtonStyle.cta) {
        content = DiagonalSheen(borderRadius: radius, child: content);
      }
    } else {
      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
        child: content,
      );
    }
    if (_focused) {
      content = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: theme.highlightColor, width: 3),
        ),
        child: content,
      );
    }
    return Semantics(
      button: true,
      label: widget.semanticLabel ?? label,
      excludeSemantics: widget.semanticLabel != null || label != null,
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _press();
              return null;
            },
          ),
        },
        mouseCursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _down = true),
          onTapCancel: () => setState(() => _down = false),
          onTapUp: (_) => setState(() => _down = false),
          onTap: _press,
          child: AnimatedScale(
            scale: _down ? 0.94 : 1,
            duration: const Duration(milliseconds: 200),
            curve: WrappedCurves.ease,
            child: content,
          ),
        ),
      ),
    );
  }
}

/// A round translucent footer button. Used by the story's chrome.
class WrappedGlassIconButton extends StatelessWidget {
  /// Creates a round button.
  const WrappedGlassIconButton({
    super.key,
    required this.glyph,
    required this.label,
    required this.onPressed,
    this.size = 44,
  });

  /// The icon.
  final WrappedGlyph glyph;

  /// Read by screen readers.
  final String label;

  /// Called when pressed.
  final VoidCallback onPressed;

  /// Diameter.
  final double size;

  @override
  Widget build(BuildContext context) {
    final chrome = WrappedTheme.of(context).chrome;
    return Semantics(
      button: true,
      label: label,
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onPressed();
              return null;
            },
          ),
        },
        mouseCursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: chrome.glassColor,
              border: Border.all(color: chrome.glassBorderColor),
            ),
            alignment: Alignment.center,
            child: WrappedIcon(
              glyph,
              size: 15,
              color: chrome.glassContentColor,
              strokeWidth: 2.2,
            ),
          ),
        ),
      ),
    );
  }
}

/// Builds a share button in place of the built-in one. Call [share] when it
/// is pressed: it runs `WrappedStoryView.onShare`, where any share package
/// can send the image from `controller.captureCurrentSlide()`.
typedef WrappedShareButtonBuilder =
    Widget Function(BuildContext context, VoidCallback share);

/// What a custom footer needs to know about the current slide.
@immutable
class WrappedFooterDetails {
  /// Creates footer details.
  const WrappedFooterDetails({
    required this.controller,
    required this.index,
    required this.count,
    required this.shareable,
    required this.hasSound,
  });

  /// The story's controller: `share`, `openOverview`, `toggleMute`,
  /// `next`, `previous` and the rest.
  final WrappedController controller;

  /// The current slide's index.
  final int index;

  /// How many slides there are.
  final int count;

  /// Whether the current slide may be shared (`WrappedSlide.shareable`).
  final bool shareable;

  /// Whether the current slide has sound (`WrappedSlide.hasSound`).
  final bool hasSound;
}

/// Builds the whole footer in place of the built-in one. It is laid out
/// 18 design units in from the sides and 14 up from the bottom.
typedef WrappedFooterBuilder =
    Widget Function(BuildContext context, WrappedFooterDetails details);

/// The footer of a story: overview button, mute and share. Not exported.
class WrappedFooter extends StatelessWidget {
  /// Creates the footer.
  const WrappedFooter({
    super.key,
    required this.controller,
    required this.shareable,
    required this.hasSound,
    this.shareButtonBuilder,
  });

  /// Builds the share button in place of the built-in one.
  final WrappedShareButtonBuilder? shareButtonBuilder;

  /// The story's controller.
  final WrappedController controller;

  /// Whether the current slide shows the share button.
  final bool shareable;

  /// Whether the current slide shows the mute button.
  final bool hasSound;

  @override
  Widget build(BuildContext context) {
    final theme = WrappedTheme.of(context);
    final chrome = theme.chrome;
    final labels = theme.labels;
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          if (chrome.showOverviewButton)
            WrappedGlassIconButton(
              glyph: WrappedGlyph.chevronDown,
              label: labels.overview,
              onPressed: controller.openOverview,
            ),
          const Spacer(),
          if (chrome.showMuteButton && hasSound) ...[
            WrappedGlassIconButton(
              glyph: controller.isMuted
                  ? WrappedGlyph.volumeOff
                  : WrappedGlyph.volumeOn,
              label: controller.isMuted ? labels.unmute : labels.mute,
              onPressed: controller.toggleMute,
            ),
            const SizedBox(width: 10),
          ],
          if (chrome.showShareButton && shareable)
            shareButtonBuilder?.call(context, controller.share) ??
                WrappedButton(
                  label: labels.share,
                  icon: WrappedGlyph.share,
                  style: WrappedButtonStyle.glass,
                  height: 42,
                  sheen: false,
                  onPressed: controller.share,
                ),
        ],
      ),
    );
  }
}

/// A short message above the footer. Not exported.
class WrappedToast extends StatelessWidget {
  /// Creates a toast.
  const WrappedToast({super.key, required this.message});

  /// The message, or `null` when hidden.
  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = WrappedTheme.of(context);
    final visible = message != null;
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: visible ? 1 : 0,
        duration: const Duration(milliseconds: 300),
        curve: WrappedCurves.ease,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 0.3),
          duration: const Duration(milliseconds: 300),
          curve: WrappedCurves.ease,
          child: Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
              decoration: BoxDecoration(
                color: theme.chrome.toastColor,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                message ?? '',
                style: theme.bodyStyle.copyWith(
                  fontSize: 14,
                  color: theme.chrome.toastTextColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The grid of every slide, to jump anywhere. Not exported.
class WrappedOverviewGrid extends StatelessWidget {
  /// Creates the grid.
  const WrappedOverviewGrid({
    super.key,
    required this.titles,
    required this.current,
    required this.onSelect,
    required this.onClose,
  });

  /// Each slide's title.
  final List<String> titles;

  /// Index of the current slide.
  final int current;

  /// Called with the chosen slide.
  final ValueChanged<int> onSelect;

  /// Called to close the grid.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = WrappedTheme.of(context);
    final chrome = theme.chrome;
    final labels = theme.labels;
    return ColoredBox(
      color: chrome.overviewColor,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        labels.overviewTitle,
                        style: theme.headingStyle(28),
                      ),
                    ),
                  ),
                  WrappedGlassIconButton(
                    glyph: WrappedGlyph.close,
                    label: labels.close,
                    onPressed: onClose,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.only(bottom: 40),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 170,
                    mainAxisExtent: 96,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: titles.length,
                  itemBuilder: (context, i) {
                    final isCurrent = i == current;
                    final color = isCurrent
                        ? const Color(0xFFFFFFFF)
                        : chrome.glassContentColor;
                    return Semantics(
                      button: true,
                      selected: isCurrent,
                      label: labels.slide(i, titles.length, titles[i]),
                      excludeSemantics: true,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(i),
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? chrome.overviewCurrentColor
                                : chrome.glassColor,
                            border: Border.all(color: chrome.glassBorderColor),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${i + 1}',
                                style: theme.bodyStyle.copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                titles[i],
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.headingStyle(19, color: color),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
