import 'samudra_widgets.dart' show monthName;

String attendanceDate(DateTime date) {
  const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  return '${days[date.weekday - 1]}, ${date.day} ${monthName(date.month)} ${date.year}';
}
