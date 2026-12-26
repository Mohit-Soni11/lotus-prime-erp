import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../../../../../core/storage/app_storage_paths.dart';
import '../../../../../core/storage/company_workspace.dart';
import '../../../../../config/db_config.dart';
import '../../../../../database/local_database/shop_database_schema.dart';

class BackupResource {
  const BackupResource(this.id, this.path, {this.schemaVersion});
  final String id;
  final String path;
  final int? schemaVersion;
  bool get isDatabase => schemaVersion != null;
}

class BackupLocations {
  const BackupLocations({
    required this.resources,
    required this.root,
    this.legacyIssuedInvoicesPath,
    this.protectedFolders = const [],
  });
  final List<BackupResource> resources;
  final Directory root;
  final String? legacyIssuedInvoicesPath;
  final List<String> protectedFolders;
  Directory get local => Directory(p.join(root.path, 'Local'));
  Directory get work => Directory(p.join(root.path, 'Work'));
  Directory get recovery => Directory(p.join(root.path, 'Recovery'));

  static Future<BackupLocations> discover() async {
    final documents = await AppStoragePaths.documentsDirectory();
    // Production uses a single verified storage root for all resources.
    final support =
        kReleaseMode ? documents : await AppStoragePaths.supportDirectory();
    final shop = kReleaseMode
        ? documents
        : await AppStoragePaths.shopDatabaseDirectory();
    final legacySupport = kReleaseMode && !CompanyWorkspace.active.secondary
        ? await getApplicationSupportDirectory()
        : null;
    final localAppData =
        Platform.isWindows ? Platform.environment['LOCALAPPDATA'] : null;
    final base = localAppData ?? (await getApplicationSupportDirectory()).path;
    return BackupLocations.forDirectories(
      documents: documents,
      shop: shop,
      support: support,
      legacySupport: legacySupport,
      protectedFolders: [
        Directory.systemTemp.path,
        if (Platform.isWindows)
          for (final key in ['TEMP', 'TMP'])
            if (Platform.environment[key]?.trim().isNotEmpty ?? false)
              Platform.environment[key]!,
        if (kReleaseMode) documents.path,
        if (kReleaseMode) File(Platform.resolvedExecutable).parent.path,
      ],
      root: await CompanyWorkspace.active.directory(Directory(kReleaseMode
          ? p.join(base, AppStoragePaths.productionFolder, 'Backups')
          : p.join(base, '${AppStoragePaths.productionFolder} Development',
              'Backups'))),
    );
  }

  factory BackupLocations.forDirectories({
    required Directory documents,
    required Directory shop,
    required Directory support,
    required Directory root,
    Directory? legacySupport,
    List<String> protectedFolders = const [],
  }) {
    return BackupLocations(
      root: root,
      protectedFolders: protectedFolders,
      legacyIssuedInvoicesPath: legacySupport == null
          ? null
          : p.join(legacySupport.path, 'lotus_erp', 'issued_invoices'),
      resources: [
        BackupResource('business', p.join(documents.path, DbConfig.dbName),
            schemaVersion: DbConfig.schemaVersion),
        BackupResource('shop', p.join(shop.path, 'erp_master_db.db'),
            schemaVersion: ShopDatabaseSchema.currentVersion),
        BackupResource(
            'captured_media', p.join(documents.path, 'Lotus ERP', 'media')),
        BackupResource('supplier_bills',
            p.join(documents.path, 'lotus_erp', 'supplier_bills')),
        BackupResource('girvi_item_photos',
            p.join(documents.path, 'lotus_erp', 'girvi_item_photos')),
        BackupResource('girvi_kyc_photos',
            p.join(documents.path, 'lotus_erp', 'girvi_kyc_photos')),
        BackupResource('issued_invoices',
            p.join(support.path, 'lotus_erp', 'issued_invoices')),
        BackupResource('girvi_documents',
            p.join(support.path, 'lotus_erp', 'girvi_documents')),
        BackupResource(
            'customer_media', p.join(support.path, 'customer_media')),
        BackupResource('profile', p.join(support.path, 'profile')),
        BackupResource(
            'external_media', p.join(support.path, 'recovered_media')),
        BackupResource('shop_identity', p.join(support.path, 'shop_identity')),
        BackupResource(
            'shop_documents', p.join(support.path, 'shop_documents')),
      ],
    );
  }

  void validateDestination(String folder) {
    if (!p.isAbsolute(folder)) {
      throw StateError('Choose an absolute backup folder.');
    }
    final target = p.normalize(p.absolute(folder));
    for (final unsafe in [...protectedFolders, work.path]) {
      if (p.equals(target, unsafe) || p.isWithin(unsafe, target)) {
        throw StateError(
            'Choose a permanent backup folder outside temporary, program and business files.');
      }
    }
    final legacy = legacyIssuedInvoicesPath;
    if (legacy != null &&
        (p.equals(legacy, target) || p.isWithin(legacy, target))) {
      throw StateError('Choose a backup folder outside your business files.');
    }
    for (final resource
        in resources.where((resource) => !resource.isDatabase)) {
      if (p.equals(resource.path, target) ||
          p.isWithin(resource.path, target)) {
        throw StateError('Choose a backup folder outside your business files.');
      }
    }
  }
}
