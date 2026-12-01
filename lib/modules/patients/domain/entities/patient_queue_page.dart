import 'patient_directory_entry.dart';

class PatientQueuePage {
  final List<PatientDirectoryEntry> patients;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  const PatientQueuePage({
    required this.patients,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });
}
