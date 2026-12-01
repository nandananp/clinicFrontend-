import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_providers.dart';
import '../../data/datasources/patient_remote_datasource.dart';
import '../../data/repositories/patient_repository_impl.dart';
import '../../domain/entities/patient_queue_page.dart';
import '../../domain/repositories/patient_repository.dart';

final patientDirectoryDataSourceProvider = Provider<PatientRemoteDataSource>((
  ref,
) {
  return PatientRemoteDataSourceImpl(apiClient: ref.watch(apiClientProvider));
});

final patientDirectoryRepositoryProvider = Provider<PatientRepository>((ref) {
  return PatientRepositoryImpl(
    dataSource: ref.watch(patientDirectoryDataSourceProvider),
  );
});

final patientDirectoryPresenterProvider =
    AsyncNotifierProvider<PatientDirectoryPresenter, PatientQueuePage>(
      PatientDirectoryPresenter.new,
    );

class PatientDirectoryPresenter extends AsyncNotifier<PatientQueuePage> {
  late final PatientRepository _repository;
  DateTime selectedDate = DateTime.now();
  String selectedSession = _sessionForCurrentTime();
  int page = 0;
  int pageSize = 20;

  @override
  Future<PatientQueuePage> build() async {
    _repository = ref.watch(patientDirectoryRepositoryProvider);
    return _fetch();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<PatientQueuePage> _fetch() {
    final date =
        '${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}';
    return _repository.fetchPatientQueue(
      consultationDate: date,
      session: selectedSession,
      page: page,
      size: pageSize,
    );
  }

  Future<void> setFilters({DateTime? date, String? session}) async {
    selectedDate = date ?? selectedDate;
    selectedSession = session ?? selectedSession;
    page = 0;
    await refresh();
  }

  Future<void> setPage(int value) async {
    page = value;
    await refresh();
  }

  Future<void> setPageSize(int value) async {
    pageSize = value;
    page = 0;
    await refresh();
  }
}

String _sessionForCurrentTime() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'MORNING';
  if (hour < 17) return 'AFTERNOON';
  return 'EVENING';
}
