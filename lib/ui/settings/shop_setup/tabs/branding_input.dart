part of 'branding_tab.dart';

// -----------------------------------------------------------------------------
// 🚀 OPTIMIZED THEME INPUT (With Clickable URL Wrapper)
// -----------------------------------------------------------------------------

class _ThemeInputField extends StatefulWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController ctrl;
  final bool isLocked;
  final FocusNode? focusNode;
  final FocusNode? nextFocus;
  final Color? brandColor;
  final bool isLastField;
  final Function(String)? onFieldSubmitted;

  final String platformType;
  final Function(String, String)? onLaunchUrl;

  const _ThemeInputField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.ctrl,
    required this.isLocked,
    this.focusNode,
    this.nextFocus,
    this.brandColor,
    this.isLastField = false,
    this.onFieldSubmitted,
    required this.platformType,
    this.onLaunchUrl,
  });

  @override
  State<_ThemeInputField> createState() => _ThemeInputFieldState();
}

class _ThemeInputFieldState extends State<_ThemeInputField> {
  bool _hasFocus = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode?.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    if (mounted) {
      setState(() => _hasFocus = widget.focusNode?.hasFocus ?? false);
    }
  }

  @override
  Widget build(BuildContext context) {
    BoxDecoration boxDecoration;
    if (!widget.isLocked && _hasFocus) {
      boxDecoration = BrandingStyles.activeInputDecoration;
    } else {
      boxDecoration = BrandingStyles.inputDecoration(widget.isLocked);
    }

    Color iconColor;
    if (_hasFocus) {
      iconColor = BrandingColors.goldAccent;
    } else if (widget.ctrl.text.isNotEmpty) {
      iconColor = widget.brandColor ?? BrandingColors.iconSuccess;
    } else {
      iconColor = BrandingColors.textHint;
    }

    bool isClickableLink = widget.isLocked && widget.ctrl.text.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: BrandingStyles.textLabel,
        ),
        const SizedBox(height: 8),
        Stack(
          children: [
            Container(
              height: BrandingStyles.hInputField,
              decoration: boxDecoration,
              padding: BrandingStyles.padInputInner,
              child: Row(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Icon(widget.icon,
                        key: ValueKey(iconColor),
                        size: BrandingStyles.iconInputSize,
                        color: iconColor),
                  ),
                  const SizedBox(width: BrandingStyles.spaceIconText),
                  Container(
                      width: 1, height: 24, color: BrandingColors.borderLight),
                  const SizedBox(width: BrandingStyles.spaceIconText),
                  Expanded(
                    child: TextFormField(
                      controller: widget.ctrl,
                      readOnly: widget.isLocked,
                      keyboardType: TextInputType.url,
                      focusNode: widget.focusNode,
                      textInputAction: widget.isLastField
                          ? TextInputAction.done
                          : TextInputAction.next,
                      onFieldSubmitted: (val) {
                        if (widget.isLastField) {
                          if (widget.onFieldSubmitted != null) {
                            widget.onFieldSubmitted!(val);
                          }
                        } else if (widget.nextFocus != null) {
                          FocusScope.of(context).requestFocus(widget.nextFocus);
                        }
                      },
                      style: BrandingStyles.textInput(
                          isClickableLink, widget.brandColor),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        counterText: "",
                        hintText: widget.hint,
                        hintStyle: BrandingStyles.textHint,
                        contentPadding: const EdgeInsets.only(bottom: 2),
                      ),
                    ),
                  )
                ],
              ),
            ),

            // INVISIBLE CLICKABLE LAYER WHEN LOCKED
            if (isClickableLink)
              Positioned.fill(
                child: Material(
                  color: BrandingColors.transparent,
                  child: InkWell(
                    borderRadius:
                        BorderRadius.circular(BrandingStyles.rInputRadius),
                    onTap: () {
                      if (widget.onLaunchUrl != null) {
                        widget.onLaunchUrl!(
                            widget.platformType, widget.ctrl.text);
                      }
                    },
                  ),
                ),
              )
          ],
        )
      ],
    );
  }
}
