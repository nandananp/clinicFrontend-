import '../entities/patient_directory_entry.dart';
import '../entities/patient_queue_page.dart';
import '../entities/patient_registration.dart';

abstract interface class PatientRepository {
  Future<String> registerPatient(PatientRegistration registration);
  Future<List<PatientDirectoryEntry>> fetchPatients();
  Future<void> addToQueue({required String patientId, required String doctorId, required String consultationDate, required String session, required String consultationNotes});
  Future<PatientQueuePage> fetchPatientQueue({
    required String consultationDate,
    required String session,
    required int page,
    required int size,
  });
}
