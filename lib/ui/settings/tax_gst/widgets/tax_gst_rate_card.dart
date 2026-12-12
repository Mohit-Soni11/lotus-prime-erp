import 'package:flutter/material.dart';
import 'package:lotus_erp/models/setting/tax_gst/gst_slab_model.dart';
import 'package:lotus_erp/theme/settings/tax_gst/tax_gst_strings.dart';

import 'tax_gst_dashboard_panel.dart';

class TaxGstRateCard extends StatelessWidget {
  const TaxGstRateCard({
    super.key,
    required this.rates,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<GstSlabModel> rates;
  final VoidCallback onAdd;
  final ValueChanged<GstSlabModel> onEdit;
  final ValueChanged<GstSlabModel> onDelete;

  @override
  Widget build(BuildContext context) => TaxGstDashboardPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TaxGstPanelHeading(
            icon: Icons.layers_outlined,
            title: 'GST Rate for Billing',
            action: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add GST Rate'),
              style: FilledButton.styleFrom(
                backgroundColor: TaxGstDashboardPalette.gold,
                foregroundColor: TaxGstDashboardPalette.ink,
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: const BoxDecoration(
              color: TaxGstDashboardPalette.goldLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: const Row(children: [
              Expanded(
                  child: Text('Billing Item',
                      style: TextStyle(
                          color: TaxGstDashboardPalette.ink,
                          fontWeight: FontWeight.w800))),
              SizedBox(
                  width: 100,
                  child: Text('GST Rate (%)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: TaxGstDashboardPalette.ink,
                          fontWeight: FontWeight.w800))),
              SizedBox(width: 8),
              SizedBox(width: 96),
            ]),
          ),
          for (final rate in rates)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(
                    bottom: BorderSide(color: TaxGstDashboardPalette.border)),
              ),
              child: Row(children: [
                Icon(_icon(rate.category),
                    color: TaxGstDashboardPalette.gold, size: 21),
                const SizedBox(width: 9),
                Expanded(
                    child: Text(rate.category,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: TaxGstDashboardPalette.ink))),
                Container(
                  width: 100,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: TaxGstDashboardPalette.inputSurface,
                    border: Border.all(color: TaxGstDashboardPalette.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(rate.rate,
                      style: const TextStyle(
                        color: TaxGstDashboardPalette.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      )),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 96,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Edit ${rate.category} GST rate',
                        onPressed: () => onEdit(rate),
                        icon: const Icon(Icons.edit_outlined,
                            color: TaxGstDashboardPalette.gold),
                        style: IconButton.styleFrom(
                          backgroundColor: TaxGstDashboardPalette.goldLight,
                          side: const BorderSide(
                              color: TaxGstDashboardPalette.border),
                        ),
                      ),
                      if (_canDelete(rate))
                        IconButton(
                          tooltip: 'Delete ${rate.category}',
                          onPressed: () => onDelete(rate),
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.redAccent),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFFFFF1F0),
                            side: const BorderSide(color: Color(0xFFF1C5C1)),
                          ),
                        ),
                    ],
                  ),
                ),
              ]),
            ),
        ]),
      );

  IconData _icon(String category) {
    final name = category.toLowerCase();
    if (name.contains('repair')) return Icons.build_outlined;
    if (name.contains('making')) return Icons.handyman_outlined;
    if (name.contains('silver')) return Icons.diamond_outlined;
    return Icons.diamond_rounded;
  }

  bool _canDelete(GstSlabModel rate) {
    final name = rate.category.trim().toLowerCase();
    if (name == 'making charges' || name == 'repair services') return false;
    return !TaxGstStrings.defaultGstSlabs.any(
      (entry) => entry['category']?.toLowerCase() == name,
    );
  }
}
