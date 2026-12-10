import '../entities/consultation_submission.dart';

abstract interface class ConsultationRepository {
  Future<ConsultationSubmissionResult> saveConsultation(
    ConsultationSubmission submission,
  );
}
