import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/api_providers.dart';
import '../../data/datasources/consultation_remote_datasource.dart';
import '../../data/repositories/consultation_repository_impl.dart';
import '../../domain/repositories/consultation_repository.dart';

final consultationRemoteDataSourceProvider =
    Provider<ConsultationRemoteDataSource>((ref) {
      return ConsultationRemoteDataSourceImpl(
        apiClient: ref.watch(apiClientProvider),
      );
    });

final consultationRepositoryProvider = Provider<ConsultationRepository>((ref) {
  return ConsultationRepositoryImpl(
    dataSource: ref.watch(consultationRemoteDataSourceProvider),
  );
});
