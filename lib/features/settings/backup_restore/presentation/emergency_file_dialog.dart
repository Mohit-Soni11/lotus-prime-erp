import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../application/backup_coordinator.dart';
import '../data/emergency_recovery_file.dart';

class EmergencyFileDialog extends StatefulWidget {
  const EmergencyFileDialog({super.key, this.exportFrom});
  final BackupCoordinator? exportFrom;
  @override
  State<EmergencyFileDialog> createState() => _EmergencyFileDialogState();
}

class _EmergencyFileDialogState extends State<EmergencyFileDialog> {
  final pass = TextEditingController();
  final confirm = TextEditingController();
  bool busy = false;
  String? error;
  bool get exporting => widget.exportFrom != null;

  @override
  void dispose() {
    pass.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (busy) return;
    if (pass.text.trim().length < 12 ||
        (exporting && pass.text != confirm.text)) {
      setState(
          () => error = 'Use at least 12 characters and check the passphrase.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (exporting) {
        final path = await FilePicker.platform.saveFile(
            fileName: 'Lotus ERP Recovery.lotuskey',
            type: FileType.custom,
            allowedExtensions: ['lotuskey']);
        if (path == null || !mounted) return;
        final file = File(
            path.toLowerCase().endsWith('.lotuskey') ? path : '$path.lotuskey');
        final key = await widget.exportFrom!.revealRecoveryKey();
        final bytes = await EmergencyRecoveryFile.seal(key, pass.text);
        await file.create(exclusive: true);
        await file.writeAsBytes(bytes, flush: true);
        if (await EmergencyRecoveryFile.open(file, pass.text) != key) {
          throw const FormatException(
              'The recovery file did not pass verification.');
        }
        if (mounted) Navigator.pop(context, 'saved');
      } else {
        final picked = await FilePicker.platform
            .pickFiles(type: FileType.custom, allowedExtensions: ['lotuskey']);
        final path = picked?.files.single.path;
        if (path == null || !mounted) return;
        final key = await EmergencyRecoveryFile.open(File(path), pass.text);
        if (mounted) Navigator.pop(context, key);
      }
    } on FormatException catch (e) {
      error = e.message;
    } catch (_) {
      error = exporting
          ? 'Could not verify the export. Check owner access and choose a new file name.'
          : 'Could not open this recovery file.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(exporting
            ? 'Export emergency recovery file'
            : 'Open recovery file'),
        content: SizedBox(
            width: 410,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(exporting
                  ? 'Protect this PC’s backup key with a separate passphrase. Keep the file and passphrase apart from your backups. You need all three to recover offline.'
                  : 'Enter the passphrase you chose when exporting this file.'),
              for (final field in [pass, if (exporting) confirm])
                Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: TextField(
                        enabled: !busy,
                        controller: field,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                            labelText: field == pass
                                ? 'Passphrase · 12+ characters'
                                : 'Confirm passphrase',
                            border: const OutlineInputBorder()))),
              if (busy) const LinearProgressIndicator(),
              if (error != null)
                Text(error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error))
            ])),
        actions: [
          TextButton(
              onPressed: busy ? null : () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: busy ? null : _submit,
              child: Text(exporting ? 'Save and verify' : 'Choose file'))
        ],
      ));
}
