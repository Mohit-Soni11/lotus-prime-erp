part of 'girvi_release_screen.dart';

extension _GirviReleaseActions on _GirviReleaseScreenState {
  // â”€â”€ BOTTOM BAR â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: GirviColors.cardBg,
        border: const Border(top: BorderSide(color: GirviColors.cardBorder)),
        boxShadow: [
          BoxShadow(
            color: GirviColors.shellBg.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          )
        ],
      ),
      child: ListenableBuilder(
        listenable: _ctrl,
        builder: (_, __) {
          return Column(mainAxisSize: MainAxisSize.min, children: [
            // Total summary row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total to Collect',
                    style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: GirviColors.textMuted)),
                Text('â‚¹ ${_fmt.format(_ctrl.total)}',
                    style: GoogleFonts.manrope(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: GirviColors.success)),
              ],
            ),
            const SizedBox(height: 12),
            // Release button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _ctrl.isProcessing ? null : _onRelease,
                style: ElevatedButton.styleFrom(
                  backgroundColor: GirviColors.success,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: _ctrl.isProcessing
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5))
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                            const Icon(GirviIcons.release, size: 18),
                            const SizedBox(width: 8),
                            Text(
                                'Release Girvi & Collect â‚¹${_fmt.format(_ctrl.total)}',
                                style: GirviStyles.saveButtonText
                                    .copyWith(color: Colors.white)),
                          ]),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
