class ConsultationSubmission {
  final String? consultationId;
  final String patientId;
  final String? session;
  final int? tokenNumber;
  final ConsultationDetails consultation;
  final List<ConsultationMedication> medications;
  final List<ConsultationAllergy> allergies;
  final List<ConsultationImmunization> immunizations;

  const ConsultationSubmission({
    this.consultationId,
    required this.patientId,
    this.session,
    this.tokenNumber,
    required this.consultation,
    this.medications = const [],
    this.allergies = const [],
    this.immunizations = const [],
  });
}

class ConsultationDetails {
  final String timeTaken;
  final String consultationNote;

  const ConsultationDetails({
    required this.timeTaken,
    required this.consultationNote,
  });
}

class ConsultationMedication {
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

  const ConsultationMedication({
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
}

class ConsultationAllergy {
  final String? consultationId;
  final String allergen;
  final String? reaction;
  final String? severity;
  final String? onsetDate;
  final String? status;
  final String? notes;

  const ConsultationAllergy({
    this.consultationId,
    required this.allergen,
    this.reaction,
    this.severity,
    this.onsetDate,
    this.status,
    this.notes,
  });
}

class ConsultationImmunization {
  final String? consultationId;
  final String vaccineName;
  final String? dose;
  final String? administeredDate;
  final String? nextDueDate;
  final String? administeredBy;
  final String? lotNumber;
  final String? notes;

  const ConsultationImmunization({
    this.consultationId,
    required this.vaccineName,
    this.dose,
    this.administeredDate,
    this.nextDueDate,
    this.administeredBy,
    this.lotNumber,
    this.notes,
  });
}

class SavedConsultationRecord {
  final String? consultationId;
  final String? consultationDate;
  final String? consultationTime;
  final String? consultationNotes;
  final String? doctorId;
  final String? doctorName;
  final String? doctorDesignation;
  final String? session;
  final int? tokenNumber;
  final String? status;

  const SavedConsultationRecord({
    this.consultationId,
    this.consultationDate,
    this.consultationTime,
    this.consultationNotes,
    this.doctorId,
    this.doctorName,
    this.doctorDesignation,
    this.session,
    this.tokenNumber,
    this.status,
  });
}

class ConsultationSubmissionResult {
  final SavedConsultationRecord? consultation;
  final List<ConsultationMedication> medications;
  final List<ConsultationAllergy> allergies;
  final List<ConsultationImmunization> immunizations;

  const ConsultationSubmissionResult({
    this.consultation,
    this.medications = const [],
    this.allergies = const [],
    this.immunizations = const [],
  });
}
