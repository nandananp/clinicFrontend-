class PatientDirectoryEntry {
  final String id;
  final String name;
  final String? patientNumber;
  final String? contactNumber;
  final String? bloodGroup;
  final String? address;
  final String? consultationDate;
  final String? session;
  final int? tokenNumber;
  final String? status;
  final String? consultationNotes;

  const PatientDirectoryEntry({
    required this.id,
    required this.name,
    this.patientNumber,
    this.contactNumber,
    this.bloodGroup,
    this.address,
    this.consultationDate,
    this.session,
    this.tokenNumber,
    this.status,
    this.consultationNotes,
  });

  factory PatientDirectoryEntry.fromJson(Map<String, dynamic> json) {
    final id = _firstString(json, const ['patientId', 'id']);
    final name =
        _firstString(json, const ['patientName', 'fullName', 'name']) ??
        [
          json['firstName']?.toString().trim(),
          json['lastName']?.toString().trim(),
        ].whereType<String>().where((part) => part.isNotEmpty).join(' ');

    if (id == null || name.isEmpty) {
      throw const FormatException(
        'Patient record is missing its identifier or name.',
      );
    }

    return PatientDirectoryEntry(
      id: id,
      name: name,
      patientNumber: _firstString(json, const [
        'patientNumber',
        'patientNo',
        'medicalRecordNumber',
      ]),
      contactNumber: _firstString(json, const [
        'patientContactNumber',
        'contactNumber',
        'phoneNumber',
        'phone',
      ]),
      bloodGroup: _findBloodGroup(json),
      address: _firstString(json, const ['patientAddress', 'address']),
      consultationDate: _firstString(json, const ['consultationDate']),
      session: _firstString(json, const ['session']),
      tokenNumber: int.tryParse(json['tokenNumber']?.toString() ?? ''),
      status: _firstString(json, const ['status']),
      consultationNotes: _firstString(json, const ['consultationNotes']),
    );
  }

  static String? _firstString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key]?.toString().trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

  static String? _findBloodGroup(dynamic value) {
    if (value is Map) {
      for (final entry in value.entries) {
        final key = entry.key.toString().toLowerCase().replaceAll(
          RegExp(r'[^a-z0-9]'),
          '',
        );
        if ((key.contains('bloodgroup') || key.contains('bloodtype')) &&
            entry.value != null) {
          final rawValue = entry.value is Map
              ? (entry.value['value'] ??
                    entry.value['code'] ??
                    entry.value['name'] ??
                    entry.value['label'] ??
                    entry.value['displayName'])
              : entry.value;
          final result = rawValue?.toString().trim() ?? '';
          if (result.isNotEmpty && result.toLowerCase() != 'null') {
            return result;
          }
        }
      }
      for (final child in value.values) {
        final result = _findBloodGroup(child);
        if (result != null) return result;
      }
    } else if (value is List) {
      for (final child in value) {
        final result = _findBloodGroup(child);
        if (result != null) return result;
      }
    }
    return null;
  }
}
