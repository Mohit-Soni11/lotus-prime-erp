import '../../../theme/workspace_motion.dart';
import '../../../theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../constants/app_routes.dart';

import '../../../theme/lotus_tokens.dart';
import 'data/settings_data.dart';
import '../settings_dashboard/settings_ui/settings_card.dart';
import '../../../models/setting/settings_model.dart';

import '../shop_setup/shop_setup_wizard.dart';

import '../metal_rate/metal_rate_hub_screen.dart';

import '../tax_gst/tax_gst_hub_screen.dart';
import '../../../features/settings/billing_setup/presentation/screens/billing_setup_workspace_screen.dart';

class SettingsScreen extends StatefulWidget {
  final Function(String routeId) onNavigate;
  const SettingsScreen({super.key, required this.onNavigate});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _handleTap(BuildContext context, SettingsModel item) {
    if (item.id == AppRoutes.backupRestoreRoute) {
      context.push(RoutePaths.settingsBackupRestore);
      return;
    }
    final screen = switch (item.id) {
      'shop_profile' => const ShopSetupWizard(),
      'gold_rate_settings' => const MetalRateHubScreen(),
      AppRoutes.billingSetupRoute => const BillingSetupWorkspaceScreen(),
      'gst_config' => const TaxGstHubScreen(),
      _ => null,
    };
    if (screen == null) {
      widget.onNavigate(item.id);
      return;
    }
    final duration = LotusLayout.transition(context,
        milliseconds: WorkspaceMotion.duration.inMilliseconds);
    Navigator.of(context, rootNavigator: true).push(PageRouteBuilder<void>(
      fullscreenDialog: item.id != AppRoutes.billingSetupRoute,
      pageBuilder: (_, animation, __) => screen,
      transitionsBuilder: WorkspaceMotion.build,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final items = SettingsData.items.where((item) {
      final group = SettingsData.categoryMeta[item.category]!.label;
      return [item.title, item.subtitle, group]
          .join(' ')
          .toLowerCase()
          .contains(query);
    }).toList();
    return Scaffold(
        backgroundColor: DashboardPalette.background,
        body: SafeArea(child: LayoutBuilder(builder: (context, box) {
          final inset = LotusLayout.inset(box.maxWidth);
          final gap = LotusLayout.gap(box.maxWidth);
          return SingleChildScrollView(
              padding: EdgeInsets.all(inset),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _header(box.maxWidth, items.length),
                    const SizedBox(height: 24),
                    if (items.isEmpty)
                      Center(
                          child: Column(children: [
                        const SizedBox(height: 32),
                        const Icon(Icons.search_off_rounded,
                            color: DashboardPalette.ink, size: 34),
                        const SizedBox(height: 10),
                        const Text('No matching settings',
                            style: DashboardPalette.section),
                        TextButton(
                            onPressed: _clear,
                            style: TextButton.styleFrom(
                                foregroundColor: DashboardPalette.ink),
                            child: const Text('Show all settings')),
                      ])),
                    for (final category in SettingsCategory.values)
                      if (items.any((i) => i.category == category))
                        _CategorySection(
                            meta: SettingsData.categoryMeta[category]!,
                            gap: gap,
                            items: items
                                .where((item) => item.category == category)
                                .toList(),
                            onTap: (item) => _handleTap(context, item)),
                  ]));
        })));
  }

  void _clear() => setState(_search.clear);

  Widget _header(double width, int count) {
    final heading =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(
          header: true,
          child: Text('Settings',
              style: DashboardPalette.section.copyWith(fontSize: 25))),
      const SizedBox(height: 4),
      Text(
          _search.text.trim().isEmpty
              ? 'Manage your shop and billing preferences.'
              : count == 1
                  ? '1 match'
                  : '$count matches',
          style: DashboardPalette.caption),
    ]);
    final field = TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        cursorColor: DashboardPalette.ink,
        style: DashboardPalette.body,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          filled: true,
          fillColor: DashboardPalette.surface,
          prefixIcon: const Icon(Icons.search_rounded,
              size: 20, color: DashboardPalette.ink),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: _clear,
                  icon: const Icon(Icons.clear_rounded,
                      color: DashboardPalette.ink, size: 18)),
          hintText: 'Search settings',
          hintStyle: DashboardPalette.caption.copyWith(fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(vertical: 13),
          enabledBorder: const OutlineInputBorder(
              borderRadius: LotusLayout.radius,
              borderSide: BorderSide(color: DashboardPalette.border)),
          focusedBorder: const OutlineInputBorder(
              borderRadius: LotusLayout.radius,
              borderSide: BorderSide(color: DashboardPalette.gold)),
        ));
    if (width < 710) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [heading, const SizedBox(height: 16), field]);
    }
    return Row(children: [
      Expanded(child: heading),
      SizedBox(width: 292, child: field)
    ]);
  }
}

class _CategorySection extends StatelessWidget {
  final CategoryMeta meta;
  final List<SettingsModel> items;
  final double gap;
  final ValueChanged<SettingsModel> onTap;
  const _CategorySection(
      {required this.meta,
      required this.items,
      required this.gap,
      required this.onTap});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final columns =
            ((box.maxWidth + gap) / (280 + gap)).floor().clamp(1, 3);
        return Padding(
            padding: EdgeInsets.only(bottom: gap + 10),
            child: Column(children: [
              Row(children: [
                Icon(meta.icon,
                    color: Color.lerp(meta.color, Colors.black, .32), size: 22),
                const SizedBox(width: 9),
                Semantics(
                    header: true,
                    child: Text(meta.label,
                        style: DashboardPalette.caption.copyWith(
                            fontSize: 14,
                            letterSpacing: 1.45,
                            fontWeight: FontWeight.w700))),
                const SizedBox(width: 14),
                const Expanded(child: Divider(color: DashboardPalette.border)),
              ]),
              const SizedBox(height: 12),
              for (int start = 0; start < items.length; start += columns) ...[
                if (start > 0) SizedBox(height: gap),
                IntrinsicHeight(
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      for (int j = 0; j < columns; j++) ...[
                        if (j > 0) SizedBox(width: gap),
                        Expanded(
                            child: start + j < items.length
                                ? _card(items[start + j])
                                : const SizedBox.shrink()),
                      ]
                    ])),
              ],
            ]));
      });
  Widget _card(SettingsModel item) => SettingsCard(
      key: ValueKey(item.id), item: item, onTap: () => onTap(item));
}
