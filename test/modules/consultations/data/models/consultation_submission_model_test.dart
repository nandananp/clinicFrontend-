import 'package:clinic_app/modules/consultations/data/models/consultation_submission_model.dart';
import 'package:clinic_app/modules/consultations/domain/entities/consultation_submission.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('serializes ConsultationSubmissionModel to backend request contract', () {
    const entity = ConsultationSubmission(
      patientId: '101',
      session: 'MORNING',
      tokenNumber: 7,
      consultation: ConsultationDetails(
        timeTaken: '00:04:15',
        consultationNote: 'Symptoms: Fever\nDiagnosis: Viral fever',
      ),
      medications: [
        ConsultationMedication(
          medicationName: 'Paracetamol',
          dosage: '1 tablet • 500 mg',
          route: 'Oral',
          frequency: 'MORNING, NIGHT',
          startDate: '2026-12-10',
          prescribedBy: 'Dr. Example',
          status: 'ACTIVE',
          instructions: 'After food',
          notes: 'Duration: 5 days',
        ),
      ],
      allergies: [
        ConsultationAllergy(
          allergen: 'Penicillin',
          status: 'ACTIVE',
        ),
      ],
    );

    final json = ConsultationSubmissionModel.fromEntity(entity).toJson();

    expect(json, {
      'patientId': '101',
      'session': 'MORNING',
      'tokenNumber': 7,
      'consultation': {
        'timeTaken': '00:04:15',
        'consultationNote': 'Symptoms: Fever\nDiagnosis: Viral fever',
      },
      'medications': [
        {
          'medicationName': 'Paracetamol',
          'dosage': '1 tablet • 500 mg',
          'route': 'Oral',
          'frequency': 'MORNING, NIGHT',
          'startDate': '2026-12-10',
          'prescribedBy': 'Dr. Example',
          'status': 'ACTIVE',
          'instructions': 'After food',
          'notes': 'Duration: 5 days',
        },
      ],
      'allergies': [
        {
          'allergen': 'Penicillin',
          'status': 'ACTIVE',
        },
      ],
      'immunizations': <Map<String, dynamic>>[],
    });
  });

  test('deserializes PatientConsultationSubmissionResponse into entity', () {
    final model = ConsultationSubmissionResponseModel.fromJson({
      'consultation': {
        'consultationId': '00000000-0000-4000-8000-000000000010',
        'consultationDate': '2026-12-10',
        'consultationTime': '16:30:00',
        'consultationNotes': 'Viral fever',
        'doctorId': 'doc-1',
        'doctorName': 'Dr. Example',
        'doctorDesignation': 'MBBS',
        'session': 'EVENING',
        'tokenNumber': 12,
        'status': 'COMPLETED',
      },
      'medications': [
        {
          'consultationId': '00000000-0000-4000-8000-000000000010',
          'medicationName': 'Paracetamol',
          'dosage': '500 mg',
          'route': 'Oral',
          'frequency': 'MORNING, NIGHT',
          'status': 'ACTIVE',
        },
      ],
      'allergies': [
        {
          'consultationId': '00000000-0000-4000-8000-000000000010',
          'allergen': 'Penicillin',
          'status': 'ACTIVE',
        },
      ],
      'immunizations': const <Map<String, dynamic>>[],
    });

    final result = model.toEntity();
    expect(
      result.consultation?.consultationId,
      '00000000-0000-4000-8000-000000000010',
    );
    expect(result.consultation?.status, 'COMPLETED');
    expect(result.consultation?.tokenNumber, 12);
    expect(result.medications, hasLength(1));
    expect(result.medications.first.medicationName, 'Paracetamol');
    expect(result.allergies, hasLength(1));
    expect(result.allergies.first.allergen, 'Penicillin');
    expect(result.immunizations, isEmpty);
  });
}
