import 'package:flutter/material.dart';

import 'luxury_auth_palette.dart';

class CompanyEmailVerificationSection extends StatelessWidget {
  const CompanyEmailVerificationSection({
    super.key,
    required this.canVerify,
    required this.isVerifying,
    required this.isVerified,
    required this.onVerify,
    this.error,
  });

  final bool canVerify;
  final bool isVerifying;
  final bool isVerified;
  final VoidCallback onVerify;
  final String? error;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isVerified
              ? const Color(0xFFE9F7EF)
              : const Color(0xFFF3F6FB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isVerified
                ? const Color(0xFF9CD8B6)
                : LuxuryAuthPalette.outline,
          ),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 445),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isVerified
                        ? Icons.verified_rounded
                        : Icons.mark_email_read_outlined,
                    size: 19,
                    color: isVerified
                        ? const Color(0xFF16834A)
                        : LuxuryAuthPalette.ink,
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      error ??
                          (isVerified
                              ? 'Email verified for backup and password recovery.'
                              : 'Verify this email with your Google account.'),
                      style: TextStyle(
                        color: error != null
                            ? const Color(0xFFB42318)
                            : LuxuryAuthPalette.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: canVerify && !isVerifying ? onVerify : null,
              icon: isVerifying
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(isVerified
                      ? Icons.refresh_rounded
                      : Icons.verified_user_outlined),
              label: Text(isVerifying
                  ? 'Verifying...'
                  : isVerified
                      ? 'Verify Again'
                      : 'Verify Email'),
              style: OutlinedButton.styleFrom(
                foregroundColor: LuxuryAuthPalette.ink,
                side: const BorderSide(color: LuxuryAuthPalette.darkGold),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      );
}
