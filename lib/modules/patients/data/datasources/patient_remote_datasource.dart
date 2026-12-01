import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../domain/entities/patient_directory_entry.dart';
import '../../domain/entities/patient_registration.dart';
import '../../domain/entities/patient_queue_page.dart';

abstract interface class PatientRemoteDataSource {
  Future<String> registerPatient(PatientRegistration registration);
  Future<List<PatientDirectoryEntry>> fetchPatients();
  Future<void> addToQueue({
    required String patientId,
    required String doctorId,
    required String consultationDate,
    required String session,
    required String consultationNotes,
  });
  Future<PatientQueuePage> fetchPatientQueue({
    required String consultationDate,
    required String session,
    required int page,
    required int size,
  });
}

class PatientRemoteDataSourceImpl implements PatientRemoteDataSource {
  final ApiClient apiClient;

  const PatientRemoteDataSourceImpl({required this.apiClient});

  @override
  Future<String> registerPatient(PatientRegistration registration) async {
    final response = await apiClient.post(
      ApiEndpoints.registerPatient,
      data: {
        'clinicId': registration.clinicId,
        'firstName': registration.firstName,
        'lastName': registration.lastName,
        'dob': _dateOnly(registration.dateOfBirth),
        'gender': registration.gender,
        'contactNumber': registration.contactNumber,
        'email': registration.email,
        'address': registration.address,
        'bloodGroup': registration.bloodGroup,
        'emergencyContactName': registration.emergencyContactName,
        'emergencyContactNumber': registration.emergencyContactNumber,
      },
    );

    final body = response.data;
    if (body is String && body.trim().isNotEmpty) return body;
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      final patient = body['patient'];
      final id =
          body['patientId'] ??
          body['id'] ??
          (data is Map ? data['patientId'] ?? data['id'] : data) ??
          (patient is Map ? patient['patientId'] ?? patient['id'] : null);
      if (id != null) return id.toString();
      if (body['message'] != null) return body['message'].toString();
    }
    return 'Patient created successfully';
  }

  @override
  Future<List<PatientDirectoryEntry>> fetchPatients() async {
    final response = await apiClient.get(ApiEndpoints.patients);
    final records = _patientRecords(response.data);
    return records.map(PatientDirectoryEntry.fromJson).toList(growable: false);
  }

  @override
  Future<void> addToQueue({
    required String patientId,
    required String doctorId,
    required String consultationDate,
    required String session,
    required String consultationNotes,
  }) async {
    await apiClient.post(
      ApiEndpoints.addToDoctorQueue,
      data: {
        'patientId': patientId,
        'doctorId': doctorId,
        'consultationDate': consultationDate,
        'session': session,
        'consultationNotes': consultationNotes,
      },
    );
  }

  @override
  Future<PatientQueuePage> fetchPatientQueue({
    required String consultationDate,
    required String session,
    required int page,
    required int size,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.doctorQueuePatients,
      queryParameters: {
        'consultationDate': consultationDate,
        'session': session,
        'page': page,
        'size': size,
      },
    );
    final body = response.data;
    if (body is! Map<String, dynamic> || body['content'] is! List) {
      throw const FormatException('Invalid patient queue response.');
    }
    final content = (body['content'] as List)
        .map(_patientRecord)
        .map(PatientDirectoryEntry.fromJson)
        .toList(growable: false);
    return PatientQueuePage(
      patients: content,
      page: (body['number'] as num?)?.toInt() ?? page,
      size: (body['size'] as num?)?.toInt() ?? size,
      totalElements: (body['totalElements'] as num?)?.toInt() ?? content.length,
      totalPages:
          (body['totalPages'] as num?)?.toInt() ?? (content.isEmpty ? 0 : 1),
    );
  }

  List<Map<String, dynamic>> _patientRecords(dynamic body) {
    if (body is List) {
      return body.map(_patientRecord).toList(growable: false);
    }

    if (body is Map<String, dynamic>) {
      for (final key in const ['patients', 'data', 'content', 'items']) {
        final value = body[key];
        if (value is List) {
          return value.map(_patientRecord).toList(growable: false);
        }
        if (value is Map<String, dynamic>) {
          for (final nestedKey in const ['patients', 'items', 'content']) {
            final nestedValue = value[nestedKey];
            if (nestedValue is List) {
              return nestedValue.map(_patientRecord).toList(growable: false);
            }
          }
        }
      }
    }

    throw const FormatException('Invalid patient list response.');
  }

  Map<String, dynamic> _patientRecord(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    throw const FormatException('Invalid patient record in patient list.');
  }

  String _dateOnly(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
