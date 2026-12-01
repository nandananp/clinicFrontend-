import 'package:data_table_2/data_table_2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/navigation/app_pages.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/api/api_providers.dart';
import '../../../../core/error/api_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../domain/entities/patient_directory_entry.dart';
import '../../domain/entities/patient_queue_page.dart';
import '../presenter/patient_directory_presenter.dart';

class PatientDirectoryScreen extends ConsumerStatefulWidget {
  final List<PatientDirectoryEntry> patients;

  const PatientDirectoryScreen({super.key, this.patients = const []});

  @override
  ConsumerState<PatientDirectoryScreen> createState() =>
      _PatientDirectoryScreenState();
}

class _PatientDirectoryScreenState
    extends ConsumerState<PatientDirectoryScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PatientQueuePage> state;
    final PatientDirectoryPresenter? presenter;
    if (widget.patients.isNotEmpty) {
      state = AsyncData(
        PatientQueuePage(
          patients: widget.patients,
          page: 0,
          size: widget.patients.length,
          totalElements: widget.patients.length,
          totalPages: 1,
        ),
      );
      presenter = null;
    } else {
      state = ref.watch(patientDirectoryPresenterProvider);
      presenter = ref.read(patientDirectoryPresenterProvider.notifier);
    }
    final result = state.asData?.value;
    final query = _searchController.text.trim().toLowerCase();
    final patients =
        (widget.patients.isNotEmpty
                ? widget.patients
                : result?.patients ?? const <PatientDirectoryEntry>[])
            .where(
              (p) =>
                  p.name.toLowerCase().contains(query) ||
                  (p.contactNumber?.contains(query) ?? false) ||
                  (p.status?.toLowerCase().contains(query) ?? false),
            )
            .toList();
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.go(AppPages.dashboard),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back to dashboard',
        ),
        title: const Text('Patients'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: () => context.push(AppPages.patientRegister),
              icon: const Icon(Icons.person_add_alt_1, size: 18),
              label: const Text('Register patient'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1440),
          child: Padding(
            padding: EdgeInsets.all(width < 600 ? 16 : 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Patient queue',
                  style: TextStyle(
                    color: AppColors.heading,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Review scheduled consultations and patient check-in details.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 22),
                _FilterPanel(
                  date: presenter?.selectedDate ?? DateTime.now(),
                  searchController: _searchController,
                  onSearch: (_) => setState(() {}),
                  onDate: (date) => presenter?.setFilters(date: date),
                  onRefresh: () => presenter?.refresh(),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: state.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, _) => const SizedBox.shrink(),
                      data: (_) => patients.isEmpty
                          ? _MessageState(
                              icon: query.isNotEmpty
                                  ? Icons.search_off_rounded
                                  : Icons.people_outline_rounded,
                              title: query.isNotEmpty
                                  ? 'No matching patients'
                                  : 'No patients scheduled',
                              message: query.isNotEmpty
                                  ? 'Try a different name, contact number or status.'
                                  : 'There are no patients in this session for the selected date.',
                            )
                          : Column(
                              children: [
                                Expanded(
                                  child: DataTable2(
                                    minWidth: 950,
                                    showCheckboxColumn: false,
                                    headingRowHeight: 52,
                                    dataRowHeight: 68,
                                    columnSpacing: 20,
                                    horizontalMargin: 22,
                                    headingRowColor: WidgetStatePropertyAll(
                                      AppColors.grey50,
                                    ),
                                    headingTextStyle: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    columns: const [
                                      DataColumn2(
                                        label: Text('S.NO.'),
                                        fixedWidth: 72,
                                      ),
                                      DataColumn2(
                                        label: Text('PATIENT'),
                                        size: ColumnSize.L,
                                      ),
                                      DataColumn2(
                                        label: Text('CONTACT'),
                                        size: ColumnSize.M,
                                      ),
                                      DataColumn2(
                                        label: Text('TOKEN'),
                                        fixedWidth: 88,
                                      ),
                                      DataColumn2(
                                        label: Text('SESSION'),
                                        fixedWidth: 110,
                                      ),
                                      DataColumn2(
                                        label: Text('STATUS'),
                                        fixedWidth: 140,
                                      ),
                                      DataColumn2(
                                        label: Text('NOTES'),
                                        size: ColumnSize.L,
                                      ),
                                      DataColumn2(
                                        label: Text('ACTIONS'),
                                        fixedWidth: 100,
                                      ),
                                    ],
                                    rows: patients.asMap().entries.map((entry) {
                                      final index = entry.key;
                                      final patient = entry.value;
                                      return DataRow(
                                        onSelectChanged: (selected) {
                                          if (selected == true) {
                                            _confirmConsultation(patient);
                                          }
                                        },
                                        cells: [
                                          DataCell(
                                            Text(
                                              '${(result?.page ?? 0) * (result?.size ?? presenter?.pageSize ?? 20) + index + 1}',
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Row(
                                              children: [
                                                CircleAvatar(
                                                  radius: 18,
                                                  backgroundColor:
                                                      AppColors.primarySurface,
                                                  child: Text(
                                                    _initials(patient.name),
                                                    style: const TextStyle(
                                                      color: AppColors.primary,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        patient.name,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          color:
                                                              AppColors.heading,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontSize: 13,
                                                        ),
                                                      ),
                                                      if (patient.address !=
                                                          null)
                                                        Text(
                                                          patient.address!,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: const TextStyle(
                                                            color: AppColors
                                                                .textSecondary,
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          DataCell(
                                            Text(patient.contactNumber ?? '-'),
                                          ),
                                          DataCell(
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 11,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.primarySurface,
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                              ),
                                              child: Text(
                                                patient.tokenNumber
                                                        ?.toString() ??
                                                    '-',
                                                style: const TextStyle(
                                                  color: AppColors.primaryDark,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            Text(patient.session ?? '-'),
                                          ),
                                          DataCell(
                                            _StatusPill(
                                              status:
                                                  patient.status ?? 'UNKNOWN',
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              patient.consultationNotes ?? '-',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                          DataCell(
                                            IconButton(
                                              tooltip: 'Edit patient details',
                                              onPressed: () =>
                                                  _editPatient(patient),
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                              ),
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      );
                                    }).toList(),
                                  ),
                                ),
                                _PaginationFooter(
                                  page: result?.page ?? 0,
                                  totalPages: result?.totalPages ?? 0,
                                  totalElements: result?.totalElements ?? 0,
                                  pageSize: presenter?.pageSize ?? 20,
                                  onPageSize: (size) =>
                                      presenter?.setPageSize(size),
                                  onPage: (page) => presenter?.setPage(page),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmConsultation(PatientDirectoryEntry patient) async {
    final shouldStart = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        constraints: const BoxConstraints(maxWidth: 600),
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 28),
        title: const Text('Start consultation?'),
        content: const SizedBox(
          width: 500,
          child: Text('Do you want to start the consultation now?'),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
        actions: [
          OutlinedButton(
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
    if (!mounted || shouldStart != true) return;
    context.go(AppPages.consultationForPatient(patient.id), extra: patient);
  }

  Future<void> _editPatient(PatientDirectoryEntry patient) async {
    final nameController = TextEditingController(text: patient.name);
    final contactController = TextEditingController(
      text: patient.contactNumber ?? '',
    );
    final addressController = TextEditingController(
      text: patient.address ?? '',
    );
    final formKey = GlobalKey<FormState>();
    var saving = false;

    try {
      final updated = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            constraints: const BoxConstraints(maxWidth: 640),
            title: const Text('Edit patient details'),
            content: SizedBox(
              width: 540,
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Patient name *',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter the patient name.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: contactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Contact number *',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter a contact number.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: addressController,
                      minLines: 2,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Address'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving
                    ? null
                    : () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!(formKey.currentState?.validate() ?? false)) {
                          return;
                        }
                        final parts = nameController.text
                            .trim()
                            .split(' ')
                            .where((part) => part.isNotEmpty)
                            .toList();
                        setDialogState(() => saving = true);
                        try {
                          await ref
                              .read(apiClientProvider)
                              .patch(
                                ApiEndpoints.patientById(patient.id),
                                data: {
                                  'firstName': parts.first,
                                  'lastName': parts.skip(1).join(' '),
                                  'contactNumber': contactController.text
                                      .trim(),
                                  'address': addressController.text.trim(),
                                },
                              );
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext, true);
                          }
                        } on ApiException catch (error) {
                          if (!dialogContext.mounted) return;
                          setDialogState(() => saving = false);
                          AppToast.showError(
                            dialogContext,
                            error.message,
                            title: 'Could not update patient',
                          );
                        } catch (error) {
                          if (!dialogContext.mounted) return;
                          setDialogState(() => saving = false);
                          AppToast.showError(
                            dialogContext,
                            error.toString(),
                            title: 'Could not update patient',
                          );
                        }
                      },
                child: Text(saving ? 'Saving...' : 'Save changes'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || updated != true) return;
      await ref.read(patientDirectoryPresenterProvider.notifier).refresh();
    } finally {
      nameController.dispose();
      contactController.dispose();
      addressController.dispose();
    }
  }
}

class _FilterPanel extends StatelessWidget {
  final DateTime date;
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final ValueChanged<DateTime> onDate;
  final VoidCallback onRefresh;
  const _FilterPanel({
    required this.date,
    required this.searchController,
    required this.onSearch,
    required this.onDate,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final filters = Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) onDate(picked);
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 17),
                label: Text(
                  '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  alignment: Alignment.centerLeft,
                ),
              ),
            ),
            const SizedBox(width: 12),
          ],
        );

        final search = TextField(
          controller: searchController,
          onChanged: onSearch,
          decoration: InputDecoration(
            hintText: 'Search this page',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: searchController.text.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      searchController.clear();
                      onSearch('');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        );

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: constraints.maxWidth < 900
              ? Column(
                  children: [
                    filters,
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: search),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: onRefresh,
                          tooltip: 'Refresh',
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(flex: 3, child: search),
                    const SizedBox(width: 14),
                    Expanded(flex: 2, child: filters),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: onRefresh,
                      tooltip: 'Refresh',
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  final int page, totalPages, totalElements, pageSize;
  final ValueChanged<int> onPage, onPageSize;
  const _PaginationFooter({
    required this.page,
    required this.totalPages,
    required this.totalElements,
    required this.pageSize,
    required this.onPage,
    required this.onPageSize,
  });
  @override
  Widget build(BuildContext context) {
    final start = totalElements == 0 ? 0 : page * pageSize + 1;
    final end = (page * pageSize + pageSize).clamp(0, totalElements);
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Text(
            '$start–$end of $totalElements patients',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const Spacer(),
          const Text(
            'Rows',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
          const SizedBox(width: 8),
          DropdownButton<int>(
            value: pageSize,
            underline: const SizedBox.shrink(),
            items: const [10, 20, 50]
                .map((n) => DropdownMenuItem(value: n, child: Text('$n')))
                .toList(),
            onChanged: (v) {
              if (v != null) onPageSize(v);
            },
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: page > 0 ? () => onPage(page - 1) : null,
            tooltip: 'Previous page',
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text(
            '${totalPages == 0 ? 0 : page + 1} / $totalPages',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          IconButton(
            onPressed: page + 1 < totalPages ? () => onPage(page + 1) : null,
            tooltip: 'Next page',
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});
  @override
  Widget build(BuildContext context) {
    final normalized = status.toUpperCase();
    final color = normalized == 'COMPLETED' || normalized == 'CHECKED_IN'
        ? AppColors.success
        : normalized == 'CANCELLED'
        ? AppColors.error
        : AppColors.warning;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title, message;
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
  });
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 38, color: AppColors.primary),
          const SizedBox(height: 14),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.heading,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );
}

String _initials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .take(2)
    .map((part) => part.isEmpty ? '' : part[0].toUpperCase())
    .join();
