part of 'low_stock_alert_repository.dart';

extension _LowStockAlertRiskCards on LowStockAlertRepository {
  List<LowStockStockCard> _buildItemTypeCards({
    required List<LowStockAlertRule> rules,
    required List<_StockLedgerGroup> groups,
  }) {
    final cards = <LowStockStockCard>[];
    for (final group in groups) {
      final rule = _ruleForGroup(
        rules: rules,
        group: group,
      );
      final riskLevel = _stockRiskLevel(
        availableUnits: group.availableUnits,
        availableNetWeight: group.availableNetWeight,
        criticalUnits: rule.criticalUnits,
        thresholdUnits: rule.thresholdUnits,
        criticalNetWeight: rule.criticalNetWeight,
        thresholdNetWeight: rule.thresholdNetWeight,
      );
      final suggestedUnits =
          _suggestedUnits(group.availableUnits, rule.targetUnits);
      cards.add(
        LowStockStockCard(
          level: LowStockCardLevel.itemType,
          metalType: group.metalType,
          gradeLabel: group.gradeLabel,
          itemType: group.itemType,
          unitLabel: group.unitLabel,
          totalUnits: group.totalUnits,
          availableUnits: group.availableUnits,
          soldUnits: group.soldUnits,
          totalSets: group.totalSets,
          availableSets: group.availableSets,
          soldSets: group.soldSets,
          totalNetWeight: group.totalNetWeight,
          availableNetWeight: group.availableNetWeight,
          soldNetWeight: group.soldNetWeight,
          ruleMode: rule.ruleMode,
          criticalUnits: rule.criticalUnits,
          thresholdUnits: rule.thresholdUnits,
          targetUnits: rule.targetUnits,
          criticalNetWeight: rule.criticalNetWeight,
          thresholdNetWeight: rule.thresholdNetWeight,
          targetNetWeight: rule.targetNetWeight,
          targetSets: rule.targetSets,
          targetPackets: rule.targetPackets,
          reorderTargetUnits: rule.reorderTargetUnits,
          suggestedReorderUnits: suggestedUnits,
          suggestedReorderNetWeight: _suggestedNetWeight(
            availableUnits: group.availableUnits,
            availableNetWeight: group.availableNetWeight,
            targetNetWeight: rule.targetNetWeight,
            suggestedUnits: suggestedUnits,
          ),
          riskLevel: riskLevel,
        ),
      );
    }
    cards.sort(_compareStockCards);
    return cards;
  }

  List<LowStockStockCard> _buildAggregateCards({
    required String level,
    required List<LowStockStockCard> sourceCards,
  }) {
    final grouped = <String, List<LowStockStockCard>>{};
    for (final card in sourceCards) {
      final key = level == LowStockCardLevel.metal
          ? card.metalType
          : level == LowStockCardLevel.itemGroup
              ? '${card.metalType}|${card.itemType}'
              : '${card.metalType}|${card.gradeLabel}';
      grouped.putIfAbsent(key, () => <LowStockStockCard>[]).add(card);
    }

    final cards = grouped.entries.map((entry) {
      final children = entry.value;
      final first = children.first;
      return LowStockStockCard(
        level: level,
        metalType: first.metalType,
        gradeLabel: level == LowStockCardLevel.grade
            ? first.gradeLabel
            : level == LowStockCardLevel.itemGroup
                ? 'All Grades'
                : 'All Grades',
        itemType: level == LowStockCardLevel.itemGroup
            ? first.itemType
            : LowStockConstants.anyItemKey,
        unitLabel: _aggregateUnitLabel(children),
        totalUnits: children.fold(0, (sum, card) => sum + card.totalUnits),
        availableUnits:
            children.fold(0, (sum, card) => sum + card.availableUnits),
        soldUnits: children.fold(0, (sum, card) => sum + card.soldUnits),
        totalSets: children.fold(0, (sum, card) => sum + card.totalSets),
        availableSets:
            children.fold(0, (sum, card) => sum + card.availableSets),
        soldSets: children.fold(0, (sum, card) => sum + card.soldSets),
        totalNetWeight:
            children.fold(0, (sum, card) => sum + card.totalNetWeight),
        availableNetWeight:
            children.fold(0, (sum, card) => sum + card.availableNetWeight),
        soldNetWeight:
            children.fold(0, (sum, card) => sum + card.soldNetWeight),
        ruleMode:
            children.any((card) => card.ruleMode == LowStockRuleMode.manual)
                ? LowStockRuleMode.manual
                : LowStockRuleMode.auto,
        criticalUnits:
            children.fold(0, (sum, card) => sum + card.criticalUnits),
        thresholdUnits:
            children.fold(0, (sum, card) => sum + card.thresholdUnits),
        targetUnits: children.fold(0, (sum, card) => sum + card.targetUnits),
        criticalNetWeight:
            children.fold(0, (sum, card) => sum + card.criticalNetWeight),
        thresholdNetWeight:
            children.fold(0, (sum, card) => sum + card.thresholdNetWeight),
        targetNetWeight:
            children.fold(0, (sum, card) => sum + card.targetNetWeight),
        targetSets: children.fold(0, (sum, card) => sum + card.targetSets),
        targetPackets:
            children.fold(0, (sum, card) => sum + card.targetPackets),
        reorderTargetUnits:
            children.fold(0, (sum, card) => sum + card.reorderTargetUnits),
        suggestedReorderUnits: children.fold(
          0,
          (sum, card) => sum + card.suggestedReorderUnits,
        ),
        suggestedReorderNetWeight: children.fold(
          0,
          (sum, card) => sum + card.suggestedReorderNetWeight,
        ),
        riskLevel: _highestRisk(children.map((card) => card.riskLevel)),
      );
    }).toList(growable: false);

    cards.sort(_compareStockCards);
    return cards;
  }

  List<LowStockRiskCard> _buildRiskCards({
    required List<LowStockAlertRule> rules,
    required List<_AvailableStockGroup> groups,
  }) {
    final groupByScope = {
      for (final group in groups)
        _scopeKey(group.metalType, group.itemType): group,
    };
    final cards = <LowStockRiskCard>[];

    for (final rule in rules) {
      final exactGroup = groupByScope[_scopeKey(rule.metalType, rule.itemType)];
      final metalGroups = groups.where(
        (group) => _same(group.metalType, rule.metalType),
      );
      final isAnyRule =
          rule.itemType.trim().toLowerCase() == LowStockConstants.anyItemKey;
      final group = exactGroup ??
          (isAnyRule ? _mergeGroups(rule.metalType, metalGroups) : null) ??
          _AvailableStockGroup.empty(rule.metalType, rule.itemType);

      cards.add(
        LowStockRiskCard(
          metalType: rule.metalType,
          itemType: rule.itemType,
          availableUnits: group.units,
          availableNetWeight: group.netWeight,
          thresholdUnits: rule.thresholdUnits,
          thresholdNetWeight: rule.thresholdNetWeight,
          reorderTargetUnits: rule.reorderTargetUnits,
          preferredSupplierName: rule.preferredSupplierName,
          riskLevel: _riskLevel(group, rule),
        ),
      );
    }

    cards.sort((a, b) {
      final risk = _riskRank(b.riskLevel).compareTo(_riskRank(a.riskLevel));
      if (risk != 0) return risk;
      return a.availableUnits.compareTo(b.availableUnits);
    });
    return cards;
  }

  String _riskLevel(_AvailableStockGroup group, LowStockAlertRule rule) {
    if (group.units <= 0) return LowStockRiskLevel.stockout;
    final unitCritical = group.units <= (rule.thresholdUnits / 2).ceil();
    final weightCritical = rule.thresholdNetWeight > 0 &&
        group.netWeight <= rule.thresholdNetWeight * 0.5;
    if (unitCritical || weightCritical) return LowStockRiskLevel.critical;
    final unitLow = group.units <= rule.thresholdUnits;
    final weightLow = rule.thresholdNetWeight > 0 &&
        group.netWeight <= rule.thresholdNetWeight;
    if (unitLow || weightLow) return LowStockRiskLevel.low;
    return LowStockRiskLevel.stable;
  }

  _EffectiveLowStockRule _ruleForGroup({
    required List<LowStockAlertRule> rules,
    required _StockLedgerGroup group,
  }) {
    LowStockAlertRule? best;
    var bestRank = -1;
    for (final rule in rules) {
      if (rule.ruleMode != LowStockRuleMode.manual) continue;
      if (!_same(rule.metalType, group.metalType)) continue;
      final ruleGrade = rule.gradeLabel.trim();
      final ruleItem = rule.itemType.trim();
      final gradeMatches =
          ruleGrade.isEmpty || _same(ruleGrade, group.gradeLabel);
      final itemMatches = ruleItem.isEmpty ||
          ruleItem.toLowerCase() == LowStockConstants.anyItemKey ||
          _same(ruleItem, group.itemType);
      if (!gradeMatches || !itemMatches) continue;

      final rank = (ruleGrade.isNotEmpty ? 2 : 0) +
          (ruleItem.isNotEmpty &&
                  ruleItem.toLowerCase() != LowStockConstants.anyItemKey
              ? 1
              : 0);
      if (rank > bestRank) {
        best = rule;
        bestRank = rank;
      }
    }
    if (best != null) return _EffectiveLowStockRule.fromRule(best);
    return _EffectiveLowStockRule.auto(group);
  }

  String _stockRiskLevel({
    required int availableUnits,
    required double availableNetWeight,
    required int criticalUnits,
    required int thresholdUnits,
    required double criticalNetWeight,
    required double thresholdNetWeight,
  }) {
    if (availableUnits <= 0) return LowStockRiskLevel.stockout;
    final unitCritical = criticalUnits > 0 && availableUnits <= criticalUnits;
    final weightCritical =
        criticalNetWeight > 0 && availableNetWeight <= criticalNetWeight;
    if (unitCritical || weightCritical) return LowStockRiskLevel.critical;
    final unitLow = thresholdUnits > 0 && availableUnits <= thresholdUnits;
    final weightLow =
        thresholdNetWeight > 0 && availableNetWeight <= thresholdNetWeight;
    if (unitLow || weightLow) return LowStockRiskLevel.low;
    return LowStockRiskLevel.stable;
  }

  int _suggestedUnits(int availableUnits, int reorderTargetUnits) {
    final units = reorderTargetUnits - availableUnits;
    return units > 0 ? units : 0;
  }

  double _suggestedNetWeight({
    required int availableUnits,
    required double availableNetWeight,
    required double targetNetWeight,
    required int suggestedUnits,
  }) {
    final targetGap = targetNetWeight - availableNetWeight;
    if (targetGap > 0) return targetGap;
    if (suggestedUnits <= 0 || availableUnits <= 0) return 0;
    return (availableNetWeight / availableUnits) * suggestedUnits;
  }

  String _highestRisk(Iterable<String> riskLevels) {
    var selected = LowStockRiskLevel.stable;
    var selectedRank = _riskRank(selected);
    for (final riskLevel in riskLevels) {
      final rank = _riskRank(riskLevel);
      if (rank > selectedRank) {
        selected = riskLevel;
        selectedRank = rank;
      }
    }
    return selected;
  }

  int _compareStockCards(LowStockStockCard left, LowStockStockCard right) {
    final risk =
        _riskRank(right.riskLevel).compareTo(_riskRank(left.riskLevel));
    if (risk != 0) return risk;
    final metal =
        _metalRank(left.metalType).compareTo(_metalRank(right.metalType));
    if (metal != 0) return metal;
    final available = left.availableUnits.compareTo(right.availableUnits);
    if (available != 0) return available;
    return left.title.toLowerCase().compareTo(right.title.toLowerCase());
  }

  _AvailableStockGroup _mergeGroups(
    String metalType,
    Iterable<_AvailableStockGroup> groups,
  ) {
    return _AvailableStockGroup(
      metalType: metalType,
      itemType: LowStockConstants.anyItemKey,
      units: groups.fold(0, (sum, group) => sum + group.units),
      netWeight: groups.fold(0, (sum, group) => sum + group.netWeight),
    );
  }
}
