part of 'backup_coordinator.dart';

enum RecoveryState { pending, checking, active, retry }

extension OwnerProtection on BackupCoordinator {
  static const _setup = 'company-first-setup-v1';
  static const _restore = 'company-drive-restore-v1';

  Future<void> markFirstSetup(String subject) =>
      drive.auth.secrets.write(_setup, subject);

  Future<void> rememberRestoredDrive(String subject) =>
      drive.auth.secrets.write(_restore, subject);

  Future<void> resumeSetup(
      {required Future<bool> Function() profileReady,
      required Future<void> Function() startSync}) async {
    final subject = drive.auth.subject;
    if (subject == null || !companyDriveConnected || busy || restorePending) {
      return;
    }
    final vault = drive.auth.secrets;
    final first = await vault.read(_setup) == subject;
    if (!companyDriveConnected ||
        drive.auth.subject != subject ||
        busy ||
        restorePending) {
      return;
    }
    final restored = await vault.read(_restore) == subject;
    if (first || restored) {
      if (!settings!.googleDriveEnabled) {
        await saveSettings(settings!.copyWith(googleDriveEnabled: true));
      }
      if (restored) await vault.delete(_restore);
    }
    if (!settings!.googleDriveEnabled || !companyDriveConnected) return;
    await ensureRecovery();
    if (ownerAuth != null && ownerAuth!.currentUserId == null) return;
    if (busy || restorePending || !await profileReady()) return;
    // Older installs can have a verified backup but no first-setup marker.
    // A manual restore still needs explicit review on the billing PC.
    if (!first &&
        (records.firstOrNull?.verifiedSyncContent == null ||
            settings?.restoredFrom != null)) {
      return;
    }
    if (records.isEmpty) {
      for (final db in locations.resources.where((r) => r.isDatabase)) {
        if (!await File(db.path).exists()) return;
      }
      background = true;
      try {
        await _saveBackup();
      } finally {
        background = false;
      }
    }
    if (records.isEmpty ||
        recoveryState != RecoveryState.active ||
        drive.auth.subject != subject ||
        !companyDriveConnected) {
      return;
    }
    await _requireCompanyDrive();
    await startSync();
    if (first) await vault.delete(_setup);
  }

  Future<void> ensureRecovery({bool retry = false}) async {
    if (_provisioning ||
        !companyDriveConnected ||
        restorePending ||
        keyProvider == null ||
        recoveryLinker == null ||
        busy) {
      return;
    }
    final account = ownerAuth ?? AuthService();
    if (account.offline || account.currentUserId == null) return;
    _provisioning = true;
    try {
      final subject = drive.auth.subject;
      final owner = await account.getUserDetails();
      final number = owner?['mobile'] as String?;
      if (subject == null ||
          number == null ||
          !MobileRecovery.isNumber(number)) {
        throw StateError('Check the registered mobile number.');
      }
      final binding = (subject, number);
      if (!retry &&
          _checkedBinding == binding &&
          _checkAfter?.isAfter(DateTime.now()) == true) {
        return;
      }
      _checkedBinding = binding;
      recoveryState = RecoveryState.checking;
      _emit();
      final session = await account.backupAuthorization(mobile: number);
      final key = await keyProvider!();
      final service = recoveryFactory(drive, session);
      Future<void> check() async {
        if (account.currentUserId != owner!['uid'] ||
            drive.auth.subject != subject ||
            !companyDriveConnected ||
            !await recoveryLinker!.isLinked(subject)) {
          throw StateError('Company account changed.');
        }
      }

      await check();
      await service.enableOwnerRecovery(key, linkedSubject: subject);
      await check();
      await service.enroll(number, key, linkedSubject: subject);
      await check();
      _checkAfter = DateTime.now().add(const Duration(hours: 24));
      recoveryState = RecoveryState.active;
    } catch (_) {
      _checkAfter = DateTime.now().add(const Duration(minutes: 5));
      recoveryState = RecoveryState.retry;
    } finally {
      _provisioning = false;
      _emit();
    }
  }

  String? get recoveryMobile =>
      companyDriveConnected && _checkedBinding?.$1 == drive.auth.subject
          ? _checkedBinding?.$2
          : null;

  Future<List<String>> automaticKeys() async {
    await _requireCompanyDrive();
    final session = await (ownerAuth ?? AuthService()).backupAuthorization();
    return recoveryFactory(drive, session).restoreKeys();
  }

  void resetProtection() {
    recoveryState = RecoveryState.pending;
    _checkedBinding = null;
    _checkAfter = null;
    _emit();
  }
}
