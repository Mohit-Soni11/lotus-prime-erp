import 'package:flutter/material.dart';

import '../exports/gst_report_export_service.dart';
import '../theme/gst_report_theme.dart';
part 'gst_report_app_bar_actions.dart';

class GstReportExportMenuItem {
  const GstReportExportMenuItem({
    required this.action,
    required this.label,
    required this.icon,
    required this.section,
    this.subtitle = '',
    this.primary = false,
  });

  final GstReportExportAction action;
  final String label;
  final IconData icon;
  final String section;
  final String subtitle;
  final bool primary;
}

class GstReportAppBar extends StatefulWidget implements PreferredSizeWidget {
  const GstReportAppBar({
    super.key,
    required this.onBack,
    this.onRefresh,
    this.onExportSelected,
    this.exportItems = const [],
    this.isLoading = false,
  });

  final VoidCallback onBack;
  final VoidCallback? onRefresh;
  final ValueChanged<GstReportExportAction>? onExportSelected;
  final List<GstReportExportMenuItem> exportItems;
  final bool isLoading;

  @override
  Size get preferredSize => const Size.fromHeight(70);

  @override
  State<GstReportAppBar> createState() => _GstReportAppBarState();
}

class _GstReportAppBarState extends State<GstReportAppBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _statusController;

  @override
  void initState() {
    super.initState();
    _statusController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _statusController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: GstReportColors.shellPanel,
        border: const Border(
          bottom: BorderSide(color: GstReportColors.shellBorder),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            _BackButton(onTap: widget.onBack),
            const SizedBox(width: 18),
            const _HeaderDivider(),
            const SizedBox(width: 18),
            _ModuleMark(isLoading: widget.isLoading),
            const SizedBox(width: 14),
            const Expanded(child: _HeaderTitleBlock()),
            if (widget.onExportSelected != null &&
                widget.exportItems.isNotEmpty) ...[
              _HeaderExportMenu(
                items: widget.exportItems,
                onSelected: widget.isLoading ? null : widget.onExportSelected,
              ),
              const SizedBox(width: 8),
            ],
            if (widget.onRefresh != null) ...[
              _HeaderIconButton(
                icon: GstReportIcons.refresh,
                tooltip: GstReportStrings.refresh,
                onPressed: widget.isLoading ? null : widget.onRefresh,
                loading: widget.isLoading,
              ),
              const SizedBox(width: 10),
            ],
            _SystemOnlineBadge(controller: _statusController),
          ],
        ),
      ),
    );
  }
}

class _BackButton extends StatefulWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_BackButton> createState() => _BackButtonState();
}

class _BackButtonState extends State<_BackButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: GstReportStrings.back,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _hovered
                  ? GstReportColors.shellBg
                  : GstReportColors.shellBorder.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _hovered
                    ? GstReportColors.brandGold
                    : GstReportColors.shellBorder,
                width: _hovered ? 1.5 : 1,
              ),
            ),
            child: Icon(
              GstReportIcons.back,
              color: _hovered
                  ? GstReportColors.brandGold
                  : GstReportColors.shellTitle,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderDivider extends StatelessWidget {
  const _HeaderDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.5,
      height: 32,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            GstReportColors.shellBorder,
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}

class _ModuleMark extends StatelessWidget {
  const _ModuleMark({required this.isLoading});

  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            GstReportColors.goldGradientStart,
            GstReportColors.brandGold,
          ],
        ),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: GstReportColors.brandGold.withValues(alpha: 0.46),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 160),
        child: isLoading
            ? const SizedBox(
                key: ValueKey('gst-loading-mark'),
                width: 15,
                height: 15,
                child: Center(
                  child: SizedBox(
                    width: 15,
                    height: 15,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              )
            : const Icon(
                GstReportIcons.module,
                key: ValueKey('gst-module-mark'),
                color: Colors.white,
                size: 18,
              ),
      ),
    );
  }
}
