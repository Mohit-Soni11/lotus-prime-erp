part of 'cash_register_card.dart';

extension _TextExtension on Text {
  Text withColor(Color color) {
    return Text(
      data ?? '',
      key: key,
      style: (style ?? const TextStyle()).copyWith(color: color),
    );
  }
}
