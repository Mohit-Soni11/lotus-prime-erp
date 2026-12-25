import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../application/backup_coordinator.dart';
import 'backup_workspace_theme.dart';

class BackupDestinationPanels extends StatelessWidget {
  const BackupDestinationPanels({
    super.key,
    required this.controller,
    required this.onChooseFolder,
    required this.onOpenFolder,
    required this.onConnectGoogle,
    required this.onLinkRecovery,
    required this.recoveryLinked,
    required this.recoveryAvailable,
    required this.onDisconnectGoogle,
    required this.onLocalEnabled,
    required this.onDriveEnabled,
  });

  final BackupCoordinator controller;
  final VoidCallback onChooseFolder;
  final VoidCallback onOpenFolder;
  final VoidCallback onConnectGoogle;
  final VoidCallback onLinkRecovery;
  final bool recoveryLinked;
  final bool recoveryAvailable;
  final VoidCallback onDisconnectGoogle;
  final ValueChanged<bool> onLocalEnabled;
  final ValueChanged<bool> onDriveEnabled;

  String _driveStatus(bool enabled) {
    if (!enabled) return 'Connected · Drive backup is off';
    if (controller.uploading) {
      return 'Connected · Uploading to Google Drive…';
    }
    if (controller.checkingHistory) {
      return 'Connected · Checking Drive history…';
    }
    if (controller.historyWarning case final String warning) return warning;
    final confirmed = controller.lastCloud?.confirmedAt;
    if (confirmed == null) return 'Connected · No verified copy listed yet';
    return 'Last verified · ${DateFormat('d MMM, h:mm a').format(confirmed.toLocal())}';
  }

  @override
  Widget build(BuildContext context) {
    final savingSelection =
        controller.busy && controller.phase == 'Saving backup settings';
    final disabled =
        (controller.busy && !savingSelection) || controller.restorePending;
    final localSelected = controller.settings!.localEnabled;
    final driveSelected = controller.settings!.googleDriveEnabled;
    final connected = controller.companyDriveConnected;
    final orphanedConnection = controller.drive.auth.connected && !connected;

    final local = BackupPanel(
      title: 'Local Backup',
      icon: Icons.folder_outlined,
      inlineAction: true,
      trailing: _DestinationButton(
        label: 'Local Backup',
        selected: localSelected,
        onPressed: disabled ? null : () => onLocalEnabled(!localSelected),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.folder_open_outlined,
              size: 22, color: BackupWorkspaceTheme.ink),
          SizedBox(width: 14),
          Text('Backup Folder',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 220, maxWidth: 330),
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                decoration: BoxDecoration(
                  color: BackupWorkspaceTheme.surface,
                  border: Border.all(color: BackupWorkspaceTheme.border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.folder_outlined,
                      color: BackupWorkspaceTheme.amber, size: 20),
                  const SizedBox(width: 9),
                  Flexible(
                      child: SelectableText(controller.settings!.localFolder,
                          maxLines: 1,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600))),
                ]),
              ),
              OutlinedButton.icon(
                  onPressed: disabled ? null : onChooseFolder,
                  icon: const Icon(Icons.folder_open_outlined, size: 18),
                  label: const Text('Choose Folder'),
                  style: OutlinedButton.styleFrom(
                      foregroundColor: BackupWorkspaceTheme.amber,
                      side:
                          const BorderSide(color: BackupWorkspaceTheme.gold))),
              OutlinedButton.icon(
                  onPressed: disabled && !controller.backgroundBackup
                      ? null
                      : onOpenFolder,
                  icon: const Icon(Icons.folder_open_rounded, size: 18),
                  label: const Text('Open Folder')),
            ]),
      ]),
    );

    final cloud = BackupPanel(
      title: 'Google Drive Backup',
      icon: Icons.add_to_drive_rounded,
      inlineAction: true,
      trailing: _DestinationButton(
        label: 'Google Drive Backup',
        selected: driveSelected,
        onPressed: disabled || (!driveSelected && !connected)
            ? null
            : () => onDriveEnabled(!driveSelected),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(connected ? Icons.verified_rounded : Icons.cloud_off_rounded,
              color: connected
                  ? BackupWorkspaceTheme.green
                  : BackupWorkspaceTheme.muted,
              size: 20),
          const SizedBox(width: 9),
          Expanded(
              child: Text(
                  connected
                      ? controller.drive.auth.email ??
                          'Company account connected'
                      : 'No company Google account connected',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [
          if (connected && !driveSelected)
            FilledButton.icon(
                onPressed: disabled ? null : () => onDriveEnabled(true),
                icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                label: const Text('Enable Drive backup')),
          OutlinedButton.icon(
              onPressed: disabled ? null : onConnectGoogle,
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: Text(
                  connected ? 'Reconnect Google' : 'Connect Google Account'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: BackupWorkspaceTheme.amber,
                  side: const BorderSide(color: BackupWorkspaceTheme.gold))),
          if (controller.drive.auth.connected)
            OutlinedButton.icon(
                onPressed: disabled ? null : onDisconnectGoogle,
                icon: const Icon(Icons.power_settings_new_rounded, size: 18),
                label: const Text('Disconnect'),
                style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC62828),
                    side: const BorderSide(color: Color(0xFFE35555)))),
          if (connected && recoveryAvailable && !recoveryLinked)
            OutlinedButton.icon(
                onPressed: disabled ? null : onLinkRecovery,
                icon: const Icon(Icons.password_rounded, size: 18),
                label: const Text('Link to this company')),
        ]),
        if (connected) ...[
          const SizedBox(height: 10),
          Text(_driveStatus(driveSelected),
              style: const TextStyle(
                  fontSize: 13,
                  color: BackupWorkspaceTheme.ink,
                  fontWeight: FontWeight.w700)),
        ],
        if (connected && controller.storage != null)
          _DriveUsage(controller.storage!),
        if (orphanedConnection) ...[
          const SizedBox(height: 10),
          const Text(
              'A saved Google connection belongs to a different company. Disconnect it or connect this company email.',
              style: TextStyle(
                  fontSize: 13,
                  color: BackupWorkspaceTheme.muted,
                  fontWeight: FontWeight.w600)),
        ],
        if (!controller.drive.auth.configured) ...[
          const SizedBox(height: 10),
          const Text('Google Drive is unavailable in this build.',
              style:
                  TextStyle(fontSize: 13, color: BackupWorkspaceTheme.muted)),
        ],
      ]),
    );

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 1050
          ? Column(children: [local, const SizedBox(height: 16), cloud])
          : IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  Expanded(child: local),
                  const SizedBox(width: 16),
                  Expanded(child: cloud)
                ])),
    );
  }
}

class _DriveUsage extends StatelessWidget {
  const _DriveUsage(this.space);
  final ({int used, int? limit}) space;
  String _size(int bytes) => bytes >= 1000000000
      ? '${(bytes / 1e9).toStringAsFixed(2)} GB'
      : '${(bytes / 1e6).toStringAsFixed(1)} MB';
  @override
  Widget build(BuildContext context) {
    final limit = space.limit;
    final used = space.used;
    final ratio =
        limit == null || limit <= 0 ? null : (used / limit).clamp(0.0, 1.0);
    return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (ratio != null)
            LinearProgressIndicator(
                value: ratio,
                color:
                    ratio > .9 ? Colors.deepOrange : BackupWorkspaceTheme.green,
                backgroundColor: BackupWorkspaceTheme.border),
          const SizedBox(height: 6),
          Text(
              'Google storage · ${_size(used)} used${limit == null ? '' : ' · ${_size((limit - used).clamp(0, limit))} free'}',
              style: const TextStyle(
                  fontSize: 12, color: BackupWorkspaceTheme.muted))
        ]));
  }
}

class _DestinationButton extends StatelessWidget {
  const _DestinationButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: onPressed == null
            ? '$label is unavailable while backup is in progress or Google Drive is not connected.'
            : '$label ${selected ? 'selected' : 'not selected'}',
        child: IconButton(
          onPressed: onPressed,
          icon: Icon(
              selected ? Icons.check_circle_rounded : Icons.add_circle_outline,
              size: 22),
          style: IconButton.styleFrom(
            backgroundColor: selected
                ? BackupWorkspaceTheme.gold
                : BackupWorkspaceTheme.surface,
            foregroundColor: BackupWorkspaceTheme.ink,
            side: BorderSide(
                color: selected
                    ? BackupWorkspaceTheme.gold
                    : BackupWorkspaceTheme.border),
            fixedSize: const Size(40, 40),
          ),
        ),
      );
}
