import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme_tokens.dart';

/// Moving through a [SequenceReader] from a page or a bar.
class SequenceReaderNav {
  const SequenceReaderNav._(this._state);

  final _SequenceReaderState _state;

  /// The page on screen; [count] when the finish page shows.
  int get index => _state._index;
  int get count => _state.widget.itemCount;
  bool get isFirst => index == 0;
  bool get isLast => index >= count - 1;
  bool get onFinish => index >= count;

  void next() => _state._goTo(index + 1);
  void previous() => _state._goTo(index - 1);
  void goTo(int page) => _state._goTo(page);
}

/// Moves a [SequenceReader] from outside its builders (for example after
/// a delay), and tells which page is on screen.
class SequenceReaderController {
  _SequenceReaderState? _state;

  /// The page on screen; the item count when the finish page shows.
  int get index => _state?._index ?? 0;

  void goTo(int page) => _state?._goTo(page);
  void next() => goTo(index + 1);
}

/// The one-after-another reader of the app (the owner, 2026-12-18): one
/// item a page, full screen, moved by a swipe, a tap or the bar. Quran story
/// mode, dua search results, the routine dua reader and the routine dhikr
/// session use it.
///
/// - [axis]: vertical (swipe up for the next, like reels) unless a caller
///   wants sideways.
/// - A page taller than the screen scrolls; pulling on past its end moves
///   to the next page, past its start to the one before.
/// - [tapToAdvance]: a tap on the page opens the next one. Leave it off for
///   pages with their own buttons.
/// - [finishBuilder]: an extra last page after the items.
/// - [progressBuilder]: what shows under the top bar in place of the thin
///   progress line (dots, a notice); it gets the page on screen, which is
///   the item count on the finish page.
class SequenceReader extends StatefulWidget {
  const SequenceReader({
    required this.itemCount,
    required this.pageBuilder,
    required this.title,
    this.initialIndex = 0,
    this.axis = Axis.vertical,
    this.tapToAdvance = false,
    this.positionLabel,
    this.finishPositionLabel,
    this.subtitleBuilder,
    this.progressBuilder,
    this.controller,
    this.accent,
    this.bottomBuilder,
    this.finishBuilder,
    this.onPageChanged,
    this.actions = const [],
    super.key,
  });

  final int itemCount;
  final Widget Function(BuildContext context, int index) pageBuilder;
  final String title;
  final int initialIndex;
  final Axis axis;
  final bool tapToAdvance;

  /// "৩/১২" on the right of the top bar; null for none.
  final String Function(int index)? positionLabel;

  /// The same place on the finish page ("৫/৭ done"); null for none.
  final String? finishPositionLabel;

  final Widget Function(BuildContext context, int index)? progressBuilder;
  final SequenceReaderController? controller;

  /// The colour of the position label and the progress line; the theme's
  /// primary accent when null.
  final Color? accent;

  /// A line under the title, for the page on screen.
  final String Function(int index)? subtitleBuilder;
  final Widget Function(BuildContext context, SequenceReaderNav nav)?
  bottomBuilder;
  final Widget Function(BuildContext context, SequenceReaderNav nav)?
  finishBuilder;
  final ValueChanged<int>? onPageChanged;
  final List<Widget> actions;

  @override
  State<SequenceReader> createState() => _SequenceReaderState();
}

class _SequenceReaderState extends State<SequenceReader> {
  late final PageController _pages;
  late int _index;

  /// Overscroll gathered in one drag past a page's end.
  double _pull = 0;
  static const _pullToMove = 72.0;

  int get _pageCount =>
      widget.itemCount + (widget.finishBuilder == null ? 0 : 1);

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, _pageCount - 1);
    _pages = PageController(initialPage: _index);
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(SequenceReader old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      if (old.controller?._state == this) old.controller?._state = null;
      widget.controller?._state = this;
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller?._state = null;
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    if (page < 0 || page >= _pageCount || !_pages.hasClients) return;
    HapticFeedback.selectionClick();
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  /// A page's own scroll pulled on past its end moves the reader.
  bool _onInnerScroll(ScrollNotification n) {
    // Depth 0 is the PageView itself; 1 is a page's own scroll.
    if (n.depth != 1 || n.metrics.axis != widget.axis) return false;
    if (n is ScrollStartNotification) _pull = 0;
    if (n is OverscrollNotification && n.dragDetails != null) {
      _pull += n.overscroll;
      if (_pull > _pullToMove) {
        _pull = double.negativeInfinity;
        _goTo(_index + 1);
      } else if (_pull < -_pullToMove) {
        _pull = double.infinity;
        _goTo(_index - 1);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final nav = SequenceReaderNav._(this);
    final onItem = _index < widget.itemCount;
    final subtitle = onItem ? widget.subtitleBuilder?.call(_index) : null;
    final position = onItem
        ? widget.positionLabel?.call(_index)
        : widget.finishPositionLabel;

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xs,
                AppSpacing.xs,
                AppSpacing.md,
                0,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: tokens.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  ...widget.actions,
                  if (position != null)
                    Text(
                      position,
                      style: textTheme.titleSmall?.copyWith(
                        color: widget.accent ?? tokens.primaryAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
            if (widget.progressBuilder != null)
              widget.progressBuilder!(context, _index)
            else if (widget.itemCount > 1)
              LinearProgressIndicator(
                value: ((_index + 1) / widget.itemCount).clamp(0.0, 1.0),
                minHeight: 2,
                color: widget.accent ?? tokens.primaryAccent,
                backgroundColor: tokens.borderColor,
              ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: _onInnerScroll,
                child: PageView.builder(
                  controller: _pages,
                  scrollDirection: widget.axis,
                  itemCount: _pageCount,
                  onPageChanged: (page) {
                    setState(() => _index = page);
                    if (page < widget.itemCount) {
                      widget.onPageChanged?.call(page);
                    }
                  },
                  itemBuilder: (context, page) {
                    if (page >= widget.itemCount) {
                      return widget.finishBuilder!(context, nav);
                    }
                    final child = widget.pageBuilder(context, page);
                    if (!widget.tapToAdvance) return child;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _goTo(page + 1),
                      child: child,
                    );
                  },
                ),
              ),
            ),
            ?widget.bottomBuilder?.call(context, nav),
          ],
        ),
      ),
    );
  }
}

/// ‹  [label]  › under a [SequenceReader], with up/down arrows when the
/// reader moves vertically.
class SequenceReaderBar extends StatelessWidget {
  const SequenceReaderBar({
    required this.nav,
    required this.axis,
    required this.previousTooltip,
    required this.nextTooltip,
    this.label,
    this.hint,
    super.key,
  });

  final SequenceReaderNav nav;
  final Axis axis;
  final String previousTooltip;
  final String nextTooltip;

  /// The middle button's words; null for arrows only.
  final String? label;

  /// A short line above the buttons ("পরের: …").
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final vertical = axis == Axis.vertical;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        border: Border(top: BorderSide(color: tokens.borderColor)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Text(
                  hint!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ),
            Row(
              children: [
                IconButton.outlined(
                  tooltip: previousTooltip,
                  onPressed: nav.isFirst ? null : nav.previous,
                  icon: Icon(
                    vertical
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.chevron_left_rounded,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: label == null
                      ? const SizedBox.shrink()
                      : FilledButton(
                          onPressed: nav.next,
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.primaryAccent,
                            minimumSize: const Size.fromHeight(52),
                          ),
                          child: Text(
                            label!,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.outlined(
                  tooltip: nextTooltip,
                  onPressed: nav.onFinish ? null : nav.next,
                  icon: Icon(
                    vertical
                        ? Icons.keyboard_arrow_down_rounded
                        : Icons.chevron_right_rounded,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One dot per item under a [SequenceReader]'s top bar: done ones in the
/// success colour, the one on screen long in [accent]. Shown for 2-15
/// items; nothing otherwise.
class SequenceReaderDots extends StatelessWidget {
  const SequenceReaderDots({
    required this.index,
    required this.done,
    required this.accent,
    super.key,
  });

  final int index;
  final List<bool> done;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final count = done.length;
    if (count < 2 || count > 15) return const SizedBox.shrink();
    final tokens = context.tokens;
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == index ? 18 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == index
                      ? accent
                      : done[i]
                      ? tokens.successColor
                      : tokens.borderColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
