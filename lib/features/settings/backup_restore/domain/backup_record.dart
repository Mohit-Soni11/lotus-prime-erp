import 'backup_schedule.dart';

class BackupSettings {
  const BackupSettings(
      {required this.localFolder,
      this.localEnabled = true,
      this.googleDriveEnabled = false,
      this.restoredFrom,
      this.schedule = const BackupSchedule()});
  final String localFolder;
  final bool localEnabled;
  final bool googleDriveEnabled;
  // Timestamp of the verified source, not a claim that a new copy was saved.
  final DateTime? restoredFrom;
  final BackupSchedule schedule;
  BackupSettings copyWith({
    String? localFolder,
    bool? localEnabled,
    bool? googleDriveEnabled,
    DateTime? restoredFrom,
    BackupSchedule? schedule,
  }) =>
      BackupSettings(
        localFolder: localFolder ?? this.localFolder,
        localEnabled: localEnabled ?? this.localEnabled,
        googleDriveEnabled: googleDriveEnabled ?? this.googleDriveEnabled,
        restoredFrom: restoredFrom ?? this.restoredFrom,
        schedule: schedule ?? this.schedule,
      );
  Map<String, dynamic> toJson() => {
        'localFolder': localFolder,
        'localEnabled': localEnabled,
        'googleDriveEnabled': googleDriveEnabled,
        if (restoredFrom != null)
          'restoredFrom': restoredFrom!.toUtc().toIso8601String(),
        'schedule': schedule.toJson()
      };
  factory BackupSettings.fromJson(
          Map<String, dynamic> json, String defaultFolder) =>
      BackupSettings(
        localFolder: json['localFolder'] as String? ?? defaultFolder,
        localEnabled: json['localEnabled'] != false,
        googleDriveEnabled: json['googleDriveEnabled'] == true,
        restoredFrom: DateTime.tryParse(json['restoredFrom'] as String? ?? ''),
        schedule: BackupSchedule.fromJson(
            Map<String, dynamic>.from(json['schedule'] as Map? ?? {})),
      );
}

class BackupRecord {
  const BackupRecord(
      {required this.id,
      required this.name,
      required this.createdAt,
      required this.size,
      required this.sha256,
      this.localPath,
      this.driveId,
      this.cloudError,
      this.contentId,
      this.movementId,
      this.automatic = false,
      this.confirmedAt,
      this.rotationGroup,
      this.localRequested = true,
      this.missingMediaCount = 0});
  final String id;
  final String name;
  final DateTime createdAt;
  final int size;
  final String sha256;
  final String? localPath;
  final String? driveId;
  final String? cloudError;
  final String? contentId, rotationGroup;

  /// Local comparison of saved business data, independent of app version.
  final String? movementId;
  final bool automatic;
  static bool managedName(String value) =>
      RegExp(r'^Lotus-ERP-Latest-[a-f0-9-]{36}\.lotusbackup$').hasMatch(value);

  /// Only a locally catalogued, complete upload can request a sync checkpoint.
  String? get verifiedSyncContent => driveId?.isNotEmpty == true &&
          confirmedAt != null &&
          cloudError == null &&
          missingMediaCount == 0 &&
          contentId != null &&
          RegExp(r'^[a-f0-9]{64}$').hasMatch(contentId!)
      ? contentId
      : null;
  bool get rolling => rotationGroup?.startsWith('latest-v1-') == true;

  static BackupRecord? latest(Iterable<BackupRecord> records) =>
      records.fold<BackupRecord?>(null,
          (a, b) => a == null || b.createdAt.isAfter(a.createdAt) ? b : a);

  BackupRecord atLocalPath(String filePath, String fileName) =>
      BackupRecord.fromJson(
          {...toJson(), 'localPath': filePath, 'name': fileName});
  final DateTime? confirmedAt;
  final bool localRequested;
  final int missingMediaCount;

  BackupRecord _copy(
          {String? fileId,
          String? issue,
          bool? keep,
          bool dropLocal = false,
          bool? scheduled,
          DateTime? checked,
          String? group}) =>
      BackupRecord(
          id: id,
          name: name,
          createdAt: createdAt,
          size: size,
          sha256: sha256,
          localPath: dropLocal ? null : localPath,
          driveId: fileId,
          cloudError: issue,
          localRequested: keep ?? localRequested,
          missingMediaCount: missingMediaCount,
          contentId: contentId,
          movementId: movementId,
          automatic: scheduled ?? automatic,
          confirmedAt: checked,
          rotationGroup: group ?? rotationGroup);
  BackupRecord withLocalPreference(bool requested,
          {bool? scheduled, String? group}) =>
      _copy(
          keep: requested,
          fileId: driveId,
          issue: cloudError,
          scheduled: scheduled,
          checked: confirmedAt,
          group: group);
  BackupRecord uploaded(String fileId) =>
      _copy(fileId: fileId, checked: DateTime.now().toUtc());
  BackupRecord withoutLocalCopy() =>
      _copy(fileId: driveId, dropLocal: true, checked: confirmedAt);
  BackupRecord uploadFailed(String message) => _copy(issue: message);
  BackupRecord get localOnly => _copy();
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'size': size,
        'sha256': sha256,
        'localPath': localPath,
        'driveId': driveId,
        'cloudError': cloudError,
        'localRequested': localRequested,
        'contentId': contentId,
        if (movementId != null) 'movementId': movementId,
        'automatic': automatic,
        'confirmedAt': confirmedAt?.toIso8601String(),
        'rotationGroup': rotationGroup,
        'missingMediaCount': missingMediaCount,
      };
  factory BackupRecord.fromJson(Map<String, dynamic> json) => BackupRecord(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      size: (json['size'] as num).toInt(),
      sha256: json['sha256'] as String,
      localPath: json['localPath'] as String?,
      driveId: json['driveId'] as String?,
      cloudError: json['cloudError'] as String?,
      localRequested: json['localRequested'] != false,
      contentId: json['contentId'] as String?,
      movementId: json['movementId'] as String?,
      automatic: json['automatic'] == true,
      confirmedAt: DateTime.tryParse(json['confirmedAt'] as String? ?? ''),
      rotationGroup: json['rotationGroup'] as String?,
      missingMediaCount: (json['missingMediaCount'] as num?)?.toInt() ?? 0);
}
