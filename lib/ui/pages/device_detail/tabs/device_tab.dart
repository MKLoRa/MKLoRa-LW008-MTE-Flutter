import 'package:flutter/material.dart';

import '../../../../../app/product_type_controller.dart';
import '../../../../../ble/lw008mte.dart';
import '../../../../../ble/lw008mte_device_session.dart';
import '../../../../../ble/lw008mte_param_helpers.dart';
import '../../../../../ui/widgets/ble_loading_overlay.dart';
import '../../../../../ui/widgets/common_confirm_dialog.dart';
import '../../../../../ui/widgets/device_detail/bottom_picker_dialog.dart';
import '../../../../../ui/widgets/device_detail/settings_widgets.dart';
import '../../../../../viewmodels/ble_scan_view_model.dart';
import '../device/export_data_page.dart';
import '../device/indicator_settings_page.dart';
import '../device/on_off_settings_page.dart';
import '../device/system_info_page.dart';

class DeviceTab extends StatefulWidget {
  const DeviceTab({super.key, required this.session, required this.onSaveReady});

  final Lw008mteDeviceSession session;
  final void Function(Future<bool> Function() save) onSaveReady;

  @override
  State<DeviceTab> createState() => DeviceTabState();
}

class DeviceTabState extends State<DeviceTab> {
  static const _lowPowerPrompts = ['10%', '20%', '30%', '40%', '50%', '60%'];

  int _timeZoneIndex = 40;
  bool _lowPowerPayload = true;
  int _lowPowerPromptIndex = 0;
  final _reportIntervalController = TextEditingController();

  bool get _isLw011Mt => appProductTypeController.isLw011Mt;

  @override
  void initState() {
    super.initState();
    widget.onSaveReady(_save);
  }

  Future<void> reload({bool showOverlay = true}) async {
    await runWithBleLoading(
      context,
      () async {
        final api = widget.session.protocol;
        final timeZone = await api.readTimeZone();
        final payload = await api.readLowPowerPayloadEnable();
        final interval = await api.readLowPowerReportInterval();
        Lw008mteParamResult? lowPowerPercent;
        if (_isLw011Mt) {
          lowPowerPercent = await api.readLowPowerPercent();
        }
        if (!mounted) return;
        setState(() {
          _timeZoneIndex = Lw008mteParamHelpers.timeZoneIndexFromBytes(timeZone.data);
          _lowPowerPayload = Lw008mteParamHelpers.uint8(payload.data) == 1;
          _reportIntervalController.text =
              Lw008mteParamHelpers.uint8(interval.data).toString();
          if (lowPowerPercent != null) {
            _lowPowerPromptIndex = Lw008mteParamHelpers
                .uint8(lowPowerPercent.data)
                .clamp(0, _lowPowerPrompts.length - 1);
          }
        });
      },
      showOverlay: showOverlay,
    );
  }

  Future<bool> _save() async {
    final intervalText = _reportIntervalController.text.trim();
    final interval = int.tryParse(intervalText);
    if (interval == null || interval < 1 || interval > 255) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Low-power report interval must be 1~255')),
        );
      }
      return false;
    }
    final api = widget.session.protocol;
    final writes = <Future<bool>>[
      api.writeTimeZone(Lw008mteParamHelpers.timeZoneBytesFromIndex(_timeZoneIndex)),
      api.writeLowPowerPayloadEnable([_lowPowerPayload ? 1 : 0]),
      api.writeLowPowerReportInterval([interval]),
    ];
    if (_isLw011Mt) {
      writes.add(api.writeLowPowerPercent([_lowPowerPromptIndex]));
    }
    final results = await Future.wait(writes);
    return results.every((r) => r);
  }

  Future<void> _pickLowPowerPrompt() async {
    final index = await showBottomPicker(
      context: context,
      options: _lowPowerPrompts,
      selectedIndex: _lowPowerPromptIndex,
    );
    if (index != null) setState(() => _lowPowerPromptIndex = index);
  }

  Future<void> _pickTimeZone() async {
    final zones = Lw008mteOptionLists.timeZones();
    final index = await showBottomPicker(
      context: context,
      options: zones,
      selectedIndex: _timeZoneIndex,
    );
    if (index != null) setState(() => _timeZoneIndex = index);
  }

  Future<void> _factoryReset() async {
    final ok = await showCommonConfirmDialog(
      context: context,
      message: 'Are you sure you want to factory reset?',
      actionColor: BleScanViewModel.titleBarColor,
    );
    if (!ok || !mounted) return;
    await runWithBleLoading(context, () => widget.session.protocol.writeResetEmpty());
  }

  @override
  void dispose() {
    _reportIntervalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final zones = Lw008mteOptionLists.timeZones();
    return ListView(
      padding: const EdgeInsets.all(10),
      children: [
        SettingsCard(
          child: SettingsNavRow(
            title: 'Local Data Sync',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExportDataPage(session: widget.session),
              ),
            ),
          ),
        ),
        SettingsCard(
          child: SettingsNavRow(
            title: 'Indicator Settings',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => IndicatorSettingsPage(session: widget.session),
              ),
            ),
          ),
        ),
        SettingsCard(
          child: SettingsLabelRow(
            label: 'Current Time Zone',
            child: BlueValueButton(
              text: zones[_timeZoneIndex.clamp(0, zones.length - 1)],
              onTap: _pickTimeZone,
            ),
          ),
        ),
        SettingsCard(
          child: Column(
            children: [
              SettingsCheckboxRow(
                label: 'Low-power Payload',
                value: _lowPowerPayload,
                onChanged: (v) => setState(() => _lowPowerPayload = v ?? false),
              ),
              const SizedBox(height: 16),
              SettingsLabelRow(
                label: 'Low-power Report Interval',
                child: SettingsTextField(
                  controller: _reportIntervalController,
                  hint: '1~255',
                  maxLength: 3,
                  width: 80,
                  suffix: 'x30mins',
                ),
              ),
              if (_isLw011Mt) ...[
                const SizedBox(height: 16),
                SettingsLabelRow(
                  label: 'Low Power Prompt',
                  child: BlueValueButton(
                    text: _lowPowerPrompts[_lowPowerPromptIndex],
                    onTap: _pickLowPowerPrompt,
                  ),
                ),
              ],
            ],
          ),
        ),
        SettingsCard(
          child: SettingsNavRow(
            title: 'On/Off Settings',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => OnOffSettingsPage(session: widget.session),
              ),
            ),
          ),
        ),
        SettingsCard(
          child: SettingsNavRow(
            title: 'Device Information',
            onTap: () async {
              final result = await Navigator.of(context).push<SystemInfoDfuResult>(
                MaterialPageRoute(
                  builder: (_) => SystemInfoPage(session: widget.session),
                ),
              );
              if (!context.mounted) return;
              if (result == SystemInfoDfuResult.success ||
                  result == SystemInfoDfuResult.failed) {
                Navigator.of(context).pop(true);
              }
            },
          ),
        ),
        SettingsCard(
          child: SettingsNavRow(
            title: 'Factory Reset',
            onTap: _factoryReset,
          ),
        ),
      ],
    );
  }
}
