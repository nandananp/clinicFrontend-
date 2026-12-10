import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/token_storage.dart';
import 'api_client.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  return TokenStorage();
});

final sessionExpiredControllerProvider = Provider<StreamController<void>>((
  ref,
) {
  final controller = StreamController<void>.broadcast();
  ref.onDispose(controller.close);
  return controller;
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final sessionExpiredController = ref.watch(sessionExpiredControllerProvider);
  return ApiClient(
    tokenStorage: ref.watch(tokenStorageProvider),
    onSessionExpired: () {
      if (!sessionExpiredController.isClosed) {
        sessionExpiredController.add(null);
      }
    },
  );
});
