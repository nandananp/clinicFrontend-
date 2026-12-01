import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_pages.dart';
import '../../../../core/error/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/presentation/state/auth_state.dart';
import '../../../dashboard/presentation/presenter/dashboard_presenter.dart';
import '../../domain/entities/patient_registration.dart';
import '../presenter/patient_directory_presenter.dart';
import '../presenter/patient_registration_presenter.dart';

class PatientRegistrationScreen extends ConsumerStatefulWidget {
  const PatientRegistrationScreen({super.key});

  @override
  ConsumerState<PatientRegistrationScreen> createState() =>
      _PatientRegistrationScreenState();
}

class _PatientRegistrationScreenState
    extends ConsumerState<PatientRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _contactNumber = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _emergencyName = TextEditingController();
  final _emergencyNumber = TextEditingController();
  final _dateOfBirthController = TextEditingController();

  DateTime? _dateOfBirth;
  final FocusNode _arrowNavigationNode = FocusNode(
    debugLabel: 'Patient registration fields',
  );
  String? _gender;
  String? _bloodGroup;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleArrowNavigation);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDoctorProfile());
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _contactNumber.dispose();
    _email.dispose();
    _address.dispose();
    _emergencyName.dispose();
    _emergencyNumber.dispose();
    _dateOfBirthController.dispose();
    HardwareKeyboard.instance.removeHandler(_handleArrowNavigation);
    _arrowNavigationNode.dispose();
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
    final profileState = ref.watch(doctorProfilePresenterProvider);
    final profile = profileState.when(
      data: (value) => value,
      error: (_, _) => null,
      loading: () => null,
    );
    final authState = ref.watch(authNotifierProvider);
    final clinicId =
        profile?.clinicId ??
        (authState is AuthAuthenticated ? authState.user.clinicId : null);
    final patientState = ref.watch(patientRegistrationPresenterProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go(AppPages.dashboard),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to dashboard',
        ),
        title: const Text('Register patient'),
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add a patient',
                          style: TextStyle(
                            color: AppColors.heading,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Enter the patient details to create a clinic record.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _ClinicContextCard(
                          clinicName: profile?.clinicName,
                          isLoading: profileState.isLoading,
                          hasError: profileState.hasError,
                          onRetry: _loadDoctorProfile,
                        ),
                        const SizedBox(height: 18),
                        _FormSection(
                          title: 'Personal information',
                          subtitle:
                              'Basic patient identity and contact details.',
                          children: [
                            _FormRow(
                              children: [
                                _textField(
                                  controller: _firstName,
                                  label: 'First name',
                                  requiredField: true,
                                  validator: (value) =>
                                      _required(value, 'First name'),
                                ),
                                _textField(
                                  controller: _lastName,
                                  label: 'Last name',
                                  requiredField: true,
                                  validator: (value) =>
                                      _required(value, 'Last name'),
                                ),
                              ],
                            ),
                            _FormRow(
                              children: [_dateField(context), _genderField()],
                            ),
                            _FormRow(
                              children: [
                                _textField(
                                  controller: _contactNumber,
                                  label: 'Contact number',
                                  requiredField: true,
                                  keyboardType: TextInputType.phone,
                                  validator: _validatePhone,
                                ),
                                _textField(
                                  controller: _email,
                                  label: 'Email address',
                                  keyboardType: TextInputType.emailAddress,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return null;
                                    }
                                    if (!RegExp(
                                      r'^[\w.+-]+@[\w-]+(?:\.[\w-]+)+$',
                                    ).hasMatch(value.trim())) {
                                      return 'Enter a valid email address';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                            _FormRow(
                              children: [
                                _bloodGroupField(),
                                _textField(
                                  controller: _address,
                                  label: 'Address',
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _FormSection(
                          title: 'Emergency contact',
                          subtitle: 'Optional contact details for emergencies.',
                          children: [
                            _FormRow(
                              children: [
                                _textField(
                                  controller: _emergencyName,
                                  label: 'Contact name',
                                ),
                                _textField(
                                  controller: _emergencyNumber,
                                  label: 'Contact number',
                                  keyboardType: TextInputType.phone,
                                  validator: _validateOptionalPhone,
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              OutlinedButton(
                                onPressed: patientState.isLoading
                                    ? null
                                    : () => context.go(AppPages.dashboard),
                                child: const Text('Cancel'),
                              ),
                              FilledButton.icon(
                                onPressed:
                                    clinicId == null ||
                                        clinicId.trim().isEmpty ||
                                        patientState.isLoading
                                    ? null
                                    : () => _submit(clinicId.trim()),
                                icon: patientState.isLoading
                                    ? const SizedBox(
                                        width: 17,
                                        height: 17,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_rounded, size: 18),
                                label: Text(
                                  patientState.isLoading
                                      ? 'Saving...'
                                      : 'Create patient',
                                ),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 15,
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
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit(String clinicId) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final dateOfBirth = _dateOfBirth;
    if (dateOfBirth == null) {
      AppToast.showWarning(
        context,
        'Select the patient date of birth.',
        title: 'Missing information',
      );
      return;
    }

    try {
      final message = await ref
          .read(patientRegistrationPresenterProvider.notifier)
          .register(
            PatientRegistration(
              clinicId: clinicId,
              firstName: _firstName.text.trim(),
              lastName: _lastName.text.trim(),
              dateOfBirth: dateOfBirth,
              gender: _gender!,
              contactNumber: _contactNumber.text.trim(),
              email: _optional(_email.text),
              address: _optional(_address.text),
              bloodGroup: _bloodGroup,
              emergencyContactName: _optional(_emergencyName.text),
              emergencyContactNumber: _optional(_emergencyNumber.text),
            ),
          );
      if (!mounted) return;
      final addToQueue = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          constraints: const BoxConstraints(maxWidth: 600),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 28,
            vertical: 28,
          ),
          titleTextStyle: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.heading,
          ),
          contentTextStyle: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: AppColors.textPrimary),
          actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          actionsOverflowButtonSpacing: 16,
          buttonPadding: const EdgeInsets.symmetric(horizontal: 18),
          title: const Text('Patient registered'),
          content: const SizedBox(
            width: 500,
            child: Text(
              'Do you want to add this patient to the patient queue?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Yes'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (addToQueue != true) {
        AppToast.showSuccess(
          context,
          'Patient registered successfully',
          title: 'Patient registered',
        );
        context.go(AppPages.patients);
        return;
      }
      final profile = ref.read(doctorProfilePresenterProvider).asData?.value;
      if (profile == null) {
        AppToast.showError(
          context,
          'Doctor details are unavailable. Please try again after loading your profile.',
          title: 'Could not add to queue',
        );
        context.go(AppPages.patients);
        return;
      }
      final details = await showDialog<({DateTime date, String session, String notes})>(
        context: context,
        builder: (dialogContext) => _QueueDetailsDialog(),
      );
      if (!mounted) return;
      if (details == null) {
        context.go(AppPages.patients);
        return;
      }
      var patientId = message.trim();
      if (patientId.isEmpty || patientId.contains(' ')) {
        final patients = await ref
            .read(patientRepositoryProvider)
            .fetchPatients();
        if (!mounted) return;
        final matches = patients.where(
          (patient) => patient.contactNumber == _contactNumber.text.trim(),
        );
        patientId = matches.isEmpty ? '' : matches.first.id;
      }
      if (patientId.isEmpty || patientId.contains(' ')) {
        throw StateError('Patient registration did not return a patient ID.');
      }
      await ref
          .read(patientRepositoryProvider)
          .addToQueue(
            patientId: patientId,
            doctorId: profile.id,
            consultationDate:
                '${details.date.year}-${details.date.month.toString().padLeft(2, '0')}-${details.date.day.toString().padLeft(2, '0')}',
            session: details.session,
            consultationNotes: details.notes,
          );
      if (!mounted) return;
      await ref
          .read(patientDirectoryPresenterProvider.notifier)
          .setFilters(date: details.date, session: details.session);
      if (!mounted) return;
      AppToast.showSuccess(
        context,
        'Patient added to the queue',
        title: 'Queue updated',
      );
      context.go(AppPages.patients);
    } catch (error) {
      if (!mounted) return;
      AppToast.showError(
        context,
        error is ApiException ? error.message : error.toString(),
        title: 'Patient registration or queue update failed',
      );
    }
  }

  Future<void> _loadDoctorProfile() async {
    if (!mounted) return;
    final profileState = ref.read(doctorProfilePresenterProvider);
    if (profileState.isLoading || profileState.asData?.value != null) return;
    try {
      await ref.read(doctorProfilePresenterProvider.notifier).loadProfile();
    } catch (error) {
      if (!mounted) return;
      AppToast.showError(
        context,
        error is ApiException ? error.message : error.toString(),
        title: 'Unable to load clinic details',
      );
    }
  }

  Widget _dateField(BuildContext context) {
    return TextFormField(
      controller: _dateOfBirthController,
      keyboardType: TextInputType.datetime,
      textCapitalization: TextCapitalization.none,
      inputFormatters: [_DateSlashInputFormatter()],
      decoration: InputDecoration(
        labelText: 'Date of birth *',
        hintText: 'DD/MM/YYYY',
        prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        suffixIcon: IconButton(
          tooltip: 'Choose date',
          onPressed: () => _chooseDate(context),
          icon: const Icon(Icons.arrow_drop_down_rounded),
        ),
      ),
      validator: _validateDateOfBirth,
      onChanged: (value) {
        setState(() => _dateOfBirth = _parseDate(value));
      },
    );
  }

  Future<void> _chooseDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Select date of birth',
    );
    if (picked != null) {
      setState(() {
        _dateOfBirth = picked;
        _dateOfBirthController.text = _formatDate(picked);
      });
    }
  }

  String? _validateDateOfBirth(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Date of birth is required';
    }
    if (_parseDate(value) == null) {
      return 'Enter a valid date (DD/MM/YYYY) that is not in the future';
    }
    return null;
  }

  DateTime? _parseDate(String value) {
    final parts = value.split('/');
    if (parts.length != 3 ||
        parts[0].length != 2 ||
        parts[1].length != 2 ||
        parts[2].length != 4) {
      return null;
    }

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;
    if (year < 1900) return null;

    final date = DateTime(year, month, day);
    final isValidDate =
        date.year == year && date.month == month && date.day == day;
    final today = DateTime.now();
    final isNotInFuture = !date.isAfter(
      DateTime(today.year, today.month, today.day),
    );
    return isValidDate && isNotInFuture ? date : null;
  }

  Widget _genderField() {
    return DropdownButtonFormField<String>(
      initialValue: _gender,
      decoration: const InputDecoration(
        labelText: 'Gender *',
        prefixIcon: Icon(Icons.wc_outlined, size: 18),
      ),
      items: const [
        DropdownMenuItem(value: 'Male', child: Text('Male')),
        DropdownMenuItem(value: 'Female', child: Text('Female')),
        DropdownMenuItem(value: 'Other', child: Text('Other')),
      ],
      validator: (value) => value == null ? 'Select gender' : null,
      onChanged: (value) => setState(() => _gender = value),
    );
  }

  Widget _bloodGroupField() {
    const groups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];
    return DropdownButtonFormField<String>(
      initialValue: _bloodGroup,
      decoration: const InputDecoration(
        labelText: 'Blood group',
        prefixIcon: Icon(Icons.bloodtype_outlined, size: 18),
      ),
      items: groups
          .map((group) => DropdownMenuItem(value: group, child: Text(group)))
          .toList(),
      onChanged: (value) => setState(() => _bloodGroup = value),
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    bool requiredField = false,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        labelText: requiredField ? '$label *' : label,
      ),
      validator: validator,
    );
  }

  String? _required(String? value, String label) {
    return value == null || value.trim().isEmpty ? '$label is required' : null;
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Contact number is required';
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return digits.length == 10 ? null : 'Enter a valid 10-digit phone number';
  }

  String? _validateOptionalPhone(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return _validatePhone(value);
  }

  String? _optional(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _formatDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }
}

class _DateSlashInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rawDigits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final digits = rawDigits.length > 8 ? rawDigits.substring(0, 8) : rawDigits;
    final text = StringBuffer();
    for (var index = 0; index < digits.length; index++) {
      if (index == 2 || index == 4) text.write('/');
      text.write(digits[index]);
    }

    final digitsBeforeCursor = newValue.text
        .substring(
          0,
          newValue.selection.extentOffset.clamp(0, newValue.text.length),
        )
        .replaceAll(RegExp(r'\D'), '')
        .length
        .clamp(0, digits.length);
    final cursor =
        (digitsBeforeCursor +
                (digitsBeforeCursor > 2 ? 1 : 0) +
                (digitsBeforeCursor > 4 ? 1 : 0))
            .clamp(0, text.length);
    return TextEditingValue(
      text: text.toString(),
      selection: TextSelection.collapsed(offset: cursor),
    );
  }
}

class _QueueDetailsDialog extends StatefulWidget {
  @override
  State<_QueueDetailsDialog> createState() => _QueueDetailsDialogState();
}

class _QueueDetailsDialogState extends State<_QueueDetailsDialog> {
  DateTime _date = DateTime.now();
  String _session = 'MORNING';
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
    alignment: Alignment.center,
    insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
    child: SizedBox(
      width: (MediaQuery.sizeOf(context).width - 24)
          .clamp(0.0, 720.0)
          .toDouble(),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 720,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 26, 28, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Add to Patient Queue',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.heading,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose a consultation date and session for this patient.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 22),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text(
                    'Consultation date: ${_formatQueueDate(_date)}',
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _session,
                  decoration: const InputDecoration(labelText: 'Session'),
                  items: const [
                    DropdownMenuItem(value: 'MORNING', child: Text('Morning')),
                    DropdownMenuItem(
                      value: 'AFTERNOON',
                      child: Text('Afternoon'),
                    ),
                    DropdownMenuItem(value: 'EVENING', child: Text('Evening')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _session = value);
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _notesController,
                  minLines: 3,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Consultation notes',
                    hintText: 'Add any notes for this consultation',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    FilledButton.icon(
                      onPressed: () => Navigator.pop(
                        context,
                        (
                          date: _date,
                          session: _session,
                          notes: _notesController.text.trim(),
                        ),
                      ),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Add to queue'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
String _formatQueueDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

class _ClinicContextCard extends StatelessWidget {
  final String? clinicName;
  final bool isLoading;
  final bool hasError;
  final VoidCallback onRetry;

  const _ClinicContextCard({
    required this.clinicName,
    required this.isLoading,
    required this.hasError,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.location_on_outlined, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Registering patient under',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  clinicName ??
                      (isLoading
                          ? 'Loading clinic details...'
                          : hasError
                          ? 'Unable to load clinic details'
                          : 'Clinic details are required to register a patient'),
                  style: TextStyle(
                    color: AppColors.heading,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (isLoading)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (hasError)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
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
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 20),
          ...children.map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: child,
            ),
          ),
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
        if (constraints.maxWidth < 560) {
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
