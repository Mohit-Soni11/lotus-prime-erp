part of 'silver_purity_step.dart';

extension _SilverPurityStepSummary on _SilverPurityStepState {
  Widget _buildSidePanel() {
    final ctrl = widget.ctrl;

    return Container(
      decoration: SilverStockStyles.cardDecoration,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBadge(
                icon: Icons.inventory_2_rounded,
                color: SilverStockColors.brandSilver,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Silver Stock Summary',
                  style: GoogleFonts.manrope(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: SilverStockColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Available inventory grouped by silver grade with total fine weight.',
            style: GoogleFonts.inter(
              fontSize: 11,
              height: 1.5,
              color: SilverStockColors.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          ListenableBuilder(
            listenable: ctrl,
            builder: (_, __) {
              if (ctrl.isLoadingStockSummary) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SilverStockColors.brandSilver,
                      ),
                    ),
                  ),
                );
              }

              final groups = _stockGroups(ctrl.purityStockSummary);
              if (groups.every((group) => group.fineWeight <= 0)) {
                return _EmptyStockState();
              }

              return Column(
                children: groups
                    .where((group) => group.fineWeight > 0)
                    .map((group) => _StockGroupRow(group: group))
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: SilverStockColors.borderLight),
          const SizedBox(height: 16),
          Text(
            'Classification Rules',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: SilverStockColors.brandSilver,
            ),
          ),
          const SizedBox(height: 10),
          _guideline('999 Fine Silver is used for coins, bars and bullion.'),
          _guideline(
              '925 Sterling Silver is preferred for hallmarked jewellery.'),
          _guideline(
              '800 and 700 grades are used for idols, utensils and utility stock.'),
          _guideline(
              'Custom grades remain traceable as separate inventory groups.'),
          _guideline(
              'Use Mixed Silver Supplier Invoice for one supplier bill with multiple companies or purities.'),
        ],
      ),
    );
  }

  Widget _guideline(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: SilverStockColors.brandSilver,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: 11,
                height: 1.5,
                color: SilverStockColors.textBody,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_StockGroup> _stockGroups(Map<String, double> summary) {
    final groups = <_StockGroup>[
      const _StockGroup(
        label: '999 Fine Silver',
        description: '99.90% grade',
        icon: Icons.toll_rounded,
        color: Color(0xFF526677),
      ),
      const _StockGroup(
        label: '925 Sterling Silver',
        description: '92.50% grade',
        icon: Icons.verified_rounded,
        color: Color(0xFF647D8B),
      ),
      const _StockGroup(
        label: '800 Premium Silver',
        description: '80.00% grade',
        icon: Icons.auto_awesome_rounded,
        color: Color(0xFF72889A),
      ),
      const _StockGroup(
        label: '700 Utility Silver',
        description: '70.00% grade',
        icon: Icons.table_restaurant_rounded,
        color: Color(0xFF849AA8),
      ),
      const _StockGroup(
        label: '600 Lightweight Silver',
        description: '60.00% grade',
        icon: Icons.scale_rounded,
        color: Color(0xFF5F7583),
      ),
      const _StockGroup(
        label: 'Other',
        description: 'Needs review',
        icon: Icons.category_rounded,
        color: Color(0xFF64748B),
      ),
    ];

    final totals = {for (final group in groups) group.label: 0.0};
    for (final entry in summary.entries) {
      final percent = _extractPurityPercent(entry.key);
      final fineWeight = percent <= 0 ? 0.0 : entry.value * percent / 100.0;
      final bucket = _bucketFor(percent);
      totals[bucket] = (totals[bucket] ?? 0.0) + fineWeight;
    }

    return groups
        .map((group) => group.copyWith(fineWeight: totals[group.label] ?? 0.0))
        .toList(growable: false);
  }

  String _bucketFor(double percent) {
    if (percent >= 99.5) {
      return '999 Fine Silver';
    }
    if ((percent - 92.5).abs() <= 1.0) {
      return '925 Sterling Silver';
    }
    if (percent > 75.0) {
      return '800 Premium Silver';
    }
    if (percent > 60.0) {
      return '700 Utility Silver';
    }
    if (percent > 0) {
      return '600 Lightweight Silver';
    }
    return 'Other';
  }

  double _extractPurityPercent(String raw) {
    final value = raw.toUpperCase();
    final touchMatch =
        RegExp(r'(\d{1,3}(?:\.\d+)?)\s*%\s*TOUCH').firstMatch(value);
    if (touchMatch != null) {
      return double.tryParse(touchMatch.group(1) ?? '') ?? 0.0;
    }

    final percentMatches = RegExp(r'(\d{1,3}(?:\.\d+)?)\s*%')
        .allMatches(value)
        .toList(growable: false);
    if (percentMatches.isNotEmpty) {
      return double.tryParse(percentMatches.last.group(1) ?? '') ?? 0.0;
    }

    final codeMatch = RegExp(r'\b(999|925|800|700)\b').firstMatch(value);
    if (codeMatch != null) {
      final code = double.tryParse(codeMatch.group(1) ?? '');
      if (code != null) {
        return code / 10.0;
      }
    }

    final numericMatch = RegExp(r'\b(\d{2}(?:\.\d+)?)\b').firstMatch(value);
    if (numericMatch != null) {
      return double.tryParse(numericMatch.group(1) ?? '') ?? 0.0;
    }

    return 0.0;
  }
}
