import 'lw008mte_ble_client.dart';
import 'lw008mte_param_key.dart';

class Lw008mteProtocolApi {
  Lw008mteProtocolApi(this._client);

  final Lw008mteBleClient _client;

  Lw008mteBleClient get client => _client;

  Future<bool> verifyPassword(String password) {
    return _client.verifyPassword(password);
  }

  Future<Lw008mteParamResult> readParam(
    Lw008mteParamKey key, {
    Lw008mteParamChannel channel = Lw008mteParamChannel.runtime,
    bool packet = false,
  }) {
    if (!key.canRead) {
      throw Lw008mteProtocolException('Parameter ${key.name} is write-only');
    }
    return _client.readParam(
      cmd: key.cmd,
      subCmd: key.subCmd,
      channel: channel,
      packet: packet,
    );
  }

  Future<bool> writeParam(
    Lw008mteParamKey key,
    List<int> data, {
    Lw008mteParamChannel channel = Lw008mteParamChannel.runtime,
    bool packet = false,
  }) {
    if (!key.canWrite) {
      throw Lw008mteProtocolException('Parameter ${key.name} is read-only');
    }
    return _client.writeParam(
      cmd: key.cmd,
      subCmd: key.subCmd,
      data: data,
      channel: channel,
      packet: packet,
    );
  }

}

class Lw008mteDeviceInfoApi {
  Lw008mteDeviceInfoApi(this._client);

  final Lw008mteBleClient _client;

  Future<String> readModelNumber() => _client.readModelNumber();
  Future<String> readSerialNumber() => _client.readSerialNumber();
  Future<String> readFirmwareRevision() => _client.readFirmwareRevision();
  Future<String> readHardwareRevision() => _client.readHardwareRevision();
  Future<String> readSoftwareRevision() => _client.readSoftwareRevision();
  Future<String> readManufacturerName() => _client.readManufacturerName();
}
