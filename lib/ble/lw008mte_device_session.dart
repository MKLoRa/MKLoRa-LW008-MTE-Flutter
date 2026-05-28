import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../models/ble_device_info.dart';
import 'lw008mte_ble_client.dart';
import 'lw008mte_export_data_store.dart';
import 'lw008mte_protocol_api.dart';

class Lw008mteDeviceSession {
  Lw008mteDeviceSession._({
    required this.deviceInfo,
    required this.client,
    required this.protocol,
    required this.deviceInfoApi,
  });

  final BleDeviceInfo deviceInfo;
  final Lw008mteBleClient client;
  final Lw008mteProtocolApi protocol;
  final Lw008mteDeviceInfoApi deviceInfoApi;
  final Lw008mteExportDataStore exportData = Lw008mteExportDataStore();

  static Lw008mteDeviceSession? _active;

  static Lw008mteDeviceSession? get active => _active;

  static Future<Lw008mteDeviceSession> connect({
    required BleDeviceInfo deviceInfo,
    String? password,
  }) async {
    final bluetoothDevice = BluetoothDevice.fromId(deviceInfo.id.str);
    final client = Lw008mteBleClient();

    await client.connectWithRetry(bluetoothDevice);

    if (password != null && password.isNotEmpty) {
      final verified = await client.verifyPassword(password);
      if (!verified) {
        await client.disconnect();
        throw Lw008mteProtocolException('Password verification failed');
      }
    }

    final session = Lw008mteDeviceSession._(
      deviceInfo: deviceInfo,
      client: client,
      protocol: Lw008mteProtocolApi(client),
      deviceInfoApi: Lw008mteDeviceInfoApi(client),
    );
    _active = session;
    return session;
  }

  Future<void> disconnect() async {
    await client.disconnect();
    clearActiveIfMatches(this);
  }

  static void clearActiveIfMatches(Lw008mteDeviceSession session) {
    if (_active == session) {
      _active = null;
    }
  }
}
