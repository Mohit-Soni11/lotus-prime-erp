import 'dart:io';

import 'package:flutter/material.dart';
import 'package:lotus_erp/features/tax_gst/domain/tax_gst_registration_details.dart';

import 'tax_gst_dashboard_panel.dart';

class TaxGstRegistrationCard extends StatelessWidget {
  const TaxGstRegistrationCard({
    super.key,
    required this.details,
    required this.onEditMissing,
  });

  final TaxGstRegistrationDetails details;
  final VoidCallback onEditMissing;

  @override
  Widget build(BuildContext context) => TaxGstDashboardPanel(
        child: LayoutBuilder(builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final logo = _ShopLogo(details: details);
          final content = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TaxGstPanelHeading(
                icon: Icons.description_outlined,
                title: 'GST Registration Details',
                action: details.profileFields.length == 6
                    ? null
                    : OutlinedButton.icon(
                        onPressed: onEditMissing,
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Fill Missing Details'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: TaxGstDashboardPalette.ink,
                          backgroundColor: TaxGstDashboardPalette.goldLight,
                          side: const BorderSide(
                              color: TaxGstDashboardPalette.gold),
                          textStyle:
                              const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
              ),
              const SizedBox(height: 18),
              Wrap(spacing: 12, runSpacing: 10, children: [
                _detail('Registered Name', details.registeredName,
                    constraints.maxWidth, compact),
                _detail('State', details.state, constraints.maxWidth, compact),
                _detail('GSTIN', details.gstin, constraints.maxWidth, compact),
                _detail('State Code', details.stateCode, constraints.maxWidth,
                    compact),
                _detail('Registration Type', details.registrationType,
                    constraints.maxWidth, compact),
                _detail('Registered Address', details.address,
                    constraints.maxWidth, compact),
              ]),
            ],
          );
          if (compact) {
            return Column(
                children: [logo, const SizedBox(height: 18), content]);
          }
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 180, child: logo),
            const SizedBox(width: 20),
            const SizedBox(height: 230, child: VerticalDivider(width: 1)),
            const SizedBox(width: 20),
            Expanded(child: content),
          ]);
        }),
      );

  Widget _detail(String label, String value, double available, bool compact) {
    final width = compact ? available : (available - 233) / 2;
    return Container(
      width: width,
      constraints: const BoxConstraints(minHeight: 45),
      decoration: BoxDecoration(
        color: TaxGstDashboardPalette.surface,
        border: Border.all(color: TaxGstDashboardPalette.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(children: [
        Container(
          width: compact ? 135 : 150,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          decoration: const BoxDecoration(
            color: TaxGstDashboardPalette.goldLight,
            borderRadius: BorderRadius.horizontal(left: Radius.circular(9)),
          ),
          child: Text(label,
              style: const TextStyle(
                color: TaxGstDashboardPalette.ink,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              )),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(value.isEmpty ? 'Not provided' : value,
                maxLines: label == 'Registered Address' ? null : 2,
                overflow: label == 'Registered Address'
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
                style: TextStyle(
                  color: value.isEmpty
                      ? TaxGstDashboardPalette.muted
                      : TaxGstDashboardPalette.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                )),
          ),
        ),
      ]),
    );
  }
}

class _ShopLogo extends StatelessWidget {
  const _ShopLogo({required this.details});
  final TaxGstRegistrationDetails details;

  @override
  Widget build(BuildContext context) {
    final path = details.logoPath;
    final file = path == null ? null : File(path);
    final radius = details.logoShape == 'circle' ? 100.0 : 20.0;
    return Container(
      width: 170,
      height: 170,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: TaxGstDashboardPalette.goldLight,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: TaxGstDashboardPalette.gold, width: 1.5),
      ),
      child: file == null
          ? _placeholder()
          : Image.file(file,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _placeholder()),
    );
  }

  Widget _placeholder() => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.storefront_rounded,
              color: TaxGstDashboardPalette.gold, size: 40),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
                details.shopName.isEmpty ? 'SHOP LOGO' : details.shopName,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: TaxGstDashboardPalette.ink)),
          ),
        ],
      );
}
