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
      await widget.controller.changeRecoveryMobile(number.text, password.text);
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
          title: Text(verified ? 'Mobile updated' : 'Change recovery mobile'),
          content: SizedBox(
              width: 450,
              child: SingleChildScrollView(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: verified
                          ? [
                              const Text(
                                  'Your owner profile and recovery mobile have been updated. Earlier copies may still accept the previous number with both verified accounts.')
                            ]
                          : [
                              const Text(
                                  'This also updates the mobile number on your owner profile. Confirm your Lotus ERP password. No SMS will be sent.'),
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
                                      labelText: 'New mobile number',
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
                  child: const Text('Verify and update')),
          ]));
}
