part of '../print_templates_screen.dart';

class _DocumentChip extends StatelessWidget {
  final String label;

  const _DocumentChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _PrintTemplateTokens.canvas,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: _PrintTemplateTokens.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: _PrintTemplateTokens.ink,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  final String message;
  final bool isError;

  const _NoticeBanner({required this.message, required this.isError});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color:
            isError ? const Color(0xFFFEF2F2) : _PrintTemplateTokens.greenSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isError ? const Color(0xFFFECACA) : const Color(0xFFB7E6C9),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color:
                isError ? const Color(0xFFB42318) : _PrintTemplateTokens.green,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: isError
                    ? const Color(0xFF912018)
                    : _PrintTemplateTokens.green,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
