part of 'day_book_screen.dart';

class _Reveal extends StatelessWidget {
  final int delay;
  final Widget child;

  const _Reveal({required this.delay, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: Opacity(opacity: value, child: child),
        );
      },
      child: child,
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => const SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: _SkeletonColumn(),
      );
}

class _SkeletonColumn extends StatefulWidget {
  const _SkeletonColumn();

  @override
  State<_SkeletonColumn> createState() => _SkeletonColumnState();
}

class _SkeletonColumnState extends State<_SkeletonColumn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final color = Color.lerp(
          DayBookColors.bodyBorder,
          DayBookColors.bodySubtle,
          _controller.value,
        )!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SkeletonBlock(height: 44, width: 180, color: color),
            const SizedBox(height: 14),
            _SkeletonBlock(
              height: 108,
              color: color,
            ),
            const SizedBox(height: 12),
            _SkeletonBlock(height: 180, color: color),
            const SizedBox(height: 12),
            _SkeletonBlock(height: 260, color: color),
          ],
        );
      },
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  final double height;
  final double? width;
  final Color color;

  const _SkeletonBlock({
    required this.height,
    required this.color,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: width ?? double.infinity,
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: DayBookColors.negativeSoft,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: DayBookColors.negativeBorder),
                ),
                child: const Icon(
                  DayBookIcons.error,
                  color: DayBookColors.negative,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                DayBookStrings.errorTitle,
                style: DayBookStyles.sectionTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                message,
                style: DayBookStyles.sectionSubtitle,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(DayBookIcons.refresh, size: 17),
                label: const Text(DayBookStrings.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: DayBookColors.bodySubtle,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: DayBookColors.bodyBorder),
              ),
              child: const Icon(
                DayBookIcons.module,
                color: DayBookColors.textMuted,
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              DayBookStrings.noDataTitle,
              style: DayBookStyles.sectionTitle,
            ),
            const SizedBox(height: 5),
            Text(
              DayBookStrings.noDataSubtitle,
              style: DayBookStyles.sectionSubtitle,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
