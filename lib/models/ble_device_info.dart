import 'package:flutter_blue_plus/flutter_blue_plus.dart';

String hexString(List<int> data) {
  return data
      .map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join(' ');
}

class BleDeviceInfo {
  final DeviceIdentifier id;
  final String name;
  final String macAddress;
  final int rssi;
  final int? txPowerLevel;
  final int deviceType;
  final int lowPowerState;
  final int batteryVoltageMv;
  final bool passwordEnabled;
  final List<int> rawServiceData;
  final int lastScanMs;
  final int scanIntervalMs;

  BleDeviceInfo({
    required this.id,
    required this.name,
    required this.macAddress,
    required this.rssi,
    required this.txPowerLevel,
    required this.deviceType,
    required this.lowPowerState,
    required this.batteryVoltageMv,
    required this.passwordEnabled,
    required this.rawServiceData,
    this.lastScanMs = 0,
    this.scanIntervalMs = 0,
  });

  String get scanIntervalLabel =>
      scanIntervalMs == 0 ? '<->N/A' : '<->${scanIntervalMs}ms';

  /// MAC from advertisement service data (6 bytes after [deviceType]).
  String get advertisedMacAddress {
    final mac = macFromAdvertisementData(rawServiceData);
    return mac.isNotEmpty ? mac : macAddress;
  }

  static int _serviceDataOffset(List<int> data) {
    if (data.length >= 9 && data[0] == 0xAA && data[1] == 0x12) {
      return 2;
    }
    return 0;
  }

  static String macFromAdvertisementData(List<int> data) {
    final offset = _serviceDataOffset(data);
    if (data.length < offset + 7) {
      return '';
    }
    return _macFromBytes(data.sublist(offset + 1, offset + 7));
  }

  static List<int>? _aa12ServiceData(Map<Guid, List<int>> serviceData) {
    for (final entry in serviceData.entries) {
      if (entry.key.str.toLowerCase().contains('aa12')) {
        return entry.value;
      }
    }
    return null;
  }

  BleDeviceInfo copyWith({
    DeviceIdentifier? id,
    String? name,
    String? macAddress,
    int? rssi,
    int? txPowerLevel,
    int? deviceType,
    int? lowPowerState,
    int? batteryVoltageMv,
    bool? passwordEnabled,
    List<int>? rawServiceData,
    int? lastScanMs,
    int? scanIntervalMs,
  }) {
    return BleDeviceInfo(
      id: id ?? this.id,
      name: name ?? this.name,
      macAddress: macAddress ?? this.macAddress,
      rssi: rssi ?? this.rssi,
      txPowerLevel: txPowerLevel ?? this.txPowerLevel,
      deviceType: deviceType ?? this.deviceType,
      lowPowerState: lowPowerState ?? this.lowPowerState,
      batteryVoltageMv: batteryVoltageMv ?? this.batteryVoltageMv,
      passwordEnabled: passwordEnabled ?? this.passwordEnabled,
      rawServiceData: rawServiceData ?? this.rawServiceData,
      lastScanMs: lastScanMs ?? this.lastScanMs,
      scanIntervalMs: scanIntervalMs ?? this.scanIntervalMs,
    );
  }

  static String _macFromBytes(List<int> macBytes) {
    return macBytes
        .map((b) => (b & 0xFF).toRadixString(16).padLeft(2, '0').toUpperCase())
        .join(':');
  }

  /// LW008-MTE service data (AA12): type, MAC, battery, flags...
  static BleDeviceInfo? fromScanResult(ScanResult result) {
    final data = _aa12ServiceData(result.advertisementData.serviceData);
    if (data == null || data.length < 7) {
      return null;
    }

    final offset = _serviceDataOffset(data);
    if (data.length < offset + 7) {
      return null;
    }

    final deviceType = data[offset] & 0xFF;
    final macAddress = macFromAdvertisementData(data);
    final batteryOffset = offset + 7;
    final batteryVoltageMv = data.length >= batteryOffset + 2
        ? ((data[batteryOffset] & 0xFF) << 8) | (data[batteryOffset + 1] & 0xFF)
        : 0;
    final lowPowerOffset = batteryOffset + 2;
    final lowPowerState =
        data.length > lowPowerOffset ? data[lowPowerOffset] & 0xFF : 0;
    final passwordOffset = lowPowerOffset + 2;
    final passwordEnabled =
        data.length > passwordOffset && data[passwordOffset] == 0x01;

    return BleDeviceInfo(
      id: result.device.remoteId,
      name: result.advertisementData.advName.isNotEmpty
          ? result.advertisementData.advName
          : result.device.advName,
      macAddress: macAddress,
      rssi: result.rssi,
      txPowerLevel: result.advertisementData.txPowerLevel,
      deviceType: deviceType,
      lowPowerState: lowPowerState,
      batteryVoltageMv: batteryVoltageMv,
      passwordEnabled: passwordEnabled,
      rawServiceData: data,
    );
  }
}
