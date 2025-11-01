import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';

class ConnectivityService {
  final Connectivity _connectivity = Connectivity();
  final StreamController<bool> _connectionStatusController =
      StreamController<bool>.broadcast();

  Stream<bool> get connectionStream => _connectionStatusController.stream;
  bool get isConnected => _lastStatus;

  bool _lastStatus = true;
  List<Function> _connectionCallbacks = [];

  ConnectivityService() {
    _init();
  }

  void _init() async {
    // Check initial status
    var result = await _connectivity.checkConnectivity();
    _updateStatus(result);

    // Listen for changes
    _connectivity.onConnectivityChanged.listen(_updateStatus);
  }

  void _updateStatus(List<ConnectivityResult> results) {
    bool newStatus =
        results.contains(ConnectivityResult.mobile) ||
        results.contains(ConnectivityResult.wifi);

    if (newStatus != _lastStatus) {
      _lastStatus = newStatus;
      _connectionStatusController.add(newStatus);

      // Notify all registered callbacks
      for (var callback in _connectionCallbacks) {
        callback(newStatus);
      }

      print('📶 Connectivity changed: $newStatus');
    }
  }

  // 🔧 NEW: Register callback for connection changes
  void addConnectionListener(Function(bool) callback) {
    _connectionCallbacks.add(callback);
  }

  // 🔧 NEW: Remove callback
  void removeConnectionListener(Function(bool) callback) {
    _connectionCallbacks.remove(callback);
  }

  Future<bool> checkConnection() async {
    var result = await _connectivity.checkConnectivity();
    return result.contains(ConnectivityResult.mobile) ||
        result.contains(ConnectivityResult.wifi);
  }

  void dispose() {
    _connectionStatusController.close();
    _connectionCallbacks.clear();
  }
}
