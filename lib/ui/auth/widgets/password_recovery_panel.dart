import 'dart:async';

import 'package:flutter/material.dart';

import 'package:lotus_erp/features/authentication/domain/auth_result.dart';
import 'package:lotus_erp/features/authentication/domain/password_recovery_actions.dart';
import 'luxury_auth_palette.dart';

enum _RecoveryStep { email, link }

class PasswordRecoveryPanel extends StatefulWidget {
  const PasswordRecoveryPanel({
    super.key,
    required this.authService,
    required this.onBackToSignIn,
  });

  final PasswordRecoveryActions authService;
  final VoidCallback onBackToSignIn;

  @override
  State<PasswordRecoveryPanel> createState() => _PasswordRecoveryPanelState();
}

class _PasswordRecoveryPanelState extends State<PasswordRecoveryPanel> {
  static final ButtonStyle _linkStyle = TextButton.styleFrom(
      foregroundColor: LuxuryAuthPalette.darkGold,
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700));
  final _email = TextEditingController();
  _RecoveryStep _step = _RecoveryStep.email;
  bool _busy = false;
  bool _leaving = false;
  String? _error;
  int _resendSeconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _leaveRecovery() {
    _leaving = true;
    _timer?.cancel();
    widget.onBackToSignIn();
  }

  Future<void> _sendLink() async {
    if (_busy || _leaving) return;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim())) {
      setState(() => _error = 'Enter a valid registered email address.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    AuthResult result;
    try {
      result = await widget.authService.sendPasswordResetEmail(_email.text);
    } catch (_) {
      result = const AuthResult(AuthResultCode.failure,
          'Could not send the recovery link. Check your connection and try again.');
    }
    if (!mounted || _leaving) return;
    setState(() {
      _busy = false;
      _error = result.isSuccess ? null : result.message;
      if (result.isSuccess) {
        _step = _RecoveryStep.link;
        _resendSeconds = 60;
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted || _leaving || timer.tick >= 60) timer.cancel();
          if (mounted && !_leaving) {
            setState(() => _resendSeconds = (60 - timer.tick).clamp(0, 60));
          }
        });
      }
    });
    if (result.isSuccess) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: LuxuryAuthPalette.ivory,
        child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: (constraints.maxWidth * .105).clamp(30.0, 78.0),
                    vertical: 30,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 60)
                          .clamp(0, double.infinity),
                    ),
                    child: Center(
                        child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 260),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                                  begin: const Offset(.035, 0),
                                  end: Offset.zero)
                              .animate(animation),
                          child: child,
                        ),
                      ),
                      child: KeyedSubtree(
                        key: ValueKey(_step),
                        child: _content(),
                      ),
                    )),
                  ),
                )),
      );

  Widget _content() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: LuxuryAuthPalette.paleGold,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Text(
                    _step == _RecoveryStep.email
                        ? 'Step 1 of 2'
                        : 'Step 2 of 2',
                    style: const TextStyle(
                        color: LuxuryAuthPalette.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _heading(),
          const SizedBox(height: 24),
          if (_step == _RecoveryStep.email) _emailContent(),
          if (_step == _RecoveryStep.link) _emailLinkContent(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!,
                  style: const TextStyle(
                      color: Color(0xFFB42318),
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ),
          const SizedBox(height: 25),
          if (_step == _RecoveryStep.link)
            _primaryButton(
                'Back to Sign In', Icons.login_rounded, _leaveRecovery)
          else ...[
            _primaryButton('Send Reset Link', Icons.send_rounded, _sendLink),
            const SizedBox(height: 15),
            _backButton(),
          ],
        ],
      );

  Widget _heading() {
    final (title, subtitle, icon) = switch (_step) {
      _RecoveryStep.email => (
          'Forgot Password',
          'Reset your Lotus ERP password by email.',
          Icons.mail_outline_rounded
        ),
      _RecoveryStep.link => (
          'Check Your Email',
          'Finish resetting your password in your browser.',
          Icons.mark_email_read_outlined
        ),
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
                color: LuxuryAuthPalette.paleGold,
                borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: LuxuryAuthPalette.darkGold, size: 33)),
        const SizedBox(width: 16),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  color: LuxuryAuthPalette.ink,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1.1)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: const TextStyle(
                  color: LuxuryAuthPalette.mutedInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w500)),
        ])),
      ]),
      const SizedBox(height: 14),
      Container(
          width: 95,
          height: 3,
          decoration:
              const BoxDecoration(gradient: LuxuryAuthPalette.goldGradient)),
    ]);
  }

  Widget _emailContent() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Enter your registered email address.',
              style: TextStyle(
                  color: LuxuryAuthPalette.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          _field(_email, 'Registered email address', Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email]),
          const SizedBox(height: 8),
          const Text(
            'Open the link in your email to choose a new password.',
            style: TextStyle(
                color: LuxuryAuthPalette.mutedInk,
                fontSize: 12,
                fontWeight: FontWeight.w500),
          ),
        ],
      );

  Widget _emailLinkContent() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF5DC),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(children: [
              Expanded(
                  child: Text(
                      'If registered, a reset link will arrive at\n${_email.text.trim()}',
                      style: const TextStyle(
                          color: LuxuryAuthPalette.ink,
                          fontSize: 15,
                          height: 1.5,
                          fontWeight: FontWeight.w600))),
              TextButton(
                  style: _linkStyle,
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            _timer?.cancel();
                            _step = _RecoveryStep.email;
                            _error = null;
                          }),
                  child: const Text('Change')),
            ]),
          ),
          const SizedBox(height: 22),
          _instruction(Icons.drafts_outlined,
              'Open the password reset email from Lotus ERP and click the link inside.'),
          _instruction(Icons.lock_outline_rounded,
              'Save a new password with at least 8 characters, including a letter and a number.'),
          _instruction(Icons.laptop_windows_outlined,
              'Return to Lotus ERP and sign in with your new password.'),
          Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('No email? Check Spam or Junk.',
                    style: TextStyle(
                        color: LuxuryAuthPalette.mutedInk, fontSize: 14)),
                TextButton.icon(
                    style: _linkStyle,
                    onPressed: _busy || _resendSeconds > 0 ? null : _sendLink,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(_resendSeconds > 0
                        ? 'Resend in ${_resendSeconds}s'
                        : 'Resend Link')),
              ]),
        ],
      );

  Widget _instruction(IconData icon, String message) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: LuxuryAuthPalette.darkGold, size: 21),
          const SizedBox(width: 12),
          Expanded(
              child: Text(message,
                  style: const TextStyle(
                      color: LuxuryAuthPalette.ink,
                      fontSize: 15,
                      height: 1.4,
                      fontWeight: FontWeight.w500))),
        ]),
      );

  Widget _field(TextEditingController controller, String hint, IconData icon,
          {TextInputType? keyboardType, Iterable<String>? autofillHints}) =>
      TextField(
        controller: controller,
        readOnly: _busy,
        keyboardType: keyboardType,
        autofillHints: autofillHints,
        autocorrect: false,
        onSubmitted: (_) => _sendLink(),
        style: const TextStyle(
            color: LuxuryAuthPalette.ink,
            fontSize: 17,
            fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              const TextStyle(color: LuxuryAuthPalette.mutedInk, fontSize: 16),
          prefixIcon: Icon(icon, color: LuxuryAuthPalette.ink),
          filled: true,
          fillColor: const Color(0xFFFEFCF9),
          contentPadding:
              const EdgeInsets.symmetric(vertical: 17, horizontal: 14),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                  color: LuxuryAuthPalette.outline, width: 1.3)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: const BorderSide(
                  color: LuxuryAuthPalette.darkGold, width: 1.8)),
        ),
      );

  Widget _primaryButton(String label, IconData icon, VoidCallback onPressed) =>
      Container(
        height: 58,
        decoration: BoxDecoration(
            gradient: LuxuryAuthPalette.goldGradient,
            borderRadius: BorderRadius.circular(16)),
        child: ElevatedButton.icon(
          onPressed: _busy ? null : onPressed,
          icon: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: LuxuryAuthPalette.ink))
              : Icon(icon, size: 22),
          label: Text(_busy ? 'Sending recovery link…' : label),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: LuxuryAuthPalette.ink,
            disabledForegroundColor: LuxuryAuthPalette.ink,
            textStyle:
                const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      );

  Widget _backButton() => SizedBox(
        height: 54,
        child: OutlinedButton.icon(
          onPressed: _leaveRecovery,
          icon: const Icon(Icons.arrow_back_rounded),
          label: Text(_busy ? 'Cancel and return' : 'Back to Sign In'),
          style: OutlinedButton.styleFrom(
            foregroundColor: LuxuryAuthPalette.ink,
            side: const BorderSide(color: LuxuryAuthPalette.ink, width: 1.4),
            textStyle:
                const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      );
}
