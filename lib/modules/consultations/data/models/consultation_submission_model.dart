import '../../domain/entities/consultation_submission.dart';

class ConsultationSubmissionModel {
  final String? consultationId;
  final String patientId;
  final String? session;
  final int? tokenNumber;
  final ConsultationDetailsModel consultation;
  final List<ConsultationMedicationModel> medications;
  final List<ConsultationAllergyModel> allergies;
  final List<ConsultationImmunizationModel> immunizations;

  const ConsultationSubmissionModel({
    this.consultationId,
    required this.patientId,
    this.session,
    this.tokenNumber,
    required this.consultation,
    this.medications = const [],
    this.allergies = const [],
    this.immunizations = const [],
  });

  factory ConsultationSubmissionModel.fromEntity(
    ConsultationSubmission entity,
  ) {
    return ConsultationSubmissionModel(
      consultationId: entity.consultationId,
      patientId: entity.patientId,
      session: entity.session,
      tokenNumber: entity.tokenNumber,
      consultation: ConsultationDetailsModel(
        timeTaken: entity.consultation.timeTaken,
        consultationNote: entity.consultation.consultationNote,
      ),
      medications: entity.medications
          .map(ConsultationMedicationModel.fromEntity)
          .toList(growable: false),
      allergies: entity.allergies
          .map(ConsultationAllergyModel.fromEntity)
          .toList(growable: false),
      immunizations: entity.immunizations
          .map(ConsultationImmunizationModel.fromEntity)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (_nonEmpty(consultationId) != null)
        'consultationId': _nonEmpty(consultationId),
      'patientId': patientId,
      if (_nonEmpty(session) != null) 'session': _nonEmpty(session),
      if (tokenNumber != null) 'tokenNumber': tokenNumber,
      'consultation': consultation.toJson(),
      'medications': medications.map((m) => m.toJson()).toList(growable: false),
      'allergies': allergies.map((a) => a.toJson()).toList(growable: false),
      'immunizations':
          immunizations.map((i) => i.toJson()).toList(growable: false),
    };
  }
}

class ConsultationDetailsModel {
  final String timeTaken;
  final String consultationNote;

  const ConsultationDetailsModel({
    required this.timeTaken,
    required this.consultationNote,
  });

  Map<String, dynamic> toJson() {
    return {
      'timeTaken': timeTaken,
      'consultationNote': consultationNote,
    };
  }
}

class ConsultationMedicationModel {
  final String? consultationId;
  final String medicationName;
  final String? dosage;
  final String? route;
  final String? frequency;
  final String? startDate;
  final String? endDate;
  final String? prescribedBy;
  final String? status;
  final String? instructions;
  final String? notes;

  const ConsultationMedicationModel({
    this.consultationId,
    required this.medicationName,
    this.dosage,
    this.route,
    this.frequency,
    this.startDate,
    this.endDate,
    this.prescribedBy,
    this.status,
    this.instructions,
    this.notes,
  });

  factory ConsultationMedicationModel.fromEntity(
    ConsultationMedication entity,
  ) {
    return ConsultationMedicationModel(
      consultationId: entity.consultationId,
      medicationName: entity.medicationName,
      dosage: entity.dosage,
      route: entity.route,
      frequency: entity.frequency,
      startDate: entity.startDate,
      endDate: entity.endDate,
      prescribedBy: entity.prescribedBy,
      status: entity.status,
      instructions: entity.instructions,
      notes: entity.notes,
    );
  }

  factory ConsultationMedicationModel.fromJson(Map<String, dynamic> json) {
    return ConsultationMedicationModel(
      consultationId: json['consultationId']?.toString(),
      medicationName: json['medicationName']?.toString() ?? '',
      dosage: json['dosage']?.toString(),
      route: json['route']?.toString(),
      frequency: json['frequency']?.toString(),
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
      prescribedBy: json['prescribedBy']?.toString(),
      status: json['status']?.toString(),
      instructions: json['instructions']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'medicationName': medicationName,
      if (_nonEmpty(dosage) != null) 'dosage': _nonEmpty(dosage),
      if (_nonEmpty(route) != null) 'route': _nonEmpty(route),
      if (_nonEmpty(frequency) != null) 'frequency': _nonEmpty(frequency),
      if (_nonEmpty(startDate) != null) 'startDate': _nonEmpty(startDate),
      if (_nonEmpty(endDate) != null) 'endDate': _nonEmpty(endDate),
      if (_nonEmpty(prescribedBy) != null)
        'prescribedBy': _nonEmpty(prescribedBy),
      if (_nonEmpty(status) != null) 'status': _nonEmpty(status),
      if (_nonEmpty(instructions) != null)
        'instructions': _nonEmpty(instructions),
      if (_nonEmpty(notes) != null) 'notes': _nonEmpty(notes),
    };
  }

  ConsultationMedication toEntity() => ConsultationMedication(
    consultationId: consultationId,
    medicationName: medicationName,
    dosage: dosage,
    route: route,
    frequency: frequency,
    startDate: startDate,
    endDate: endDate,
    prescribedBy: prescribedBy,
    status: status,
    instructions: instructions,
    notes: notes,
  );
}

class ConsultationAllergyModel {
  final String? consultationId;
  final String allergen;
  final String? reaction;
  final String? severity;
  final String? onsetDate;
  final String? status;
  final String? notes;

  const ConsultationAllergyModel({
    this.consultationId,
    required this.allergen,
    this.reaction,
    this.severity,
    this.onsetDate,
    this.status,
    this.notes,
  });

  factory ConsultationAllergyModel.fromEntity(ConsultationAllergy entity) {
    return ConsultationAllergyModel(
      consultationId: entity.consultationId,
      allergen: entity.allergen,
      reaction: entity.reaction,
      severity: entity.severity,
      onsetDate: entity.onsetDate,
      status: entity.status,
      notes: entity.notes,
    );
  }

  factory ConsultationAllergyModel.fromJson(Map<String, dynamic> json) {
    return ConsultationAllergyModel(
      consultationId: json['consultationId']?.toString(),
      allergen: json['allergen']?.toString() ?? '',
      reaction: json['reaction']?.toString(),
      severity: json['severity']?.toString(),
      onsetDate: json['onsetDate']?.toString(),
      status: json['status']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'allergen': allergen,
      if (_nonEmpty(reaction) != null) 'reaction': _nonEmpty(reaction),
      if (_nonEmpty(severity) != null) 'severity': _nonEmpty(severity),
      if (_nonEmpty(onsetDate) != null) 'onsetDate': _nonEmpty(onsetDate),
      if (_nonEmpty(status) != null) 'status': _nonEmpty(status),
      if (_nonEmpty(notes) != null) 'notes': _nonEmpty(notes),
    };
  }

  ConsultationAllergy toEntity() => ConsultationAllergy(
    consultationId: consultationId,
    allergen: allergen,
    reaction: reaction,
    severity: severity,
    onsetDate: onsetDate,
    status: status,
    notes: notes,
  );
}

class ConsultationImmunizationModel {
  final String? consultationId;
  final String vaccineName;
  final String? dose;
  final String? administeredDate;
  final String? nextDueDate;
  final String? administeredBy;
  final String? lotNumber;
  final String? notes;

  const ConsultationImmunizationModel({
    this.consultationId,
    required this.vaccineName,
    this.dose,
    this.administeredDate,
    this.nextDueDate,
    this.administeredBy,
    this.lotNumber,
    this.notes,
  });

  factory ConsultationImmunizationModel.fromEntity(
    ConsultationImmunization entity,
  ) {
    return ConsultationImmunizationModel(
      consultationId: entity.consultationId,
      vaccineName: entity.vaccineName,
      dose: entity.dose,
      administeredDate: entity.administeredDate,
      nextDueDate: entity.nextDueDate,
      administeredBy: entity.administeredBy,
      lotNumber: entity.lotNumber,
      notes: entity.notes,
    );
  }

  factory ConsultationImmunizationModel.fromJson(Map<String, dynamic> json) {
    return ConsultationImmunizationModel(
      consultationId: json['consultationId']?.toString(),
      vaccineName: json['vaccineName']?.toString() ?? '',
      dose: json['dose']?.toString(),
      administeredDate: json['administeredDate']?.toString(),
      nextDueDate: json['nextDueDate']?.toString(),
      administeredBy: json['administeredBy']?.toString(),
      lotNumber: json['lotNumber']?.toString(),
      notes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'vaccineName': vaccineName,
      if (_nonEmpty(dose) != null) 'dose': _nonEmpty(dose),
      if (_nonEmpty(administeredDate) != null)
        'administeredDate': _nonEmpty(administeredDate),
      if (_nonEmpty(nextDueDate) != null) 'nextDueDate': _nonEmpty(nextDueDate),
      if (_nonEmpty(administeredBy) != null)
        'administeredBy': _nonEmpty(administeredBy),
      if (_nonEmpty(lotNumber) != null) 'lotNumber': _nonEmpty(lotNumber),
      if (_nonEmpty(notes) != null) 'notes': _nonEmpty(notes),
    };
  }

  ConsultationImmunization toEntity() => ConsultationImmunization(
    consultationId: consultationId,
    vaccineName: vaccineName,
    dose: dose,
    administeredDate: administeredDate,
    nextDueDate: nextDueDate,
    administeredBy: administeredBy,
    lotNumber: lotNumber,
    notes: notes,
  );
}

class ConsultationSubmissionResponseModel {
  final SavedConsultationRecord? consultation;
  final List<ConsultationMedicationModel> medications;
  final List<ConsultationAllergyModel> allergies;
  final List<ConsultationImmunizationModel> immunizations;

  const ConsultationSubmissionResponseModel({
    this.consultation,
    this.medications = const [],
    this.allergies = const [],
    this.immunizations = const [],
  });

  factory ConsultationSubmissionResponseModel.fromJson(
    Map<String, dynamic> json,
  ) {
    final consultationJson = json['consultation'];
    return ConsultationSubmissionResponseModel(
      consultation: consultationJson is Map<String, dynamic>
          ? SavedConsultationRecord(
              consultationId: consultationJson['consultationId']?.toString(),
              consultationDate:
                  consultationJson['consultationDate']?.toString(),
              consultationTime:
                  consultationJson['consultationTime']?.toString(),
              consultationNotes:
                  consultationJson['consultationNotes']?.toString(),
              doctorId: consultationJson['doctorId']?.toString(),
              doctorName: consultationJson['doctorName']?.toString(),
              doctorDesignation:
                  consultationJson['doctorDesignation']?.toString(),
              session: consultationJson['session']?.toString(),
              tokenNumber:
                  (consultationJson['tokenNumber'] as num?)?.toInt(),
              status: consultationJson['status']?.toString(),
            )
          : null,
      medications: _mapList(
        json['medications'],
        ConsultationMedicationModel.fromJson,
      ),
      allergies: _mapList(
        json['allergies'],
        ConsultationAllergyModel.fromJson,
      ),
      immunizations: _mapList(
        json['immunizations'],
        ConsultationImmunizationModel.fromJson,
      ),
    );
  }

  ConsultationSubmissionResult toEntity() => ConsultationSubmissionResult(
    consultation: consultation,
    medications:
        medications.map((m) => m.toEntity()).toList(growable: false),
    allergies: allergies.map((a) => a.toEntity()).toList(growable: false),
    immunizations:
        immunizations.map((i) => i.toEntity()).toList(growable: false),
  );

  static List<T> _mapList<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) mapper,
  ) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(mapper)
        .toList(growable: false);
  }
}

String? _nonEmpty(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
