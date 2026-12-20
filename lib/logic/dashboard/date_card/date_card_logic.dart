import 'dart:async';
import 'package:intl/intl.dart';

class DateCardModel {
  final String day;
  final String date;
  final String time;

  const DateCardModel({
    required this.day,
    required this.date,
    required this.time,
  });

  factory DateCardModel.empty() {
    return const DateCardModel(day: "--", date: "--", time: "--:--");
  }
}

/// Shared minute-resolution clock for the dashboard and document headers.
class DateCardLogic {
  DateCardLogic({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final _controller = StreamController<DateCardModel>.broadcast();
  Timer? _timer;

  Stream<DateCardModel> get timeStream => _controller.stream;
  DateCardModel get initialData => _format(_now());

  void init() {
    if (_timer != null || _controller.isClosed) return;
    _tick();
  }

  void _tick() {
    final now = _now();
    _controller.add(_format(now));
    // Align to the next minute even after a delayed frame or system sleep.
    final elapsed = Duration(
        seconds: now.second,
        milliseconds: now.millisecond,
        microseconds: now.microsecond);
    _timer = Timer(const Duration(minutes: 1) - elapsed, _tick);
  }

  DateCardModel _format(DateTime now) {
    try {
      return DateCardModel(
        day: DateFormat('EEEE').format(now).toUpperCase(),
        date: DateFormat('dd MMM yyyy').format(now),
        time: DateFormat('hh:mm a').format(now),
      );
    } catch (_) {
      return DateCardModel.empty();
    }
  }

  void dispose() {
    _timer?.cancel();
    _controller.close();
  }
}
