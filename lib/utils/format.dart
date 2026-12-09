import 'package:intl/intl.dart';

/// "5 минутын өмнө", "2 өдрийн өмнө" гэх мэт
String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'Дөнгөж сая';
  if (diff.inMinutes < 60) return '${diff.inMinutes} мин өмнө';
  if (diff.inHours < 24) return '${diff.inHours} цагийн өмнө';
  if (diff.inDays < 7) return '${diff.inDays} өдрийн өмнө';
  return formatDate(date);
}

String formatDate(DateTime date) => DateFormat('yyyy.MM.dd').format(date);

String formatDateTime(DateTime date) =>
    DateFormat('yyyy.MM.dd  HH:mm').format(date);

/// 50000 → "50,000₮"
String formatMoney(int amount) => '${NumberFormat('#,###').format(amount)}₮';
