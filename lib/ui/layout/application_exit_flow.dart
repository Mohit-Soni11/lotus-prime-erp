import 'dart:io';
import 'backup_exit_guard.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
import 'package:lotus_erp/features/business_day/application/business_exit_dependencies.dart';
import 'package:lotus_erp/features/notifications/data/business_day_alert_repository.dart';
import 'package:lotus_erp/features/authentication/application/auth_session_controller.dart';

abstract final class ApplicationExitFlow {
  static Future<void> run(BuildContext context) async {
    final services = BusinessExitDependencies();
    try {
      await services.exitService.requestExit(
        now: DateTime.now(),
        openClosing: (day) async {
          if (!context.mounted) return;
          final period = await services.closingPeriods.load(day);
          if (!context.mounted) return;
          await context.push<bool>(
              BusinessDayAlertRepository.dayBookLocation(
                day,
                'close',
                exitAfterClose: true,
              ),
              extra: period);
        },
        exitApplication: () async {
          if (!context.mounted) return;
          // An explicit business exit always requires credentials next time.
          if (!await BackupExitGuard.confirm(context)) return;
          await AuthSessionController.instance.signOut();
          await services.close();
          if (Platform.isAndroid || Platform.isIOS) {
            await SystemNavigator.pop();
          } else {
            exit(0);
          }
        },
      );
    } catch (error) {
      if (context.mounted) {
        AppFeedback.warning(context,
            message:
                'Day closing could not be completed. ${error.toString().replaceFirst('Bad state: ', '')}');
      }
    }
  }
}
