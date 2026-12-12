import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

enum AppNoticeTone { success, error, warning, info }

abstract final class AppNotice {
  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context, {
    required Widget content,
    AppNoticeTone tone = AppNoticeTone.info,
    Duration duration = const Duration(seconds: 4),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    hide();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AppNoticeCard(
        content: content,
        tone: tone,
        duration: duration,
        onDismiss: () {
          if (_activeEntry == entry) hide();
        },
      ),
    );
    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(duration, () {
      if (_activeEntry == entry) hide();
    });
  }

  static void hide() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _activeEntry?.remove();
    _activeEntry = null;
  }

  static AppNoticeTone toneFor(Widget content) {
    final message = switch (content) {
      Text text => text.data ?? text.textSpan?.toPlainText() ?? '',
      RichText richText => richText.text.toPlainText(),
      _ => '',
    };
    final normalized = message.toLowerCase();
    if (RegExp(r'failed|could not|unable|error|not found|not available|cannot')
        .hasMatch(normalized)) {
      return AppNoticeTone.error;
    }
    if (RegExp(r'select|enter|please|missing|invalid|already|required|use ')
        .hasMatch(normalized)) {
      return AppNoticeTone.warning;
    }
    if (RegExp(
            r'saved|downloaded|completed|assigned|updated|added|created|exported')
        .hasMatch(normalized)) {
      return AppNoticeTone.success;
    }
    return AppNoticeTone.info;
  }
}

class AppNoticeMessenger {
  const AppNoticeMessenger._(this.context);

  final BuildContext context;

  static AppNoticeMessenger of(BuildContext context) =>
      AppNoticeMessenger._(context);

  void showSnackBar(SnackBar snackBar) {
    AppNotice.show(
      context,
      content: snackBar.content,
      tone: AppNotice.toneFor(snackBar.content),
      duration: snackBar.duration,
    );
  }

  void hideCurrentSnackBar() => AppNotice.hide();
}

class _AppNoticeCard extends StatelessWidget {
  const _AppNoticeCard({
    required this.content,
    required this.tone,
    required this.duration,
    required this.onDismiss,
  });

  final Widget content;
  final AppNoticeTone tone;
  final Duration duration;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = _NoticePalette.forTone(tone);
    final availableWidth = MediaQuery.sizeOf(context).width;
    final topInset = MediaQuery.paddingOf(context).top;
    return Positioned(
      top: topInset + 104,
      right: 20,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: math.max(0, math.min(420, availableWidth - 40))),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          builder: (_, progress, child) => Opacity(
            opacity: progress,
            child: Transform.translate(
              offset: Offset(28 * (1 - progress), -8 * (1 - progress)),
              child: child,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26000000),
                    blurRadius: 24,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 13, 9, 13),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(palette.icon,
                              color: palette.accent, size: 20),
                        ),
                        const SizedBox(width: 11),
                        Flexible(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(palette.title,
                                  style: const TextStyle(
                                    color: Color(0xFF111827),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  )),
                              const SizedBox(height: 2),
                              DefaultTextStyle.merge(
                                style: const TextStyle(
                                  color: Color(0xFF253044),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  height: 1.3,
                                ),
                                child: content,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        IconButton(
                          onPressed: onDismiss,
                          tooltip: 'Dismiss notification',
                          icon: const Icon(Icons.close_rounded, size: 17),
                          color: const Color(0xFF526078),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1, end: 0),
                    duration: duration,
                    builder: (_, remaining, __) => Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: remaining.clamp(0, 1),
                        child: SizedBox(
                            height: 3,
                            child: ColoredBox(color: palette.accent)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticePalette {
  const _NoticePalette(
      this.title, this.icon, this.accent, this.surface, this.border);

  final String title;
  final IconData icon;
  final Color accent;
  final Color surface;
  final Color border;

  static _NoticePalette forTone(AppNoticeTone tone) => switch (tone) {
        AppNoticeTone.success => const _NoticePalette(
            'Success',
            Icons.check_circle_outline,
            Color(0xFF009E72),
            Color(0xFFF4FFFA),
            Color(0xFFBCE9D5)),
        AppNoticeTone.error => const _NoticePalette(
            'Action failed',
            Icons.error_outline,
            Color(0xFFD92D20),
            Color(0xFFFFF7F6),
            Color(0xFFF3C5C0)),
        AppNoticeTone.warning => const _NoticePalette(
            'Needs attention',
            Icons.warning_amber_rounded,
            Color(0xFFB78100),
            Color(0xFFFFFBF0),
            Color(0xFFF0DCA3)),
        AppNoticeTone.info => const _NoticePalette(
            'Notice',
            Icons.info_outline_rounded,
            Color(0xFF3478D4),
            Color(0xFFF5F9FF),
            Color(0xFFC7DBF4)),
      };
}
