part of '../print_templates_screen.dart';

class _OverviewPanel extends StatelessWidget {
  const _OverviewPanel({
    required this.templateCount,
    required this.defaultTemplate,
  });

  final int templateCount;
  final String defaultTemplate;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _PrintTemplateTokens.panel(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 680;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _PrintTemplateTokens.goldSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.description_outlined,
                        color: _PrintTemplateTokens.gold, size: 24),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Print Templates',
                            style: TextStyle(
                                color: _PrintTemplateTokens.ink,
                                fontSize: 21,
                                fontWeight: FontWeight.w800)),
                        SizedBox(height: 3),
                        Text(
                            'Choose a consistent format for business documents.',
                            style: TextStyle(
                                color: _PrintTemplateTokens.body,
                                fontSize: 14,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(height: 1, color: _PrintTemplateTokens.border),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: compact
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 12) / 2,
                    child: _MetricTile(
                      icon: Icons.grid_view_rounded,
                      label: 'AVAILABLE FORMATS',
                      value: '$templateCount',
                    ),
                  ),
                  SizedBox(
                    width: compact
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 12) / 2,
                    child: _MetricTile(
                      icon: Icons.verified_outlined,
                      label: 'SHARED DEFAULT',
                      value: defaultTemplate,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: _PrintTemplateTokens.canvas,
        border: Border.all(color: _PrintTemplateTokens.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _PrintTemplateTokens.gold),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        color: _PrintTemplateTokens.body,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6)),
                const SizedBox(height: 3),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: _PrintTemplateTokens.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
