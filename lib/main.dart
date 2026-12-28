import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/app_config.dart';
import 'core/logging/app_logger.dart';
import 'core/router/app_router.dart';
import 'core/storage/production_storage_bootstrap.dart';
import 'core/storage/company_workspace.dart';
import 'core/storage/cache_maintenance.dart';
import 'database/db/app_database.dart';
import 'features/finance/ledger/data/finance_day_closure_repository.dart';
import 'theme/lotus_theme.dart';
import 'features/settings/backup_restore/application/backup_runtime.dart';
import 'features/settings/backup_restore/application/scheduled_backup_worker.dart';
import 'features/settings/backup_restore/application/windows_backup_task.dart';
import 'features/settings/backup_restore/application/backup_application_lease.dart';
import 'ui/startup/bootstrap_failure_app.dart';
import 'ui/startup/startup_progress_app.dart';
import 'ui/layout/backup_exit_guard.dart';
import 'ui/layout/windows_fullscreen.dart';

export 'ui/startup/bootstrap_failure_app.dart';

Future<void> main(List<String> arguments) async {
  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    FlutterError.onError = (details) {
      AppLogger.error(
        'Unhandled Flutter framework error.',
        error: details.exception,
        stackTrace: details.stack,
      );
      FlutterError.presentError(details);
    };
    PlatformDispatcher.instance.onError = (error, stackTrace) {
      AppLogger.error(
        'Unhandled platform error.',
        error: error,
        stackTrace: stackTrace,
      );
      return true;
    };

    final scheduled = arguments.contains(WindowsBackupTask.argument);
    if (Platform.isWindows && !scheduled) {
      // Let text fields, search and dismissible dialogs handle Escape first.
      FocusManager.instance.addLateKeyEventHandler(handleWindowShortcut);
    }
    final restart = arguments.contains('--lotus-restore-restart');
    // Windows shows the window on the first Flutter frame. Only a restore
    // restart needs a separate screen while the pending backup is applied.
    if (restart && !scheduled) {
      runApp(const RestoreRestartApp());
    }
    try {
      await CompanyWorkspace.initialize();
      if (kReleaseMode ||
          CompanyWorkspace.testCompany ||
          CompanyWorkspace.active.secondary) {
        SharedPreferences.setPrefix(CompanyWorkspace.active.preferencePrefix);
      }
    } catch (_) {
      if (scheduled) exit(1);
      runApp(const BootstrapFailureApp(
          errorMessage:
              'Could not open the protected company selection. Check your Windows account and restart Lotus ERP.'));
      return;
    }

    if (scheduled) {
      exit(await ScheduledBackupWorker.run());
    }
    await _launch(waitForPrevious: restart);
  }, (error, stackTrace) {
    AppLogger.error(
      'Uncaught zone error.',
      error: error,
      stackTrace: stackTrace,
    );
  });
}

Future<void> _launch({required bool waitForPrevious}) async {
  try {
    await _bootstrapApplication(waitForPrevious: waitForPrevious);
    runApp(
      ProviderScope(
        child: BackupExitGuard(
            navigator: appNavigatorKey,
            child: LotusERPApp(routerConfig: createAppRouter())),
      ),
    );
    CacheMaintenance.instance.start();
    BackupRuntime.instance.startScheduler();
  } catch (error, stackTrace) {
    try {
      await BackupRuntime.instance.releaseStartupLease();
    } catch (leaseError, leaseStackTrace) {
      AppLogger.error('Could not release the startup lease.',
          error: leaseError, stackTrace: leaseStackTrace);
    }
    AppLogger.error(
      'Application bootstrap failed.',
      error: error,
      stackTrace: stackTrace,
    );
    runApp(
      BootstrapFailureApp(
        errorMessage: _formatStartupError(error),
        onRetry: error is StorageUnavailableException
            ? () => _launch(waitForPrevious: waitForPrevious)
            : null,
      ),
    );
  }
}

Future<void> _bootstrapApplication({bool waitForPrevious = false}) async {
  await BackupRuntime.instance.bootstrap(waitForPrevious: waitForPrevious);
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  await Future.wait<void>([
    initAuthRouting(),
    FinanceDayClosureRepository(AppDatabase()).migrateLegacyLocks(),
  ], eagerError: true);
}

String _formatStartupError(Object error) {
  if (error is BackupStartupException) return error.message;
  if (error is StorageUnavailableException) return error.toString();
  if (error is FormatException) return error.message;
  return 'Startup failed. Please review local configuration and restart the app.';
}

class LotusERPApp extends StatelessWidget {
  final RouterConfig<Object> routerConfig;

  const LotusERPApp({
    super.key,
    required this.routerConfig,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: LotusTheme.workspace,
      builder: _readableTextScaleBuilder,
      routerConfig: routerConfig,
    );
  }
}

Widget _readableTextScaleBuilder(BuildContext context, Widget? child) {
  final media = MediaQuery.of(context);
  final currentScale = media.textScaler.scale(1.0);
  final targetScale = currentScale < 1.08 ? 1.08 : currentScale;
  return MediaQuery(
    data: media.copyWith(
      textScaler: TextScaler.linear(targetScale.clamp(1.08, 1.18).toDouble()),
    ),
    child: child ?? const SizedBox.shrink(),
  );
}
