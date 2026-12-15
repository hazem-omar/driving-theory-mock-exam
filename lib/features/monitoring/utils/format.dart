import '../data/fields.dart';

/// 245 seconds -> "4m 05s"
String formatDuration(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  final seconds = totalSeconds % 60;
  return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
}

/// Turns a status value into readable text for the examiner.
String statusLabel(String status) {
  switch (status) {
    case Fields.submitted:
      return 'finished the exam';
    case Fields.quit:
      return 'left the exam';
    case Fields.timedOut:
      return 'ran out of time';
    default:
      return 'is taking the exam';
  }
}
