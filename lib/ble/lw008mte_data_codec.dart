import 'lw008mte_param_helpers.dart';

class Lw008mtePayloadConfig {
  const Lw008mtePayloadConfig({required this.confirmed, required this.retransIndex});

  final bool confirmed;
  final int retransIndex;

  static Lw008mtePayloadConfig fromBytes(List<int> data) {
    if (data.length < 2) {
      return const Lw008mtePayloadConfig(confirmed: false, retransIndex: 0);
    }
    return Lw008mtePayloadConfig(
      confirmed: data[0] == 1,
      retransIndex: (data[1] - 1).clamp(0, 3),
    );
  }

  List<int> toBytes() => [confirmed ? 1 : 0, retransIndex + 1];
}

class Lw008mteTimePoint {
  Lw008mteTimePoint({required this.hour, required this.minute});

  int hour;
  int minute;

  int toMinutes() => hour * 60 + minute;

  static Lw008mteTimePoint fromMinutes(int value) {
    if (value == 0) {
      return Lw008mteTimePoint(hour: 0, minute: 0);
    }
    final hour = value ~/ 60;
    final minute = value % 60;
    return Lw008mteTimePoint(hour: hour == 24 ? 0 : hour, minute: minute);
  }
}

class Lw008mteTimeSegment {
  Lw008mteTimeSegment({
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    required this.reportInterval,
  });

  int startHour;
  int startMinute;
  int endHour;
  int endMinute;
  int reportInterval;

  List<int> encode() {
    final start = startHour * 60 + startMinute;
    final end = endHour * 60 + endMinute;
    return [
      ...Lw008mteParamHelpers.uint16Bytes(start),
      ...Lw008mteParamHelpers.uint16Bytes(end),
      ...Lw008mteParamHelpers.int32Bytes(reportInterval),
    ];
  }
}

class Lw008mteExportRecord {
  Lw008mteExportRecord({required this.rawData, DateTime? time}) : time = time ?? DateTime.now();

  final DateTime time;
  final String rawData;
}

class Lw008mteStorageNotifyParseResult {
  const Lw008mteStorageNotifyParseResult({this.records, this.totalSum});

  final List<Lw008mteExportRecord>? records;
  final int? totalSum;
}

class Lw008mteDataCodec {
  Lw008mteDataCodec._();

  static List<int> encodeTimePoints(List<Lw008mteTimePoint> points) {
    final bytes = <int>[];
    for (final point in points) {
      bytes.addAll(Lw008mteParamHelpers.uint16Bytes(point.toMinutes()));
    }
    return bytes;
  }

  static List<Lw008mteTimePoint> decodeTimePoints(List<int> data) {
    final points = <Lw008mteTimePoint>[];
    for (var i = 0; i + 1 < data.length; i += 2) {
      final minutes = Lw008mteParamHelpers.uint16(data.sublist(i, i + 2));
      points.add(Lw008mteTimePoint.fromMinutes(minutes));
    }
    return points;
  }

  static List<int> encodeTimeSegments(List<Lw008mteTimeSegment> segments) {
    final bytes = <int>[];
    for (final segment in segments) {
      bytes.addAll(segment.encode());
    }
    return bytes;
  }

  static List<Lw008mteTimeSegment> decodeTimeSegments(List<int> data) {
    final segments = <Lw008mteTimeSegment>[];
    for (var i = 0; i + 7 < data.length; i += 8) {
      final start = Lw008mteParamHelpers.uint16(data.sublist(i, i + 2));
      final end = Lw008mteParamHelpers.uint16(data.sublist(i + 2, i + 4));
      final interval = Lw008mteParamHelpers.int32(data.sublist(i + 4, i + 8));
      final startPoint = Lw008mteTimePoint.fromMinutes(start);
      final endPoint = Lw008mteTimePoint.fromMinutes(end);
      segments.add(
        Lw008mteTimeSegment(
          startHour: startPoint.hour,
          startMinute: startPoint.minute,
          endHour: endPoint.hour,
          endMinute: endPoint.minute,
          reportInterval: interval,
        ),
      );
    }
    return segments;
  }

  static List<String> decodeMacRules(List<int> data) {
    final rules = <String>[];
    var index = 0;
    while (index < data.length) {
      final length = data[index];
      index++;
      if (index + length > data.length) break;
      rules.add(Lw008mteParamHelpers.bytesToHex(data.sublist(index, index + length)));
      index += length;
    }
    return rules;
  }

  static List<int> encodeMacRules(List<String> macs) {
    final bytes = <int>[];
    for (final mac in macs) {
      final macBytes = Lw008mteParamHelpers.hexToBytes(mac);
      if (macBytes.isEmpty) continue;
      bytes.add(macBytes.length);
      bytes.addAll(macBytes);
    }
    return bytes;
  }

  static List<String> decodeNameRules(List<int> data) {
    final rules = <String>[];
    var index = 0;
    while (index < data.length) {
      final length = data[index];
      index++;
      if (index + length > data.length) break;
      rules.add(String.fromCharCodes(data.sublist(index, index + length)));
      index += length;
    }
    return rules;
  }

  static List<int> encodeNameRules(List<String> names) {
    final bytes = <int>[];
    for (final name in names) {
      final nameBytes = name.codeUnits;
      if (nameBytes.isEmpty) continue;
      bytes.add(nameBytes.length);
      bytes.addAll(nameBytes);
    }
    return bytes;
  }

  /// LW008-MTE indicator status: 6 bytes (one flag per byte).
  static List<int> encodeIndicatorBytes({
    required bool lowPower,
    required bool bleAdvCheck,
    required bool networkCheck,
    required bool fix,
    required bool fixSuccess,
    required bool fixFail,
  }) {
    return [
      lowPower ? 1 : 0,
      bleAdvCheck ? 1 : 0,
      networkCheck ? 1 : 0,
      fix ? 1 : 0,
      fixSuccess ? 1 : 0,
      fixFail ? 1 : 0,
    ];
  }

  static Map<String, bool> decodeIndicatorBytes(List<int> data) {
    bool enabled(int index) => data.length > index && (data[index] & 0xFF) == 1;
    return {
      'lowPower': enabled(0),
      'bleAdvCheck': enabled(1),
      'networkCheck': enabled(2),
      'fix': enabled(3),
      'fixSuccess': enabled(4),
      'fixFail': enabled(5),
    };
  }

  static Lw008mteStorageNotifyParseResult? parseStorageNotify(List<int> value) {
    if (value.length < 6 || value[0] != 0xED || value[1] != 0x02) {
      return null;
    }
    // Native ExportDataActivity: MokoUtils.toInt(value[2..4]) == 0x01
    final cmd = Lw008mteParamHelpers.uint16(value, offset: 2);
    if (cmd != 0x01) {
      return null;
    }
    final dataCount = value[5] & 0xFF;
    if (dataCount > 0) {
      final notifyTime = DateTime.now();
      final records = <Lw008mteExportRecord>[];
      var index = 6;
      while (index < value.length) {
        final dataLength = value[index] & 0xFF;
        index++;
        var rawData = '';
        if (dataLength > 0 && index + dataLength <= value.length) {
          rawData = Lw008mteParamHelpers.bytesToHex(
            value.sublist(index, index + dataLength),
          );
          index += dataLength;
        }
        records.add(Lw008mteExportRecord(rawData: rawData, time: notifyTime));
      }
      return Lw008mteStorageNotifyParseResult(records: records);
    }
    if (value.length > 5) {
      var sum = 0;
      for (var i = 5; i < value.length; i++) {
        sum = (sum << 8) | (value[i] & 0xFF);
      }
      return Lw008mteStorageNotifyParseResult(totalSum: sum);
    }
    return null;
  }

  static List<int> encodeLoraUplinkStrategy({
    required bool adr,
    required int dr1,
    required int dr2,
  }) =>
      [adr ? 1 : 0, 1, dr1, dr2];

  static List<int> encodeAccCondition(int threshold, int duration) => [threshold, duration];
}
