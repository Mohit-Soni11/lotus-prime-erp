import 'package:flutter/material.dart';
import 'package:lotus_erp/models/setting/tax_gst/hsn_code_model.dart';

import 'tax_gst_dashboard_panel.dart';

class TaxGstHsnCard extends StatelessWidget {
  const TaxGstHsnCard(
      {super.key,
      required this.codes,
      required this.onAdd,
      required this.onEdit,
      required this.onDelete});

  final List<HsnCodeModel> codes;
  final VoidCallback onAdd;
  final ValueChanged<HsnCodeModel> onEdit;
  final ValueChanged<HsnCodeModel> onDelete;

  @override
  Widget build(BuildContext context) => TaxGstDashboardPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TaxGstPanelHeading(
            icon: Icons.qr_code_2_outlined,
            title: 'HSN Code Master',
            action: FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add HSN / SAC'),
              style: FilledButton.styleFrom(
                  backgroundColor: TaxGstDashboardPalette.gold,
                  foregroundColor: TaxGstDashboardPalette.ink,
                  textStyle: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: const BoxDecoration(
              color: TaxGstDashboardPalette.goldLight,
              borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: const Row(children: [
              Expanded(
                  child: Text('Item / Service',
                      style: TextStyle(
                          color: TaxGstDashboardPalette.ink,
                          fontWeight: FontWeight.w800))),
              SizedBox(
                  width: 100,
                  child: Text('HSN / SAC',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: TaxGstDashboardPalette.ink,
                          fontWeight: FontWeight.w800))),
              SizedBox(width: 8),
              SizedBox(width: 96),
            ]),
          ),
          for (final code in codes.where((entry) => entry.isActive))
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(
                border: Border(
                    bottom: BorderSide(color: TaxGstDashboardPalette.border)),
              ),
              child: Row(children: [
                const Icon(Icons.diamond_outlined,
                    color: TaxGstDashboardPalette.gold, size: 21),
                const SizedBox(width: 9),
                Expanded(
                    child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(code.category,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: TaxGstDashboardPalette.ink)),
                    if (_defaultDescription(code) != null)
                      Text(_defaultDescription(code)!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: TaxGstDashboardPalette.muted,
                            fontWeight: FontWeight.w600,
                          )),
                  ],
                )),
                Container(
                  width: 100,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: TaxGstDashboardPalette.inputSurface,
                    border: Border.all(color: TaxGstDashboardPalette.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(code.hsnCode,
                      style: const TextStyle(
                        color: TaxGstDashboardPalette.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      )),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 96,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Edit ${code.category}',
                        onPressed: () => onEdit(code),
                        icon: const Icon(Icons.edit_outlined,
                            color: TaxGstDashboardPalette.gold),
                        style: IconButton.styleFrom(
                          backgroundColor: TaxGstDashboardPalette.goldLight,
                          side: const BorderSide(
                              color: TaxGstDashboardPalette.border),
                        ),
                      ),
                      if (!defaultHsnCodeModels()
                          .any((entry) => entry.category == code.category))
                        IconButton(
                          tooltip: 'Delete ${code.category}',
                          onPressed: () => onDelete(code),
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
          const SizedBox(height: 8),
          const Text(
              'Product HSN: 8 digits. Service SAC: 6 digits. Choose the code for the actual item.',
              style:
                  TextStyle(fontSize: 12, color: TaxGstDashboardPalette.muted)),
        ]),
      );

  String? _defaultDescription(HsnCodeModel code) => switch (code.hsnCode) {
        '71131911' when code.category == 'Gold Jewellery' =>
          'Plain, unstudded gold',
        '71131141' when code.category == 'Silver Jewellery' =>
          'Plain, unstudded silver',
        '71131921' when code.category == 'Platinum Jewellery' =>
          'Plain, unstudded platinum',
        '71131913' when code.category == 'Diamond Jewellery' =>
          'Gold set with natural diamonds',
        _ => null,
      };
}
