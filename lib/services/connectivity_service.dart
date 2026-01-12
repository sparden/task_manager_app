import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  StreamController<bool>? _connectionController;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  Stream<bool> get connectionStream {
    _connectionController ??= StreamController<bool>.broadcast();
    return _connectionController!.stream;
  }

  Future<bool> isConnected() async {
    final result = await _connectivity.checkConnectivity();
    return _isResultConnected(result);
  }

  void startMonitoring() {
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final isConnected = _isResultConnected(results);
      _connectionController?.add(isConnected);
    });
  }

  bool _isResultConnected(List<ConnectivityResult> results) {
    return results.any((result) =>
        result == ConnectivityResult.mobile ||
        result == ConnectivityResult.wifi ||
        result == ConnectivityResult.ethernet);
  }

  void dispose() {
    _subscription?.cancel();
    _connectionController?.close();
    _connectionController = null;
  }
}
