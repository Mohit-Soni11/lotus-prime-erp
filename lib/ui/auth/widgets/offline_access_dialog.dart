import 'package:flutter/material.dart';
import '../../../features/authentication/application/auth_service.dart';

class OfflineAccessDialog extends StatefulWidget {
  const OfflineAccessDialog({super.key});
  @override
  State<OfflineAccessDialog> createState() => _OfflineAccessDialogState();
}

class _OfflineAccessDialogState extends State<OfflineAccessDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save(bool enable) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (enable) {
        await AuthService().enableOffline(_password.text);
      } else {
        await AuthService().offlineAccess?.clear();
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'Could not change access. Check your current password, internet and Windows Hello setup.');
      }
    } finally {
      if (mounted) {
        _password.clear();
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          title: const Text('Offline access on this PC'),
          content: SizedBox(
              width: 445,
              child: SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text(
                        'Allow Windows Hello to reopen this company for 24 hours, even after logout. This PC keeps a protected sign-in credential for cloud sync after reconnection. Only enable this on your private Windows account.'),
                    const SizedBox(height: 14),
                    TextField(
                        controller: _password,
                        enabled: !_busy,
                        obscureText: true,
                        enableSuggestions: false,
                        autocorrect: false,
                        decoration: const InputDecoration(
                            labelText: 'Current Lotus ERP password')),
                    if (_error != null)
                      Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    if (_busy) const LinearProgressIndicator()
                  ]))),
          actions: [
            TextButton(
                onPressed: _busy ? null : () => Navigator.pop(context),
                child: const Text('Cancel')),
            TextButton(
                onPressed: _busy ? null : () => _save(false),
                child: const Text('Disable')),
            FilledButton(
                onPressed: _busy ? null : () => _save(true),
                child: const Text('Enable for 24 hours')),
          ]);
}
