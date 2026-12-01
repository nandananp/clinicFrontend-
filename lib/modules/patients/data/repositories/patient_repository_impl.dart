import '../../domain/entities/patient_directory_entry.dart';
import '../../domain/entities/patient_queue_page.dart';
import '../../domain/entities/patient_registration.dart';
import '../../domain/repositories/patient_repository.dart';
import '../datasources/patient_remote_datasource.dart';

class PatientRepositoryImpl implements PatientRepository {
  final PatientRemoteDataSource dataSource;

  const PatientRepositoryImpl({required this.dataSource});

  @override
  Future<String> registerPatient(PatientRegistration registration) {
    return dataSource.registerPatient(registration);
  }

  @override
  Future<List<PatientDirectoryEntry>> fetchPatients() {
    return dataSource.fetchPatients();
  }

  @override
  Future<void> addToQueue({required String patientId, required String doctorId, required String consultationDate, required String session, required String consultationNotes}) => dataSource.addToQueue(patientId: patientId, doctorId: doctorId, consultationDate: consultationDate, session: session, consultationNotes: consultationNotes);

  @override
  Future<PatientQueuePage> fetchPatientQueue({required String consultationDate, required String session, required int page, required int size}) {
    return dataSource.fetchPatientQueue(consultationDate: consultationDate, session: session, page: page, size: size);
  }
}
