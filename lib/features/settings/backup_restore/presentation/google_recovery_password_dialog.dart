import 'package:flutter/material.dart';

Future<String?> showGoogleRecoveryPasswordDialog(BuildContext context,
        {ValueChanged<bool>? onEnableBackup}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _GoogleRecoveryPasswordDialog(onEnableBackup),
    );

class _GoogleRecoveryPasswordDialog extends StatefulWidget {
  const _GoogleRecoveryPasswordDialog(this.onEnableBackup);
  final ValueChanged<bool>? onEnableBackup;

  @override
  State<_GoogleRecoveryPasswordDialog> createState() =>
      _GoogleRecoveryPasswordDialogState();
}

class _GoogleRecoveryPasswordDialogState
    extends State<_GoogleRecoveryPasswordDialog> {
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _enable = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _continue() {
    if (_form.currentState!.validate()) {
      Navigator.of(context).pop(_password.text);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Connect Google account'),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                    'Confirm your Lotus ERP password online to link your company Google Drive for backups.'),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  autofocus: true,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Current Lotus ERP password'),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter your current password.'
                      : null,
                  onFieldSubmitted: (_) => _continue(),
                ),
                if (widget.onEnableBackup != null)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _enable,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('Enable Google Drive backup'),
                    subtitle: const Text(
                        'Include Drive in manual and scheduled backups. Keep your local settings.'),
                    onChanged: (value) {
                      setState(() => _enable = value ?? false);
                      widget.onEnableBackup!(_enable);
                    },
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          FilledButton(onPressed: _continue, child: const Text('Continue')),
        ],
      );
}
