import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../domain/entities/consultation_submission.dart';
import '../models/consultation_submission_model.dart';

abstract interface class ConsultationRemoteDataSource {
  Future<ConsultationSubmissionResult> saveConsultation(
    ConsultationSubmission submission,
  );
}

class ConsultationRemoteDataSourceImpl
    implements ConsultationRemoteDataSource {
  final ApiClient apiClient;

  const ConsultationRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<ConsultationSubmissionResult> saveConsultation(
    ConsultationSubmission submission,
  ) async {
    final requestModel = ConsultationSubmissionModel.fromEntity(submission);
    final response = await apiClient.post(
      ApiEndpoints.saveConsultation,
      data: requestModel.toJson(),
    );

    final body = response.data;
    if (body is Map<String, dynamic>) {
      return ConsultationSubmissionResponseModel.fromJson(body).toEntity();
    }
    return const ConsultationSubmissionResult();
  }
}
