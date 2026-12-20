part of 'customer_metal_purchase_report_metal_card.dart';

class _MetalMetricRail extends StatelessWidget {
  final List<_MetalMetric> metrics;

  const _MetalMetricRail({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 430) {
          const spacing = 10.0;
          final width = (constraints.maxWidth - spacing) / 2;
          return Wrap(
            spacing: spacing,
            runSpacing: 10,
            children: [
              for (final metric in metrics)
                SizedBox(
                  width: width,
                  child: _CompactMetricCell(metric: metric),
                ),
            ],
          );
        }

        return Row(
          children: [
            for (var index = 0; index < metrics.length; index++) ...[
              Expanded(child: _MetricCell(metric: metrics[index])),
              if (index != metrics.length - 1)
                Container(
                  width: 1,
                  height: 34,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: const Color(0xFFE5E7EB),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _MetricCell extends StatelessWidget {
  final _MetalMetric metric;

  const _MetricCell({required this.metric});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          metric.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            metric.value,
            style: GoogleFonts.manrope(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: metric.valueColor ?? PurchaseEntryColors.textMain,
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactMetricCell extends StatelessWidget {
  final _MetalMetric metric;

  const _CompactMetricCell({required this.metric});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 58),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: _MetricCell(metric: metric),
    );
  }
}

class _MetalCardFooter extends StatelessWidget {
  final int entryCount;
  final int customerCount;
  final Color accent;
  final Color tint;
  final VoidCallback onOpenCheckout;

  const _MetalCardFooter({
    required this.entryCount,
    required this.customerCount,
    required this.accent,
    required this.tint,
    required this.onOpenCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.16),
        border: const Border(top: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final metrics = Wrap(
            spacing: 18,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _FooterMetric(
                icon: Icons.receipt_long_rounded,
                label: _countLabel(entryCount, 'line'),
                accent: accent,
              ),
              _FooterMetric(
                icon: Icons.groups_2_rounded,
                label: _countLabel(customerCount, 'seller'),
                accent: accent,
              ),
            ],
          );
          final checkoutButton = _CheckoutButton(
            accent: accent,
            onPressed: onOpenCheckout,
          );

          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                metrics,
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: checkoutButton,
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: metrics),
              const SizedBox(width: 12),
              checkoutButton,
            ],
          );
        },
      ),
    );
  }

  String _countLabel(int count, String noun) {
    return '$count ${count == 1 ? noun : '${noun}s'}';
  }
}

class _CheckoutButton extends StatelessWidget {
  final Color accent;
  final VoidCallback onPressed;

  const _CheckoutButton({
    required this.accent,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.local_fire_department_rounded, size: 17),
      label: const Text('Checkout to Melting'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(180, 38),
        foregroundColor: Colors.black,
        backgroundColor: Colors.white,
        side: BorderSide(color: accent.withValues(alpha: 0.38)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        textStyle: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _FooterMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accent;

  const _FooterMetric({
    required this.icon,
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: accent),
        const SizedBox(width: 7),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            color: PurchaseEntryColors.textMain,
          ),
        ),
      ],
    );
  }
}

class _MetalMetric {
  final String label;
  final String value;
  final Color? valueColor;

  const _MetalMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });
}
