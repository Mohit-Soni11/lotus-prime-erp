import 'package:flutter/material.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/domain/metal_valuation_grade_models.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/domain/metal_valuation_models.dart';

import 'metal_valuation_tokens.dart';
part 'silver_item_movement_grid_linked_batch.dart';

class SilverItemMovementGrid extends StatelessWidget {
  final List<MetalValuationGradeRow> items;
  final List<BatchValuationRow> Function(String itemLabel) batchesForItem;
  final ValueChanged<MetalValuationGradeRow> onItemTap;
  final ValueChanged<BatchValuationRow> onBatchTap;

  const SilverItemMovementGrid({
    super.key,
    required this.items,
    required this.batchesForItem,
    required this.onItemTap,
    required this.onBatchTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth >= 1240
            ? (constraints.maxWidth - 32) / 3
            : constraints.maxWidth >= 780
                ? (constraints.maxWidth - 16) / 2
                : constraints.maxWidth;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: SilverItemMovementCard(
                  item: item,
                  batches: batchesForItem(item.gradeLabel),
                  onTap: () => onItemTap(item),
                  onBatchTap: onBatchTap,
                ),
              ),
          ],
        );
      },
    );
  }
}

class SilverItemMovementCard extends StatelessWidget {
  final MetalValuationGradeRow item;
  final List<BatchValuationRow> batches;
  final VoidCallback onTap;
  final ValueChanged<BatchValuationRow> onBatchTap;

  const SilverItemMovementCard({
    super.key,
    required this.item,
    required this.batches,
    required this.onTap,
    required this.onBatchTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasSaleMovement = item.soldUnits > 0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: valuationPanelDecoration(color: Colors.white),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SilverItemHeader(item: item, hasSaleMovement: hasSaleMovement),
              const SizedBox(height: 14),
              _SilverStockMovement(item: item),
              const SizedBox(height: 12),
              _SilverCostMovement(item: item),
              const SizedBox(height: 10),
              _SilverSalesMovement(item: item),
              if (batches.isNotEmpty) ...[
                const SizedBox(height: 12),
                _SilverLinkedBatchStrip(
                  batches: batches,
                  onBatchTap: onBatchTap,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SilverItemHeader extends StatelessWidget {
  final MetalValuationGradeRow item;
  final bool hasSaleMovement;

  const _SilverItemHeader({
    required this.item,
    required this.hasSaleMovement,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: MetalValuationColors.slate.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            hasSaleMovement
                ? Icons.trending_up_rounded
                : Icons.inventory_2_rounded,
            color: MetalValuationColors.slate,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            titleCase(item.gradeLabel),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MetalValuationText.sectionTitle.copyWith(fontSize: 19),
          ),
        ),
        _SilverStatusPill(
          label: item.statusLabel,
          active: hasSaleMovement,
        ),
        const SizedBox(width: 8),
        const Icon(
          Icons.arrow_forward_rounded,
          color: MetalValuationColors.slate,
          size: 18,
        ),
      ],
    );
  }
}

class _SilverStockMovement extends StatelessWidget {
  final MetalValuationGradeRow item;

  const _SilverStockMovement({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SilverMetricBand(
            label: 'Available Stock',
            value: item.availableQuantityLabel,
            helper: formatGram(item.availableNetWeight),
            color: MetalValuationColors.green,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SilverMetricBand(
            label: 'Sold Movement',
            value: item.soldQuantityLabel,
            helper: formatGram(item.soldNetWeight),
            color: item.soldUnits > 0
                ? MetalValuationColors.red
                : MetalValuationColors.softInk,
          ),
        ),
      ],
    );
  }
}

class _SilverCostMovement extends StatelessWidget {
  final MetalValuationGradeRow item;

  const _SilverCostMovement({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SilverFact(
            label: 'Available Cost',
            value: formatMoney(item.availableCost),
            valueColor: MetalValuationColors.slate,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SilverFact(
            label: 'Sold Cost',
            value: formatMoney(item.soldCost),
          ),
        ),
      ],
    );
  }
}

class _SilverSalesMovement extends StatelessWidget {
  final MetalValuationGradeRow item;

  const _SilverSalesMovement({required this.item});

  @override
  Widget build(BuildContext context) {
    final profitColor = item.profit >= 0
        ? MetalValuationColors.green
        : MetalValuationColors.red;
    final marginColor = item.marginPercent >= 0
        ? MetalValuationColors.green
        : MetalValuationColors.red;
    return Row(
      children: [
        Expanded(
          child: _SilverFact(
            label: 'Sales Value',
            value: formatMoney(item.saleValue),
            valueColor: MetalValuationColors.slate,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SilverFact(
            label: 'Profit',
            value: formatMoney(item.profit),
            valueColor: profitColor,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SilverFact(
            label: 'Margin',
            value: formatPercent(item.marginPercent),
            valueColor: marginColor,
          ),
        ),
      ],
    );
  }
}
