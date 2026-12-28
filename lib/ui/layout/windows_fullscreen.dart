import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/logging/app_logger.dart';

const _window = MethodChannel('lotus_erp/window');
const _exit = SingleActivator(LogicalKeyboardKey.escape, includeRepeats: false);
const _toggle = SingleActivator(LogicalKeyboardKey.f11, includeRepeats: false);

KeyEventResult handleWindowShortcut(KeyEvent event) {
  final keyboard = HardwareKeyboard.instance;
  if (_exit.accepts(event, keyboard)) {
    unawaited(_send('exitFullscreen'));
  } else if (_toggle.accepts(event, keyboard)) {
    unawaited(_send('toggleFullscreen'));
  } else {
    return KeyEventResult.ignored;
  }
  return KeyEventResult.handled;
}

Future<void> _send(String method) async {
  try {
    await _window.invokeMethod<void>(method);
  } on PlatformException catch (error) {
    AppLogger.warning('Could not change the window mode.', error: error);
  } on MissingPluginException catch (error) {
    AppLogger.warning('Window shortcuts need a rebuilt Windows app.',
        error: error);
  }
}
