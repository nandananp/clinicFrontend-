import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_pages.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/api/api_providers.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../dashboard/presentation/presenter/dashboard_presenter.dart';
import '../../../patients/domain/entities/patient_directory_entry.dart';
import '../../../patients/presentation/presenter/patient_directory_presenter.dart';
import '../../domain/entities/consultation_submission.dart';
import '../providers/consultation_provider.dart';

class ConsultationWorkspaceScreen extends ConsumerStatefulWidget {
  final String patientId;
  final PatientDirectoryEntry? patient;

  const ConsultationWorkspaceScreen({
    super.key,
    required this.patientId,
    this.patient,
  });

  @override
  ConsumerState<ConsultationWorkspaceScreen> createState() =>
      _ConsultationWorkspaceScreenState();
}

class _ConsultationWorkspaceScreenState
    extends ConsumerState<ConsultationWorkspaceScreen> {
  static const _medicationRoutes = [
    'Oral',
    'Topical',
    'Intravenous (IV)',
    'Intramuscular (IM)',
    'Subcutaneous (SC)',
    'Inhalation',
    'Ophthalmic',
    'Otic',
  ];

  final _symptomsController = TextEditingController();
  final _notesController = TextEditingController();
  final _diagnosisController = TextEditingController();
  final _bloodPressureController = TextEditingController();
  final _temperatureController = TextEditingController();
  final _pulseController = TextEditingController();
  final _weightController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _conditionsController = TextEditingController();
  final List<_MedicineFormEntry> _medicineForms = [_MedicineFormEntry()];

  final ScrollController _leftPanelScrollController = ScrollController();
  final ScrollController _rightPanelScrollController = ScrollController();
  final ScrollController _pageScrollController = ScrollController();

  Timer? _consultationTimer;
  final Stopwatch _consultationStopwatch = Stopwatch();
  Duration _elapsedConsultationTime = Duration.zero;
  bool _consultationStarted = false;
  bool _isSubmitting = false;
  String? _bloodGroup;
  String? _session;
  int? _tokenNumber;

  final FocusNode _arrowNavigationNode = FocusNode(
    debugLabel: 'Consultation fields',
  );

  @override
  void initState() {
    super.initState();
    _bloodGroup = widget.patient?.bloodGroup;
    _session = widget.patient?.session;
    _tokenNumber = widget.patient?.tokenNumber;
    HardwareKeyboard.instance.addHandler(_handleArrowNavigation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startConsultation();
      _loadPatientDetails();
    });
  }

  Future<void> _loadPatientDetails() async {
    if (_bloodGroup?.trim().isNotEmpty == true &&
        _session?.trim().isNotEmpty == true &&
        _tokenNumber != null) {
      return;
    }
    try {
      var clinicId = ref
          .read(doctorProfilePresenterProvider)
          .asData
          ?.value
          ?.clinicId;
      if (clinicId == null || clinicId.trim().isEmpty) {
        clinicId =
            (await ref
                    .read(doctorProfilePresenterProvider.notifier)
                    .loadProfile())
                .clinicId;
      }
      if (!mounted) return;

      final response = await ref
          .read(apiClientProvider)
          .get(
            ApiEndpoints.patientDetailsForClinic(clinicId, widget.patientId),
          );
      final data = response.data;
      final bloodGroup = _findBloodGroup(data);
      String? session;
      int? tokenNumber;
      if (data is Map) {
        final currentConsultation = data['currentConsultation'];
        if (currentConsultation is Map) {
          final rawSession = currentConsultation['session']?.toString().trim();
          if (rawSession != null && rawSession.isNotEmpty) {
            session = rawSession;
          }
          tokenNumber = int.tryParse(
            currentConsultation['tokenNumber']?.toString() ?? '',
          );
        }
      }
      if (mounted) {
        setState(() {
          if (bloodGroup != null && bloodGroup.isNotEmpty) {
            _bloodGroup = bloodGroup;
          }
          _session ??= session;
          _tokenNumber ??= tokenNumber;
        });
      }
    } catch (_) {
      // Keep the details supplied with the queue record when available.
    }
  }

  String? _findBloodGroup(dynamic value) {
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

  @override
  void dispose() {
    _consultationTimer?.cancel();
    _consultationStopwatch.stop();
    _symptomsController.dispose();
    _notesController.dispose();
    _diagnosisController.dispose();
    _bloodPressureController.dispose();
    _temperatureController.dispose();
    _pulseController.dispose();
    _weightController.dispose();
    _allergiesController.dispose();
    _conditionsController.dispose();
    for (final medicine in _medicineForms) {
      medicine.dispose();
    }
    _leftPanelScrollController.dispose();
    _rightPanelScrollController.dispose();
    _pageScrollController.dispose();
    _arrowNavigationNode.dispose();
    HardwareKeyboard.instance.removeHandler(_handleArrowNavigation);
    super.dispose();
  }

  bool _handleArrowNavigation(KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return false;
    final forward = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.arrowRight => true,
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.arrowLeft => false,
      _ => null,
    };
    final focusedNode = FocusManager.instance.primaryFocus;
    if (forward == null ||
        focusedNode == null ||
        !focusedNode.ancestors.contains(_arrowNavigationNode)) {
      return false;
    }
    if (forward) {
      focusedNode.nextFocus();
    } else {
      focusedNode.previousFocus();
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go(AppPages.patients),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to patients',
        ),
        title: const Text('Consultation'),
        actions: [
          if (_consultationStarted)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: _TimerBadge(elapsed: _elapsedConsultationTime),
            ),
        ],
      ),
      body: Focus(
        focusNode: _arrowNavigationNode,
        child: FocusTraversalGroup(
          policy: ReadingOrderTraversalPolicy(),
          child: Shortcuts(
            shortcuts: const {
              SingleActivator(
                LogicalKeyboardKey.arrowDown,
              ): DirectionalFocusIntent(
                TraversalDirection.down,
                ignoreTextFields: false,
              ),
              SingleActivator(
                LogicalKeyboardKey.arrowUp,
              ): DirectionalFocusIntent(
                TraversalDirection.up,
                ignoreTextFields: false,
              ),
              SingleActivator(
                LogicalKeyboardKey.arrowLeft,
              ): DirectionalFocusIntent(
                TraversalDirection.left,
                ignoreTextFields: false,
              ),
              SingleActivator(
                LogicalKeyboardKey.arrowRight,
              ): DirectionalFocusIntent(
                TraversalDirection.right,
                ignoreTextFields: false,
              ),
            },
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= AppConstants.desktopBreakpoint) {
                  return _buildDesktopWorkspace(context);
                }
                return _buildSingleColumnWorkspace(context);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopWorkspace(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
          child: Column(
            children: [
              _PatientSummaryHeader(
                patient: widget.patient,
                patientId: widget.patientId,
                session: _session,
                tokenNumber: _tokenNumber,
                bloodGroup: _bloodGroup,
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 4,
                      child: SingleChildScrollView(
                        controller: _leftPanelScrollController,
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          children: [
                            _vitalsSection(),
                            const SizedBox(height: 18),
                            _allergiesAndConditionsSection(),
                            const SizedBox(height: 18),
                            _historySection(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 6,
                      child: SingleChildScrollView(
                        controller: _rightPanelScrollController,
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _clinicalNotesSection(),
                            const SizedBox(height: 18),
                            _prescriptionSection(
                              scrollController: _rightPanelScrollController,
                            ),
                            const SizedBox(height: 20),
                            Align(
                              alignment: Alignment.centerRight,
                              child: _consultationActions(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSingleColumnWorkspace(BuildContext context) {
    return SingleChildScrollView(
      controller: _pageScrollController,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PatientSummaryHeader(
                patient: widget.patient,
                patientId: widget.patientId,
                session: _session,
                tokenNumber: _tokenNumber,
                bloodGroup: _bloodGroup,
              ),
              const SizedBox(height: 18),
              _vitalsSection(),
              const SizedBox(height: 18),
              _allergiesAndConditionsSection(),
              const SizedBox(height: 18),
              _clinicalNotesSection(),
              const SizedBox(height: 18),
              _prescriptionSection(scrollController: _pageScrollController),
              const SizedBox(height: 18),
              _historySection(),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerRight,
                child: _consultationActions(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vitalsSection() {
    return _FormSection(
      title: 'Vitals',
      subtitle: 'Optional measurements recorded during examination.',
      children: [
        _FormRow(
          children: [
            _textField(
              controller: _bloodPressureController,
              label: 'Blood pressure',
              hint: 'e.g. 120/80 mmHg',
            ),
            _textField(
              controller: _pulseController,
              label: 'Pulse',
              hint: 'e.g. 72 bpm',
            ),
          ],
        ),
        _FormRow(
          children: [
            _textField(
              controller: _temperatureController,
              label: 'Temperature',
              hint: 'e.g. 37 °C',
            ),
            _textField(
              controller: _weightController,
              label: 'Weight',
              hint: 'e.g. 68 kg',
            ),
          ],
        ),
      ],
    );
  }

  Widget _allergiesAndConditionsSection() {
    return _FormSection(
      title: 'Allergies & conditions',
      subtitle: 'Known allergies and ongoing medical conditions.',
      children: [
        _textField(
          controller: _allergiesController,
          label: 'Allergies',
          hint: 'e.g. Penicillin, Dust (separate multiple with commas)',
          lines: 2,
        ),
        _textField(
          controller: _conditionsController,
          label: 'Conditions',
          hint: 'e.g. Hypertension, Type 2 Diabetes',
          lines: 2,
        ),
      ],
    );
  }

  Widget _historySection() {
    return _FormSection(
      title: 'Prescription history',
      subtitle: 'Previous prescriptions for this patient.',
      children: const [
        _HistoryPlaceholder(
          icon: Icons.medication_outlined,
          title: 'No previous prescriptions loaded',
          message:
              'Historical prescriptions will appear here when connected.',
        ),
      ],
    );
  }

  Widget _clinicalNotesSection() {
    return _FormSection(
      title: 'Clinical notes',
      subtitle: 'Enter symptoms, examination findings, and diagnosis.',
      children: [
        _textField(
          controller: _symptomsController,
          label: 'Presenting symptoms',
          hint: 'Describe primary complaints and onset',
          requiredField: true,
          lines: 2,
        ),
        _textField(
          controller: _notesController,
          label: 'Examination & clinical notes',
          hint: 'Record clinical observations and findings',
          lines: 3,
        ),
        _textField(
          controller: _diagnosisController,
          label: 'Diagnosis',
          hint: 'Enter clinical assessment or diagnosis',
          requiredField: true,
          lines: 2,
        ),
      ],
    );
  }

  Widget _prescriptionSection({required ScrollController scrollController}) {
    return _FormSection(
      title: 'Prescription',
      subtitle: 'Add prescribed medicines and dosage instructions.',
      children: [
        for (var index = 0; index < _medicineForms.length; index++)
          _medicineEditor(_medicineForms[index], index),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: !_consultationStarted
                ? null
                : () => _addMedicine(scrollController),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add more medicines'),
          ),
        ),
      ],
    );
  }

  void _addMedicine(ScrollController scrollController) {
    setState(() => _medicineForms.add(_MedicineFormEntry()));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scrollController.hasClients) return;
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    });
  }

  void _removeMedicine(_MedicineFormEntry medicine) {
    if (_medicineForms.first == medicine) return;
    setState(() => _medicineForms.remove(medicine));
    medicine.dispose();
  }

  Widget _medicineEditor(_MedicineFormEntry medicine, int index) {
    return Container(
      key: medicine.key,
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Medicine ${index + 1}',
                  style: TextStyle(
                    color: AppColors.heading,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (index > 0)
                IconButton(
                  onPressed: () => _removeMedicine(medicine),
                  tooltip: 'Remove medicine ${index + 1}',
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Form(
            key: medicine.formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FormRow(
                  children: [
                    _validatedTextField(
                      controller: medicine.medication,
                      label: 'Medication name',
                      hint: 'e.g. Paracetamol',
                    ),
                    _textField(
                      controller: medicine.strength,
                      label: 'Strength',
                      hint: 'e.g. 500 mg',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _FormRow(
                  children: [
                    _validatedTextField(
                      controller: medicine.dose,
                      label: 'Dose',
                      hint: 'e.g. 1 tablet',
                    ),
                    _routeDropdown(medicine),
                  ],
                ),
                const SizedBox(height: 16),
                _frequencySelector(medicine),
                const SizedBox(height: 16),
                _FormRow(
                  children: [
                    _textField(
                      controller: medicine.duration,
                      label: 'Duration',
                      hint: 'e.g. 5 days',
                    ),
                    _textField(
                      controller: medicine.instructions,
                      label: 'Instructions',
                      hint: 'e.g. After food',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _frequencySelector(_MedicineFormEntry medicine) {
    const choices = <(String, String, IconData, Color)>[
      ('MORNING', 'Morning', Icons.wb_twilight_rounded, Color(0xFFE5A52D)),
      ('AFTERNOON', 'Afternoon', Icons.wb_sunny_rounded, Color(0xFFDF8050)),
      ('NIGHT', 'Night', Icons.nightlight_round, Color(0xFF6875B7)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Frequency *',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final choice in choices)
              FilterChip(
                selected: medicine.frequencyTimes.contains(choice.$1),
                onSelected: !_consultationStarted
                    ? null
                    : (selected) {
                        setState(() {
                          if (selected) {
                            medicine.frequencyTimes.add(choice.$1);
                          } else {
                            medicine.frequencyTimes.remove(choice.$1);
                          }
                          medicine.showFrequencyError = false;
                        });
                      },
                avatar: Icon(choice.$3, size: 17, color: choice.$4),
                label: Text(choice.$2),
                selectedColor: AppColors.primarySurface,
                backgroundColor: AppColors.surface,
                side: BorderSide(
                  color: medicine.frequencyTimes.contains(choice.$1)
                      ? AppColors.primary
                      : AppColors.border,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
              ),
          ],
        ),
        if (medicine.showFrequencyError)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 6),
            child: Text(
              'Select at least one time of day.',
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _routeDropdown(_MedicineFormEntry medicine) {
    return DropdownButtonFormField<String>(
      key: ValueKey(medicine.selectedRoute),
      initialValue: medicine.selectedRoute,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Route *',
        hintText: 'Select route',
      ),
      hint: const Text('Select route'),
      items: _medicationRoutes
          .map(
            (route) => DropdownMenuItem<String>(
              value: route,
              child: Text(route, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      validator: (value) =>
          value == null ? 'Select a medication route.' : null,
      onChanged: (value) => setState(() => medicine.selectedRoute = value),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool requiredField = false,
    int lines = 1,
  }) {
    return TextField(
      controller: controller,
      minLines: lines,
      maxLines: lines,
      decoration: InputDecoration(
        labelText: requiredField ? '$label *' : label,
        hintText: hint,
        alignLabelWithHint: lines > 1,
      ),
    );
  }

  Widget _validatedTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: required ? '$label *' : label,
        hintText: hint,
      ),
      validator: required
          ? (value) => value == null || value.trim().isEmpty
                ? '$label is required.'
                : null
          : null,
    );
  }

  Widget _consultationActions() {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 12,
      runSpacing: 12,
      children: [
        OutlinedButton(
          onPressed: _isSubmitting ? null : _cancelConsultation,
          child: const Text('Cancel consultation'),
        ),
        FilledButton.icon(
          onPressed: _consultationStarted && !_isSubmitting
              ? _submitConsultation
              : null,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_rounded, size: 18),
          label: Text(_isSubmitting ? 'Submitting...' : 'Submit consultation'),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          ),
        ),
      ],
    );
  }

  void _startConsultation() {
    if (_consultationStarted) return;
    setState(() {
      _consultationStarted = true;
      _elapsedConsultationTime = Duration.zero;
      _consultationStopwatch
        ..reset()
        ..start();
    });
    _consultationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedConsultationTime = _consultationStopwatch.elapsed);
    });
  }

  Future<void> _cancelConsultation() async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel consultation?'),
        content: const Text(
          'The unsaved consultation and prescription details will be discarded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep editing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel consultation'),
          ),
        ],
      ),
    );
    if (shouldCancel != true || !mounted) return;
    _consultationTimer?.cancel();
    _consultationStopwatch.stop();
    context.go(AppPages.patients);
  }

  Future<void> _submitConsultation() async {
    if (_symptomsController.text.trim().isEmpty ||
        _diagnosisController.text.trim().isEmpty) {
      AppToast.showWarning(
        context,
        'Enter the presenting symptoms and diagnosis before submitting.',
        title: 'Consultation details required',
      );
      return;
    }
    final doctorName =
        ref.read(doctorProfilePresenterProvider).asData?.value?.name;
    final medications = <ConsultationMedication>[];
    for (final medicine in _medicineForms) {
      final hasMedicationDetails =
          [
            medicine.medication.text,
            medicine.strength.text,
            medicine.dose.text,
            medicine.duration.text,
            medicine.instructions.text,
          ].any((value) => value.trim().isNotEmpty) ||
          medicine.selectedRoute != null ||
          medicine.frequencyTimes.isNotEmpty;
      if (!hasMedicationDetails) continue;

      final formIsValid = medicine.formKey.currentState?.validate() ?? false;
      final frequencyIsValid = medicine.frequencyTimes.isNotEmpty;
      setState(() => medicine.showFrequencyError = !frequencyIsValid);
      if (!formIsValid || !frequencyIsValid) {
        AppToast.showWarning(
          context,
          'Complete the medicine name, dose, route and frequency before submitting.',
          title: 'Medicine details required',
        );
        return;
      }
      final strength = medicine.strength.text.trim();
      final dose = medicine.dose.text.trim();
      final dosage = [
        if (dose.isNotEmpty) dose,
        if (strength.isNotEmpty) strength,
      ].join(' • ');
      final frequency = const ['MORNING', 'AFTERNOON', 'NIGHT']
          .where(medicine.frequencyTimes.contains)
          .join(', ');
      final duration = medicine.duration.text.trim();
      final instructions = medicine.instructions.text.trim();

      medications.add(
        ConsultationMedication(
          medicationName: medicine.medication.text.trim(),
          dosage: dosage.isNotEmpty ? dosage : null,
          route: medicine.selectedRoute,
          frequency: frequency.isNotEmpty ? frequency : null,
          startDate: _todayDateOnly(),
          prescribedBy: doctorName,
          status: 'ACTIVE',
          instructions: instructions.isNotEmpty ? instructions : null,
          notes: duration.isNotEmpty ? 'Duration: $duration' : null,
        ),
      );
    }

    setState(() => _isSubmitting = true);
    final durationSeconds = _consultationStopwatch.elapsed.inSeconds;
    final allergies = _allergiesController.text
        .split(RegExp(r'[,;\n]+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .map(
          (allergen) => ConsultationAllergy(
            allergen: allergen,
            status: 'ACTIVE',
          ),
        )
        .toList(growable: false);
    final submission = ConsultationSubmission(
      patientId: widget.patientId,
      session: _session ?? widget.patient?.session,
      tokenNumber: _tokenNumber ?? widget.patient?.tokenNumber,
      consultation: ConsultationDetails(
        timeTaken: _formatDuration(Duration(seconds: durationSeconds)),
        consultationNote: _buildConsultationNote(),
      ),
      medications: medications,
      allergies: allergies,
    );
    try {
      await ref.read(consultationRepositoryProvider).saveConsultation(submission);
      ref.invalidate(patientDirectoryPresenterProvider);
      if (!mounted) return;
      _consultationTimer?.cancel();
      _consultationStopwatch.stop();
      AppToast.showSuccess(
        context,
        'Consultation submitted in ${_formatDuration(Duration(seconds: durationSeconds))}.',
        title: 'Consultation saved',
      );
      context.go(AppPages.patients);
    } on ApiException catch (error) {
      if (!mounted) return;
      AppToast.showError(context, error.message, title: 'Submission failed');
    } catch (_) {
      if (!mounted) return;
      AppToast.showError(
        context,
        'Could not submit this consultation. Please try again.',
        title: 'Submission failed',
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _buildConsultationNote() {
    final sections = <String>[];
    void addSection(String label, String value) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        sections.add('$label: $trimmed');
      }
    }

    addSection('Symptoms', _symptomsController.text);
    addSection('Clinical Notes', _notesController.text);
    addSection('Diagnosis', _diagnosisController.text);
    addSection('Conditions', _conditionsController.text);

    final vitals = <String>[
      if (_bloodPressureController.text.trim().isNotEmpty)
        'BP ${_bloodPressureController.text.trim()}',
      if (_pulseController.text.trim().isNotEmpty)
        'Pulse ${_pulseController.text.trim()}',
      if (_temperatureController.text.trim().isNotEmpty)
        'Temp ${_temperatureController.text.trim()}',
      if (_weightController.text.trim().isNotEmpty)
        'Weight ${_weightController.text.trim()}',
    ];
    if (vitals.isNotEmpty) {
      sections.add('Vitals: ${vitals.join(', ')}');
    }
    return sections.join('\n');
  }

  String _todayDateOnly() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }
}

class _MedicineFormEntry {
  final key = UniqueKey();
  final formKey = GlobalKey<FormState>();
  final medication = TextEditingController();
  final strength = TextEditingController();
  final dose = TextEditingController();
  final duration = TextEditingController();
  final instructions = TextEditingController();
  final frequencyTimes = <String>{};
  String? selectedRoute;
  bool showFrequencyError = false;

  void dispose() {
    medication.dispose();
    strength.dispose();
    dose.dispose();
    duration.dispose();
    instructions.dispose();
  }
}

class _FormSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _FormSection({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: AppColors.heading,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          for (var index = 0; index < children.length; index++) ...[
            if (index > 0) const SizedBox(height: 16),
            children[index],
          ],
        ],
      ),
    );
  }
}

class _FormRow extends StatelessWidget {
  final List<Widget> children;

  const _FormRow({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 460) {
          return Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                if (index > 0) const SizedBox(height: 16),
                children[index],
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0) const SizedBox(width: 16),
              Expanded(child: children[index]),
            ],
          ],
        );
      },
    );
  }
}

class _PatientSummaryHeader extends StatelessWidget {
  final PatientDirectoryEntry? patient;
  final String patientId;
  final String? session;
  final int? tokenNumber;
  final String? bloodGroup;

  const _PatientSummaryHeader({
    required this.patient,
    required this.patientId,
    required this.session,
    required this.tokenNumber,
    required this.bloodGroup,
  });

  @override
  Widget build(BuildContext context) {
    final displayBloodGroup = bloodGroup?.trim();
    final details = [
      if (patient?.patientNumber != null) 'No. ${patient!.patientNumber}',
      if (patient?.contactNumber != null) patient!.contactNumber!,
      if (patient == null) patientId,
    ].join(' • ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: .35),
        ),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.surface,
                child: Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    patient?.name ?? 'Patient details',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.heading,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 14,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (details.isNotEmpty)
                        Text(
                          details,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      if (displayBloodGroup != null &&
                          displayBloodGroup.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bloodtype_outlined,
                              size: 16,
                              color: AppColors.error,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Blood group: $displayBloodGroup',
                              style: TextStyle(
                                color: AppColors.heading,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          if (session != null || tokenNumber != null)
            Wrap(
              spacing: 20,
              runSpacing: 8,
              children: [
                if (session != null)
                  _HeaderMeta(label: 'SESSION', value: session!),
                if (tokenNumber != null)
                  _HeaderMeta(label: 'TOKEN', value: '#$tokenNumber'),
              ],
            ),
        ],
      ),
    );
  }
}

class _HeaderMeta extends StatelessWidget {
  final String label;
  final String value;

  const _HeaderMeta({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: .5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: AppColors.heading,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _TimerBadge extends StatelessWidget {
  final Duration elapsed;

  const _TimerBadge({required this.elapsed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.timer_outlined, size: 18, color: AppColors.primaryDark),
          const SizedBox(width: 6),
          Text(
            _formatDuration(elapsed),
            style: TextStyle(
              color: AppColors.primaryDark,
              fontFeatures: const [FontFeature.tabularFigures()],
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

String _formatDuration(Duration elapsed) {
  final hours = elapsed.inHours.toString().padLeft(2, '0');
  final minutes = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
  return '$hours:$minutes:$seconds';
}

class _HistoryPlaceholder extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _HistoryPlaceholder({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.heading,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
