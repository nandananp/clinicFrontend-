import '../../domain/entities/consultation_submission.dart';
import '../../domain/repositories/consultation_repository.dart';
import '../datasources/consultation_remote_datasource.dart';

class ConsultationRepositoryImpl implements ConsultationRepository {
  final ConsultationRemoteDataSource dataSource;

  const ConsultationRepositoryImpl({required this.dataSource});

  @override
  Future<ConsultationSubmissionResult> saveConsultation(
    ConsultationSubmission submission,
  ) {
    return dataSource.saveConsultation(submission);
  }
}
