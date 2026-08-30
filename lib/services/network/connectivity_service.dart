import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum NetworkStatus { online, offline }

class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  Stream<NetworkStatus> get statusStream {
    return _connectivity.onConnectivityChanged.map((results) {
      final isOffline = results.isEmpty ||
          (results.length == 1 && results.first == ConnectivityResult.none);
      return isOffline ? NetworkStatus.offline : NetworkStatus.online;
    });
  }

  Future<NetworkStatus> checkCurrentStatus() async {
    try {
      final results = await _connectivity.checkConnectivity();
      final isOffline = results.isEmpty ||
          (results.length == 1 && results.first == ConnectivityResult.none);
      return isOffline ? NetworkStatus.offline : NetworkStatus.online;
    } catch (_) {
      return NetworkStatus.online;
    }
  }
}

final connectivityServiceProvider = Provider<ConnectivityService>((ref) {
  return ConnectivityService();
});

final networkStatusStreamProvider = StreamProvider<NetworkStatus>((ref) {
  return ref.watch(connectivityServiceProvider).statusStream;
});

final isOfflineProvider = Provider<bool>((ref) {
  final asyncStatus = ref.watch(networkStatusStreamProvider);
  return asyncStatus.value == NetworkStatus.offline;
});
