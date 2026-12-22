import 'backup_schedule.dart';

class BackupSettings {
  const BackupSettings(
      {required this.localFolder,
      this.localEnabled = true,
      this.googleDriveEnabled = false,
      this.rotateDrive = false,
      this.schedule = const BackupSchedule()});
  final String localFolder;
  final bool localEnabled;
  final bool googleDriveEnabled;
  final bool rotateDrive;
  final BackupSchedule schedule;
  BackupSettings copyWith({
    String? localFolder,
    bool? localEnabled,
    bool? googleDriveEnabled,
    bool? rotateDrive,
    BackupSchedule? schedule,
  }) =>
      BackupSettings(
        localFolder: localFolder ?? this.localFolder,
        localEnabled: localEnabled ?? this.localEnabled,
        googleDriveEnabled: googleDriveEnabled ?? this.googleDriveEnabled,
        rotateDrive: rotateDrive ?? this.rotateDrive,
        schedule: schedule ?? this.schedule,
      );
  Map<String, dynamic> toJson() => {
        'localFolder': localFolder,
        'localEnabled': localEnabled,
        'googleDriveEnabled': googleDriveEnabled,
        'rotateDrive': rotateDrive,
        'schedule': schedule.toJson()
      };
  factory BackupSettings.fromJson(
          Map<String, dynamic> json, String defaultFolder) =>
      BackupSettings(
        localFolder: json['localFolder'] as String? ?? defaultFolder,
        localEnabled: json['localEnabled'] != false,
        googleDriveEnabled: json['googleDriveEnabled'] == true,
        rotateDrive: json['rotateDrive'] == true,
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
  final bool automatic;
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
      automatic: json['automatic'] == true,
      confirmedAt: DateTime.tryParse(json['confirmedAt'] as String? ?? ''),
      rotationGroup: json['rotationGroup'] as String?,
      missingMediaCount: (json['missingMediaCount'] as num?)?.toInt() ?? 0);
}
