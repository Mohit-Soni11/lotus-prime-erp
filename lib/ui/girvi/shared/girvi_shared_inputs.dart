part of 'girvi_shared_widgets.dart';

// =============================================================================
// 2. SECTION CARD
// =============================================================================

class GirviSectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final Widget child;
  final bool showAccentBorder;

  const GirviSectionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.child,
    this.showAccentBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: showAccentBorder
          ? GirviStyles.cardWithAccent(accent)
          : GirviStyles.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: GirviColors.divider)),
              borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: GirviStyles.sectionIconBox(accent),
                child: Icon(icon, color: accent, size: 17),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GirviStyles.sectionTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GirviStyles.caption.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: GirviColors.textBody,
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
          // Body
          Padding(
            padding: GirviStyles.cardPadding,
            child: child,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 3. FIELD WIDGETS
// =============================================================================

class GirviInputField extends StatefulWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final FocusNode? nextFocus;
  final int? minLines;
  final int maxLines;
  final bool enabled;
  final String? prefixText;
  final String? suffixText;
  final Widget? suffixWidget;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;

  const GirviInputField({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.controller,
    this.focusNode,
    this.nextFocus,
    this.minLines,
    this.maxLines = 1,
    this.enabled = true,
    this.prefixText,
    this.suffixText,
    this.suffixWidget,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.onChanged,
  });

  @override
  State<GirviInputField> createState() => _GirviInputFieldState();
}

class _GirviInputFieldState extends State<GirviInputField> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode?.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(GirviInputField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      old.focusNode?.removeListener(_onFocus);
      widget.focusNode?.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_onFocus);
    super.dispose();
  }

  void _onFocus() {
    if (mounted) setState(() => _focused = widget.focusNode?.hasFocus ?? false);
  }

  BoxDecoration get _dec {
    if (!widget.enabled) return GirviStyles.inputDisabled;
    if (_focused) return GirviStyles.inputFocused;
    return GirviStyles.inputNormal;
  }

  @override
  Widget build(BuildContext context) {
    final acceptsNewlines =
        widget.keyboardType == TextInputType.multiline && widget.maxLines > 1;
    final hasContent = widget.controller?.text.isNotEmpty ?? false;
    final iconColor = _focused
        ? GirviColors.brandGold
        : hasContent
            ? GirviColors.success.withValues(alpha: 0.8)
            : GirviColors.textHint;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: GirviStyles.fieldLabel),
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: widget.maxLines > 1 ? null : GirviStyles.inputHeight,
          constraints: acceptsNewlines
              ? const BoxConstraints(minHeight: GirviStyles.inputHeight)
              : null,
          decoration: _dec,
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: acceptsNewlines ? 7 : 0,
          ),
          child: Row(children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Icon(widget.icon,
                  key: ValueKey(iconColor), color: iconColor, size: 18),
            ),
            const SizedBox(width: 10),
            Container(width: 1, height: 22, color: GirviColors.cardBorder),
            const SizedBox(width: 10),
            if (widget.prefixText != null)
              Text(widget.prefixText!,
                  style: GirviStyles.fieldInput
                      .copyWith(color: GirviColors.textMuted)),
            Expanded(
              child: TextFormField(
                controller: widget.controller,
                focusNode: widget.focusNode,
                minLines: widget.minLines,
                maxLines: widget.maxLines,
                enabled: widget.enabled,
                keyboardType: widget.keyboardType,
                inputFormatters: widget.inputFormatters,
                validator: widget.validator,
                onChanged: widget.onChanged,
                style: GirviStyles.fieldInput,
                textAlignVertical: TextAlignVertical.center,
                textInputAction: acceptsNewlines
                    ? TextInputAction.newline
                    : widget.nextFocus != null
                        ? TextInputAction.next
                        : TextInputAction.done,
                onFieldSubmitted: (_) {
                  if (!acceptsNewlines && widget.nextFocus != null) {
                    FocusScope.of(context).requestFocus(widget.nextFocus);
                  }
                },
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  hintText: widget.hint,
                  hintStyle: GirviStyles.fieldHint,
                  counterText: '',
                  errorStyle: const TextStyle(height: 0),
                  suffixText: widget.suffixText,
                  suffixStyle: GirviStyles.fieldLabel
                      .copyWith(color: GirviColors.textMuted),
                  suffix: widget.suffixWidget,
                ),
              ),
            ),
          ]),
        ),
      ],
    );
  }
}
