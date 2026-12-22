import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../application/backup_coordinator.dart';
import '../application/mobile_recovery.dart';

class MobileRecoveryDialog extends StatefulWidget {
  const MobileRecoveryDialog({super.key, required this.controller});
  final BackupCoordinator controller;

  @override
  State<MobileRecoveryDialog> createState() => _MobileRecoveryDialogState();
}

class _MobileRecoveryDialogState extends State<MobileRecoveryDialog> {
  final number = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  bool verified = false;
  String? error;

  @override
  void dispose() {
    number.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _enable() async {
    if (busy || verified) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.controller.setUpMobileRecovery(number.text, password.text);
      if (mounted) setState(() => verified = true);
    } catch (_) {
      if (mounted) {
        setState(() => error =
            widget.controller.error ?? 'Check your connection and try again.');
      }
    } finally {
      if (mounted) {
        password.clear();
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !busy,
      child: AlertDialog(
          icon: Icon(
              verified
                  ? Icons.verified_outlined
                  : Icons.phonelink_lock_outlined,
              size: 36),
          title: Text(
              verified ? 'Mobile recovery verified' : 'Set up mobile recovery'),
          content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: verified
                          ? [
                              const Text(
                                  'On a new PC, sign in with the same Lotus ERP and Google accounts. Enter this mobile number to open backups protected by this PC’s key.'),
                              const SizedBox(height: 12),
                              const Text(
                                  'Keep the original key for offline recovery. Set up mobile recovery again when a new PC creates its own backup key.')
                            ]
                          : [
                              const Text(
                                  'Use your owner profile number after signing in to Lotus ERP and Google. No SMS will be sent.'),
                              const SizedBox(height: 10),
                              const Text(
                                  'This saves an encrypted copy of this PC’s backup key in Google Drive and a separate unlock key in Firebase. Anyone with access to both accounts and the number can restore these backups.'),
                              const SizedBox(height: 16),
                              TextField(
                                  controller: number,
                                  enabled: !busy,
                                  keyboardType: TextInputType.phone,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(10)
                                  ],
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                      labelText: 'Registered mobile number',
                                      border: OutlineInputBorder())),
                              const SizedBox(height: 12),
                              TextField(
                                  controller: password,
                                  enabled: !busy,
                                  obscureText: true,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                      labelText: 'Current Lotus ERP password',
                                      border: OutlineInputBorder())),
                              if (busy) const LinearProgressIndicator(),
                              if (error != null)
                                Text(error!,
                                    style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .error))
                            ]))),
          actions: [
            TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: Text(verified ? 'Done' : 'Cancel')),
            if (!verified)
              FilledButton(
                  onPressed: busy ||
                          !MobileRecovery.isNumber(number.text) ||
                          password.text.isEmpty
                      ? null
                      : _enable,
                  child: const Text('Enable and verify')),
          ]));
}
