import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_pages.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/api/api_providers.dart';
import '../../../../core/error/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../dashboard/presentation/presenter/dashboard_presenter.dart';
import '../../../patients/domain/entities/patient_directory_entry.dart';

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
  final _planController = TextEditingController();
  final _bloodPressureController = TextEditingController();
  final _temperatureController = TextEditingController();
  final _pulseController = TextEditingController();
  final _weightController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _conditionsController = TextEditingController();
  final List<_MedicineFormEntry> _medicineForms = [_MedicineFormEntry()];
  final ScrollController _leftPanelScrollController = ScrollController();
  final ScrollController _rightPanelScrollController = ScrollController();
  final ScrollController _mobileScrollController = ScrollController();
  Timer? _consultationTimer;
  final Stopwatch _consultationStopwatch = Stopwatch();
  Duration _elapsedConsultationTime = Duration.zero;
  bool _consultationStarted = false;
  bool _isSubmitting = false;
  String? _bloodGroup;
  final FocusNode _arrowNavigationNode = FocusNode(
    debugLabel: 'Consultation fields',
  );

  @override
  void initState() {
    super.initState();
    _bloodGroup = widget.patient?.bloodGroup;
    HardwareKeyboard.instance.addHandler(_handleArrowNavigation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startConsultation();
      _loadPatientBloodGroup();
    });
  }

  Future<void> _loadPatientBloodGroup() async {
    if (_bloodGroup?.trim().isNotEmpty == true) return;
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
      final bloodGroup = _findBloodGroup(response.data);
      if (mounted && bloodGroup != null && bloodGroup.isNotEmpty) {
        setState(() => _bloodGroup = bloodGroup);
      }
    } catch (_) {
      // Keep the blood group supplied with the queue record when available.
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
    _planController.dispose();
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
    _mobileScrollController.dispose();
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
                if (constraints.maxWidth >= 768) {
                  return _buildSinglePageWorkspace(context);
                }
                return SingleChildScrollView(
                  controller: _mobileScrollController,
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1000),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _SubmissionBanner(),
                          const SizedBox(height: 18),
                          _ConsultationSection(
                            title: 'Encounter details',
                            description:
                                'Patient selected from the clinic directory.',
                            children: [
                              InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Patient',
                                  prefixIcon: Icon(
                                    Icons.person_outline_rounded,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.patient?.name ?? 'Patient details',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      [
                                        if (widget.patient?.patientNumber !=
                                            null)
                                          'No. ${widget.patient!.patientNumber}',
                                        if (widget.patient?.contactNumber !=
                                            null)
                                          widget.patient!.contactNumber!,
                                        if (widget.patient == null)
                                          widget.patientId,
                                      ].join(', '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _ConsultationSection(
                            title: 'Allergies and conditions',
                            description:
                                'Record known patient allergies and conditions.',
                            children: [
                              _input(
                                _allergiesController,
                                'Allergies',
                                lines: 2,
                              ),
                              _input(
                                _conditionsController,
                                'Conditions',
                                lines: 2,
                              ),
                              _HistoryPlaceholder(
                                icon: Icons.history_rounded,
                                title: 'Consultation history unavailable',
                                message:
                                    'Historical visits will appear here when the patient history API is available.',
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _ConsultationSection(
                            title: 'Vitals',
                            description:
                                'Optional measurements recorded by the clinician.',
                            children: [
                              _formRow([
                                _input(
                                  _bloodPressureController,
                                  'Blood pressure',
                                ),
                                _input(_temperatureController, 'Temperature'),
                                _input(_pulseController, 'Pulse'),
                                _input(_weightController, 'Weight'),
                              ]),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _ConsultationSection(
                            title: 'Clinical notes',
                            description:
                                'Enter clinician-authored details for this encounter.',
                            children: [
                              _input(
                                _symptomsController,
                                'Presenting symptoms',
                                lines: 3,
                              ),
                              _input(
                                _notesController,
                                'Examination and clinical notes',
                                lines: 5,
                              ),
                              _input(
                                _diagnosisController,
                                'Diagnosis',
                                lines: 2,
                              ),
                              _input(
                                _planController,
                                'Treatment plan',
                                lines: 3,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _ConsultationSection(
                            title: 'Prescription',
                            description:
                                'Record prescribed medicines for this visit.',
                            children: [
                              _ConsultationTimerCard(
                                elapsed: _elapsedConsultationTime,
                              ),
                              _prescriptionEntryForm(
                                scrollController: _mobileScrollController,
                              ),
                            ],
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
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSinglePageWorkspace(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
      child: Column(
        children: [
          _PatientWorkspaceHeader(
            patient: widget.patient,
            patientId: widget.patientId,
            session: widget.patient?.session,
            tokenNumber: widget.patient?.tokenNumber,
            bloodGroup: _bloodGroup,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Row(
              spacing: 12,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: _WorkspacePanel(
                    title: 'Vitals & history',
                    trailing: Icon(
                      Icons.monitor_heart_outlined,
                      color: AppColors.primary,
                      size: 18,
                    ),
                    scrollController: _leftPanelScrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _compactGrid([
                          _compactInput(
                            _bloodPressureController,
                            'Blood pressure',
                          ),
                          _compactInput(_pulseController, 'Pulse'),
                          _compactInput(_temperatureController, 'Temperature'),
                          _compactInput(_weightController, 'Weight'),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                          'ALLERGIES & CONDITIONS',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .6,
                          ),
                        ),
                        const SizedBox(height: 5),
                        _compactGrid([
                          _compactInput(_allergiesController, 'Allergies'),
                          _compactInput(_conditionsController, 'Conditions'),
                        ]),
                        const SizedBox(height: 8),
                        const Divider(height: 12),
                        Text(
                          'PRESCRIPTION HISTORY',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const _CompactHistoryLine(
                          icon: Icons.medication_outlined,
                          title: 'Previous prescriptions',
                          message: 'History will appear here when connected.',
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 7,
                  child: _WorkspacePanel(
                    title: 'Consultation note',
                    trailing: _consultationStarted
                        ? _CompactTimer(elapsed: _elapsedConsultationTime)
                        : null,
                    scrollController: _rightPanelScrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _compactInput(
                          _symptomsController,
                          'Chief complaints / presenting symptoms',
                          lines: 1,
                        ),
                        _compactInput(
                          _notesController,
                          'Consultation note',
                          lines: 2,
                        ),
                        _compactGrid([
                          _compactInput(_diagnosisController, 'Diagnosis'),
                          _compactInput(
                            _planController,
                            'Treatment plan',
                            lines: 2,
                          ),
                        ]),
                        Padding(
                          padding: EdgeInsets.only(top: 1, bottom: 4),
                          child: Text(
                            'PRESCRIPTION',
                            style: TextStyle(
                              color: AppColors.heading,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .8,
                            ),
                          ),
                        ),
                        _prescriptionEntryForm(
                          compact: true,
                          scrollController: _rightPanelScrollController,
                        ),
                        const SizedBox(height: 16),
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
    );
  }

  Widget _compactGrid(List<Widget> fields) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fieldWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          children: fields
              .map((field) => SizedBox(width: fieldWidth, child: field))
              .toList(),
        );
      },
    );
  }

  Widget _prescriptionEntryForm({
    bool compact = false,
    required ScrollController scrollController,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < _medicineForms.length; index++)
          _medicineEditor(_medicineForms[index], index, compact: compact),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: !_consultationStarted
                ? null
                : () => _addMedicine(scrollController),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add more medicines'),
            style: OutlinedButton.styleFrom(
              visualDensity: compact
                  ? VisualDensity.compact
                  : VisualDensity.standard,
            ),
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

  Widget _medicineEditor(
    _MedicineFormEntry medicine,
    int index, {
    required bool compact,
  }) {
    return Container(
      key: medicine.key,
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: EdgeInsets.all(compact ? 9 : 14),
      decoration: BoxDecoration(
        color: AppColors.primarySurface.withValues(alpha: .45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: .45),
        ),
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
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (index > 0)
                IconButton(
                  onPressed: () => _removeMedicine(medicine),
                  tooltip: 'Remove medicine ${index + 1}',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Form(
            key: medicine.formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              children: [
                _compactGrid([
                  _compactFormInput(medicine.medication, 'Medication name'),
                  _compactInput(medicine.strength, 'Strength'),
                  _compactFormInput(medicine.dose, 'Dose'),
                  _routeDropdown(medicine),
                ]),
                _frequencySelector(medicine),
                _compactGrid([
                  _compactInput(medicine.duration, 'Duration'),
                  _compactInput(medicine.instructions, 'Instructions'),
                ]),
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

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 2,
            children: [
              Text(
                'Frequency *',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              _fieldHelpIcon('Frequency'),
              for (final choice in choices)
                Tooltip(
                  message: _frequencyHelp(choice.$1),
                  child: FilterChip(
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
                    avatar: Icon(choice.$3, size: 15, color: choice.$4),
                    label: Text(choice.$2),
                    selectedColor: AppColors.primarySurface,
                    backgroundColor: AppColors.surface,
                    side: BorderSide(
                      color: medicine.frequencyTimes.contains(choice.$1)
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    labelStyle: const TextStyle(fontSize: 10),
                  ),
                ),
            ],
          ),
          if (medicine.showFrequencyError)
            Padding(
              padding: EdgeInsets.only(left: 4, top: 2),
              child: Text(
                'Select at least one time of day.',
                style: TextStyle(color: AppColors.error, fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }

  Widget _routeDropdown(_MedicineFormEntry medicine) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: DropdownButtonFormField<String>(
        key: ValueKey(medicine.selectedRoute),
        initialValue: medicine.selectedRoute,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Route *',
          hintText: 'Select route',
          prefixIcon: Icon(Icons.medical_services_outlined, size: 18),
          suffixIcon: _fieldHelpIcon('Route'),
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
      ),
    );
  }

  Widget _compactInput(
    TextEditingController controller,
    String label, {
    int lines = 1,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: TextField(
        controller: controller,
        enabled: enabled,
        minLines: lines,
        maxLines: lines,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: _fieldHelpIcon(label),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
        ),
      ),
    );
  }

  Widget _compactFormInput(
    TextEditingController controller,
    String label, {
    bool required = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          suffixIcon: _fieldHelpIcon(label),
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
        ),
        validator: required
            ? (value) => value == null || value.trim().isEmpty
                  ? '$label is required.'
                  : null
            : null,
      ),
    );
  }

  Widget _consultationActions() {
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 12,
      runSpacing: 8,
      children: [
        OutlinedButton(
          onPressed: _isSubmitting ? null : _cancelConsultation,
          child: const Text('Cancel consultation'),
        ),
        const SizedBox(width: 12),
        FilledButton.icon(
          onPressed: _consultationStarted && !_isSubmitting
              ? _submitConsultation
              : null,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check_rounded, size: 18),
          label: Text(_isSubmitting ? 'Submitting...' : 'Submit consultation'),
        ),
      ],
    );
  }

  Widget _formRow(List<Widget> children) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 700;
        if (compact) {
          return Column(
            children: [
              for (var index = 0; index < children.length; index++) ...[
                if (index > 0) const SizedBox(height: 14),
                children[index],
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < children.length; index++) ...[
              if (index > 0) const SizedBox(width: 14),
              Expanded(child: children[index]),
            ],
          ],
        );
      },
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
    final prescriptions = <Map<String, dynamic>>[];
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
      prescriptions.add({
        'medication': medicine.medication.text.trim(),
        'strength': medicine.strength.text.trim(),
        'dose': medicine.dose.text.trim(),
        'route': medicine.selectedRoute,
        'frequencyTimes': medicine.frequencyTimes.toList(),
        'duration': medicine.duration.text.trim(),
        'instructions': medicine.instructions.text.trim(),
      });
    }

    setState(() => _isSubmitting = true);
    final durationSeconds = _consultationStopwatch.elapsed.inSeconds;
    try {
      await ref
          .read(apiClientProvider)
          .post(
            ApiEndpoints.consultations,
            data: {
              'patientId': widget.patientId,
              'symptoms': _symptomsController.text.trim(),
              'clinicalNotes': _notesController.text.trim(),
              'diagnosis': _diagnosisController.text.trim(),
              'treatmentPlan': _planController.text.trim(),
              'allergies': _allergiesController.text.trim(),
              'conditions': _conditionsController.text.trim(),
              'vitals': {
                'bloodPressure': _bloodPressureController.text.trim(),
                'temperature': _temperatureController.text.trim(),
                'pulse': _pulseController.text.trim(),
                'weight': _weightController.text.trim(),
              },
              'prescriptions': prescriptions,
              'durationSeconds': durationSeconds,
            },
          );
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

  Widget _input(
    TextEditingController controller,
    String label, {
    int lines = 1,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        enabled: enabled,
        minLines: lines,
        maxLines: lines,
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: _fieldHelpIcon(label),
        ),
      ),
    );
  }
}

Widget _fieldHelpIcon(String label) => Tooltip(
  message: _fieldHelp(label),
  child: const Icon(Icons.info_outline_rounded, size: 17),
);

String _fieldHelp(String label) {
  final normalized = label.toLowerCase().replaceAll('*', '').trim();
  return switch (normalized) {
    'blood pressure' =>
      'Record the patient’s systolic and diastolic blood pressure, for example 120/80 mmHg.',
    'pulse' => 'Record the patient’s heart rate in beats per minute (bpm).',
    'temperature' =>
      'Record the patient’s body temperature and its unit, such as 37 °C.',
    'weight' => 'Record the patient’s current weight, including the unit.',
    'allergies' =>
      'List known allergies and the substances or medicines that cause a reaction.',
    'conditions' => 'List relevant existing or long-term medical conditions.',
    'presenting symptoms' =>
      'Describe the symptoms that brought the patient in, including when they started.',
    'examination and clinical notes' =>
      'Record relevant examination findings and other observations from this visit.',
    'diagnosis' =>
      'Enter the condition or clinical assessment identified during this consultation.',
    'treatment plan' =>
      'Describe the planned treatment, advice, and any follow-up care.',
    'medication name' =>
      'Enter the name of the medicine prescribed to the patient.',
    'strength' =>
      'Enter the amount of active medicine in each unit, such as 500 mg per tablet.',
    'dose' => 'Enter how much medicine the patient should take each time.',
    'route' =>
      'Choose how the medicine should be given, such as by mouth or applied to skin.',
    'frequency' =>
      'Choose the time or times of day the patient should take the medicine.',
    'duration' =>
      'Enter how long the patient should use the medicine, such as 5 days.',
    'instructions' => 'Add any extra directions for using this medicine.',
    _ => 'Enter the $label for this consultation.',
  };
}

String _frequencyHelp(String session) => switch (session) {
  'MORNING' =>
    'Select if the patient should take this medicine in the morning.',
  'AFTERNOON' =>
    'Select if the patient should take this medicine in the afternoon.',
  'NIGHT' => 'Select if the patient should take this medicine at night.',
  _ => 'Select the time of day for taking this medicine.',
};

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

class _SubmissionBanner extends StatelessWidget {
  const _SubmissionBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.primary, size: 19),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Start the consultation before entering prescriptions. Submit to save the encounter and recorded duration.',
              style: TextStyle(
                color: AppColors.heading,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspacePanel extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? trailing;
  final ScrollController? scrollController;

  const _WorkspacePanel({
    required this.title,
    required this.child,
    this.trailing,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.heading.withValues(alpha: .045),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: AppColors.heading,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.only(bottom: 16),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientWorkspaceHeader extends StatelessWidget {
  final PatientDirectoryEntry? patient;
  final String patientId;
  final String? session;
  final int? tokenNumber;
  final String? bloodGroup;

  const _PatientWorkspaceHeader({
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
    ].join(', ');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.surface,
            child: Icon(Icons.person_outline_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  patient?.name ?? 'Patient details',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.heading,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      details,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    if (displayBloodGroup != null &&
                        displayBloodGroup.isNotEmpty)
                      Tooltip(
                        message: 'Blood group',
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.bloodtype_outlined, size: 16, color: AppColors.error),
                            const SizedBox(width: 4),
                            Text(displayBloodGroup, style: TextStyle(color: AppColors.heading, fontSize: 11, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (session != null || tokenNumber != null) ...[
            const SizedBox(width: 18),
            if (session != null) _HeaderMeta(label: 'SESSION', value: session!),
            if (session != null && tokenNumber != null)
              const SizedBox(width: 18),
            if (tokenNumber != null)
              _HeaderMeta(label: 'TOKEN', value: '#$tokenNumber'),
          ],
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
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: AppColors.heading,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _CompactTimer extends StatelessWidget {
  final Duration elapsed;

  const _CompactTimer({required this.elapsed});

  @override
  Widget build(BuildContext context) {
    return Text(
      _formatDuration(elapsed),
      style: TextStyle(
        color: AppColors.primaryDark,
        fontFeatures: [FontFeature.tabularFigures()],
        fontSize: 14,
        fontWeight: FontWeight.w700,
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

class _ConsultationTimerCard extends StatelessWidget {
  final Duration elapsed;

  const _ConsultationTimerCard({required this.elapsed});

  @override
  Widget build(BuildContext context) {
    final hours = elapsed.inHours.toString().padLeft(2, '0');
    final minutes = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (elapsed.inSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Consultation in progress',
              style: TextStyle(
                color: AppColors.heading,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            '$hours:$minutes:$seconds',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontFeatures: [FontFeature.tabularFigures()],
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.grey50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.heading,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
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

class _CompactHistoryLine extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _CompactHistoryLine({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primary, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.heading,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                message,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConsultationSection extends StatelessWidget {
  final String title;
  final String description;
  final List<Widget> children;

  const _ConsultationSection({
    required this.title,
    required this.description,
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
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }
}
