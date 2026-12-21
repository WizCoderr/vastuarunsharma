import 'dart:io';

import '../../data/local/storage_service.dart';

/// Device info the backend needs to allow one app install per student.
/// The ID is random, generated once and kept in app storage (a reinstall
/// creates a new one, which then needs admin approval).
Map<String, dynamic> appDeviceInfo(StorageService storage) {
  final String name;
  if (Platform.isAndroid) {
    name = 'Android phone';
  } else if (Platform.isIOS) {
    name = 'iPhone / iPad';
  } else {
    name = '${Platform.operatingSystem} device';
  }
  return {
    'platform': 'app',
    'deviceId': storage.getOrCreateDeviceId(),
    'deviceName': name,
  };
}
