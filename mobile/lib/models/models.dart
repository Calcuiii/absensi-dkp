import 'package:intl/intl.dart';

String? attendanceTime(Object? sample) {
  if (sample is! Map || sample['at'] is! String) return null;
  final stamp = DateTime.tryParse(sample['at'] as String);
  if (stamp == null) return null;
  return DateFormat('HH.mm')
      .format(stamp.toUtc().add(const Duration(hours: 7)));
}
