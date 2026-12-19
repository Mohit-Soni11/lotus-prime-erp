import 'package:flutter/material.dart';

/// Request the next page while the last screen of results is still visible.
/// The owner tracks in-flight requests and disables automatic retry on error.
class DirectoryScrollController extends ScrollController {
  DirectoryScrollController({required this.canLoad, required this.onLoad}) {
    addListener(_nearEnd);
  }

  final bool Function() canLoad;
  final VoidCallback onLoad;

  void _nearEnd() {
    if (!hasClients || !position.hasContentDimensions || !canLoad()) return;
    if (position.extentAfter <= position.viewportDimension) onLoad();
  }
}

class DirectoryPageFooter extends StatelessWidget {
  const DirectoryPageFooter(
      {super.key,
      required this.label,
      required this.busy,
      required this.failed,
      required this.onLoad});
  final String label;
  final bool busy;
  final bool failed;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
        child: Padding(
            padding: const EdgeInsets.only(bottom: 100),
            child: Center(
              child: OutlinedButton(
                onPressed: busy ? null : onLoad,
                child: Text(busy
                    ? 'Loading…'
                    : failed
                        ? 'Retry loading $label'
                        : 'Load more $label'),
              ),
            )),
      );
}
