import 'package:flutter/material.dart';
import 'package:lotus_erp/theme/settings/tax_gst/tax_gst_strings.dart';

import 'tax_gst_dashboard_panel.dart';

class TaxGstUsageDropdown extends StatelessWidget {
  const TaxGstUsageDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        initialValue: value,
        dropdownColor: Colors.white,
        style: const TextStyle(
          color: TaxGstDashboardPalette.ink,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        iconEnabledColor: TaxGstDashboardPalette.gold,
        decoration: const InputDecoration(labelText: 'Applies To'),
        items: [
          for (final option in TaxGstStrings.hsnAppliesToOptions)
            DropdownMenuItem<String>(
              value: option,
              child: Text(option,
                  style: const TextStyle(
                    color: TaxGstDashboardPalette.ink,
                    fontWeight: FontWeight.w700,
                  )),
            ),
        ],
        onChanged: (next) {
          if (next != null) onChanged(next);
        },
      );
}
