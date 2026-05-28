import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../../ble/lw008mte_device_session.dart';
import '../../../../ble/lw008mte_param_helpers.dart';
import '../../../../ble/lw008mte_protocol_named_api.dart';
import '../../../../dfu/lw008mte_dfu_coordinator.dart';
import '../../../../dfu/lw008mte_dfu_service.dart';
import '../../../../dfu/lw008mte_dfu_utils.dart';
import '../../../../ui/theme/device_detail_theme.dart';
import '../../../../ui/widgets/ble_loading_overlay.dart';
import '../../../../ui/widgets/common_confirm_dialog.dart';
import '../../../../ui/widgets/device_detail/settings_widgets.dart';
import '../../../../ui/widgets/dfu_progress_dialog.dart';
import '../../../../viewmodels/ble_scan_view_model.dart';

enum SystemInfoDfuResult {
  success,
  failed,
}

class SystemInfoPage extends StatefulWidget {
  const SystemInfoPage({super.key, required this.session});

  final Lw008mteDeviceSession session;

  @override
  State<SystemInfoPage> createState() => _SystemInfoPageState();
}

class _SystemInfoPageState extends State<SystemInfoPage> {
  String _manufacturer = '-';
  String _firmware = '-';
  String _hardware = '-';
  String _demand = '-';
  String _model = '-';
  String _mac = '-';
  String _battery = '-';
  var _dfuRunning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await runWithBleLoading(context, () async {
      final api = widget.session.protocol;
      final infoApi = widget.session.deviceInfoApi;
      final manufacturer = await infoApi.readManufacturerName();
      final firmware = await infoApi.readFirmwareRevision();
      final hardware = await infoApi.readHardwareRevision();
      final demand = await api.readDemandVersion();
      final model = await infoApi.readModelNumber();
      final chipMac = await api.readChipMac();
      final battery = await api.readBatteryPower();
      if (!mounted) return;
      setState(() {
        _manufacturer = _textOrDashString(manufacturer);
        _firmware = _textOrDashString(firmware);
        _hardware = _textOrDashString(hardware);
        _demand = _textOrDash(demand.data);
        _model = _textOrDashString(model);
        _mac = Lw008mteParamHelpers.formatMac(chipMac.data);
        if (_mac.isEmpty) _mac = '-';
        if (battery.data.length >= 2) {
          _battery = '${Lw008mteParamHelpers.uint16(battery.data)}mV';
        }
      });
    });
  }

  String _textOrDashString(String text) => text.isEmpty ? '-' : text;

  String _textOrDash(List<int> data) {
    final text = Lw008mteParamHelpers.bytesToString(data);
    return text.isEmpty ? '-' : text;
  }

  Future<void> _updateFirmware() async {
    if (_dfuRunning || _mac == '-' || _mac.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Para error!')),
        );
      }
      return;
    }

    final picked = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['zip'],
      withData: true,
    );
    if (!mounted || picked == null) return;

    late final String firmwarePath;
    try {
      firmwarePath = await lw008mtePrepareDfuFirmwarePath(picked.files.single);
    } on Lw008mteDfuFileException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
      }
      return;
    }

    final dfuAddress = lw008mteDfuDeviceAddress(
      deviceInfo: widget.session.deviceInfo,
      chipMac: _mac,
    );

    setState(() => _dfuRunning = true);
    DfuProgressHandle? progress;
    try {
      Lw008mteDfuCoordinator.begin(mac: _mac);
      await widget.session.disconnect();

      progress = await showDfuProgressDialog(context);
      await Lw008mteDfuService.start(
        address: dfuAddress,
        filePath: firmwarePath,
        onStatus: progress.update,
      );

      if (!mounted) return;
      closeDfuProgressDialog(context);
      await showCommonConfirmDialog(
        context: context,
        message: 'Update firmware successfully!\nPlease reconnect the device.',
        confirmText: 'OK',
        actionColor: BleScanViewModel.titleBarColor,
        barrierDismissible: false,
        showCancel: false,
      );
      if (mounted) {
        Navigator.of(context).pop(SystemInfoDfuResult.success);
      }
    } on Lw008mteDfuException catch (error) {
      if (mounted) {
        closeDfuProgressDialog(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
        Navigator.of(context).pop(SystemInfoDfuResult.failed);
      }
    } catch (error) {
      if (mounted) {
        closeDfuProgressDialog(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is Lw008mteDfuException
                  ? error.message
                  : 'Opps!DFU Failed. Please try again!',
            ),
          ),
        );
        Navigator.of(context).pop(SystemInfoDfuResult.failed);
      }
    } finally {
      Lw008mteDfuCoordinator.end();
      if (mounted) {
        setState(() => _dfuRunning = false);
      }
    }
  }

  Widget _infoRow(String label, String value, {Widget? trailing}) {
    return SettingsCard(
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: DeviceDetailTheme.textPrimary,
              ),
            ),
          ),
          if (trailing == null)
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
            )
          else ...[
            Text(
              value,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DetailScaffold(
      title: 'Device Information',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          _infoRow('Manufacturer', _manufacturer),
          _infoRow(
            'Firmware Version',
            _firmware,
            trailing: SizedBox(
              width: 70,
              height: 40,
              child: ElevatedButton(
                onPressed: _dfuRunning ? null : _updateFirmware,
                style: ElevatedButton.styleFrom(
                  backgroundColor: DeviceDetailTheme.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                child: const Text('DFU', style: TextStyle(fontSize: 15)),
              ),
            ),
          ),
          _infoRow('Hardware Version', _hardware),
          _infoRow('Demand Version', _demand),
          _infoRow('Product Model', _model),
          _infoRow('MAC Address', _mac),
          _infoRow('Battery', _battery),
        ],
      ),
    );
  }
}
