part of 'gold_purity_step.dart';

extension _GoldPurityStepProfiles on _GoldPurityStepState {
  Widget _buildSidePanel() {
    final ctrl = widget.ctrl;

    return Container(
      decoration: GoldStockStyles.cardDecoration,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconBadge(
                icon: Icons.inventory_2_rounded,
                color: GoldStockColors.brandGold,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Gold Stock Summary',
                  style: _titleStyle(16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Available inventory grouped by business grade with total fine weight.',
            style: _bodyStyle(12),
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
                        color: GoldStockColors.brandGold,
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
          const Divider(height: 1, color: GoldStockColors.borderLight),
          const SizedBox(height: 16),
          Text(
            'Classification Rules',
            style: _titleStyle(14).copyWith(color: GoldStockColors.brandGold),
          ),
          const SizedBox(height: 10),
          _guideline('24KT: 999 fine gold, coins and bullion.'),
          _guideline('22KT: 916 hallmarked jewellery stock.'),
          _guideline(
              '18KT and 14KT: studded, diamond and lightweight articles.'),
          _guideline(
              'Custom karat, hallmark or percentage grades remain traceable.'),
        ],
      ),
    );
  }

  Future<void> _createCustomProfile() async {
    final profile = await _catalog.createCustomProfile(
      name: _customNameCtrl.text,
      karatText: _customKaratCtrl.text,
      hallmarkText: _customHallmarkCtrl.text,
      purityPercentText: _customPercentCtrl.text,
      description: _customDescriptionCtrl.text,
    );

    if (!mounted) {
      return;
    }

    if (profile == null) {
      _updateView(() {
        _customError =
            'Enter a profile name and a valid karat, hallmark or purity percent.';
      });
      return;
    }

    widget.ctrl.setPurity(profile.displayValue);
    _customNameCtrl.clear();
    _customKaratCtrl.clear();
    _customHallmarkCtrl.clear();
    _customPercentCtrl.clear();
    _customDescriptionCtrl.clear();
    _updateView(() {
      _showCustomBuilder = false;
      _customError = null;
    });
  }

  bool _isSelected(GoldPurityProfile profile) {
    return widget.ctrl.purityDisplay.trim().toUpperCase() ==
        profile.displayValue.trim().toUpperCase();
  }

  Color _toneFor(GoldPurityProfile profile) {
    final percent = profile.purityPercent;
    if (profile.isCustom) {
      return const Color(0xFF705624);
    }
    if (percent >= 99) {
      return const Color(0xFFD4AF37);
    }
    if (percent >= 90) {
      return const Color(0xFFB88718);
    }
    if (percent >= 73) {
      return const Color(0xFFA87915);
    }
    if (percent >= 56) {
      return const Color(0xFFC28D2C);
    }
    return const Color(0xFF8C6718);
  }

  IconData _iconFor(GoldPurityProfile profile) {
    final percent = profile.purityPercent;
    if (profile.isCustom) {
      return Icons.edit_rounded;
    }
    if (percent >= 99) {
      return Icons.toll_rounded;
    }
    if (percent >= 90) {
      return Icons.verified_rounded;
    }
    if (percent >= 73) {
      return Icons.diamond_rounded;
    }
    if (percent >= 56) {
      return Icons.scale_rounded;
    }
    return GoldStockIcons.stockModule;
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
            margin: const EdgeInsets.only(top: 7),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: GoldStockColors.brandGold,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: _bodyStyle(12)),
          ),
        ],
      ),
    );
  }

  List<_StockGroup> _stockGroups(Map<String, double> summary) {
    final groups = <_StockGroup>[
      const _StockGroup(
        label: '24KT Fine Gold',
        description: '999 fine grade',
        icon: Icons.toll_rounded,
        color: Color(0xFFD4AF37),
      ),
      const _StockGroup(
        label: '22KT Hallmark Gold',
        description: '916 jewellery',
        icon: Icons.verified_rounded,
        color: Color(0xFFB88718),
      ),
      const _StockGroup(
        label: '18KT Studded Gold',
        description: '750 jewellery',
        icon: Icons.diamond_rounded,
        color: Color(0xFFA87915),
      ),
      const _StockGroup(
        label: '14KT Lightweight Gold',
        description: '585 jewellery',
        icon: Icons.scale_rounded,
        color: Color(0xFFC28D2C),
      ),
      const _StockGroup(
        label: '9KT Low Karat Gold',
        description: '375 and lower',
        icon: GoldStockIcons.stockModule,
        color: Color(0xFF8C6718),
      ),
      const _StockGroup(
        label: 'Custom Gold Grade',
        description: 'Custom purity stock',
        icon: Icons.edit_rounded,
        color: Color(0xFF705624),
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
    if (percent >= 99.5) return '24KT Fine Gold';
    if (percent >= 90.0) return '22KT Hallmark Gold';
    if (percent >= 73.0) return '18KT Studded Gold';
    if (percent >= 56.0) return '14KT Lightweight Gold';
    if (percent > 0) return '9KT Low Karat Gold';
    return 'Custom Gold Grade';
  }

  double _extractPurityPercent(String raw) {
    final value = raw.toUpperCase().replaceAll('KT', 'K');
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

    final codeMatch =
        RegExp(r'\b(999|995|916|900|833|750|585|375)\b').firstMatch(value);
    if (codeMatch != null) {
      final code = double.tryParse(codeMatch.group(1) ?? '');
      if (code != null) return code / 10.0;
    }

    final karatMatch = RegExp(r'\b(\d{1,2})\s*K\b').firstMatch(value);
    if (karatMatch != null) {
      final karat = double.tryParse(karatMatch.group(1) ?? '');
      if (karat != null) return karat / 24.0 * 100.0;
    }

    return 0.0;
  }
}
