import 'package:flutter/material.dart';

import '../../../../../app/product_type_controller.dart';
import '../../../../../ble/lw008mte_ble_client.dart';
import '../../../../../ble/lw008mte_device_session.dart';
import '../../../../../ble/lw008mte_param_helpers.dart';
import '../../../../../ble/lw008mte_protocol_named_api.dart';
import '../../../../../ui/widgets/ble_loading_overlay.dart';
import '../../../../../ui/widgets/common_confirm_dialog.dart';
import '../../../../../ui/widgets/device_detail/bottom_picker_dialog.dart';
import '../../../../../ui/widgets/device_detail/settings_widgets.dart';
import '../../../../../viewmodels/ble_scan_view_model.dart';
import '../device_detail_utils.dart';

class OnOffSettingsPage extends StatefulWidget {
  const OnOffSettingsPage({super.key, required this.session});
  final Lw008mteDeviceSession session;

  @override
  State<OnOffSettingsPage> createState() => _OnOffSettingsPageState();
}

class _OnOffSettingsPageState extends State<OnOffSettingsPage> {
  static const _powerOnMethods = [
    'Continuous approach',
    'Multiple approaches',
  ];

  bool _shutdownPayload = false;
  bool _offByButton = false;
  bool _autoPowerOn = false;
  int _powerOnMethodIndex = 0;

  bool get _isLw011Mt => appProductTypeController.isLw011Mt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    await runWithBleLoading(context, () async {
      final api = widget.session.protocol;
      final tasks = <Future<Lw008mteParamResult>>[
        api.readOffByMagnetic(),
        api.readShutdownPayloadEnable(),
        api.readOffByButton(),
      ];
      if (_isLw011Mt) {
        tasks.add(api.readAutoPowerOnEnable());
      }
      final results = await Future.wait(tasks);
      if (!mounted) return;
      setState(() {
        _powerOnMethodIndex =
            Lw008mteParamHelpers.uint8(results[0].data).clamp(0, _powerOnMethods.length - 1);
        _shutdownPayload = Lw008mteParamHelpers.uint8(results[1].data) == 1;
        _offByButton = Lw008mteParamHelpers.uint8(results[2].data) == 1;
        if (_isLw011Mt) {
          _autoPowerOn = Lw008mteParamHelpers.uint8(results[3].data) == 1;
        }
      });
    });
  }

  Future<void> _toggle({
    required bool current,
    required Future<bool> Function(int value) write,
    required void Function(bool value) setLocal,
  }) async {
    final next = !current;
    setState(() => setLocal(next));
    await runWithBleLoading(context, () async {
      final ok = await write(next ? 1 : 0);
      if (!mounted) return;
      if (!ok) {
        setState(() => setLocal(current));
        showProtocolResultToast(context, ok: false);
        return;
      }
      await _load();
      if (mounted) {
        showProtocolResultToast(context, ok: true);
      }
    });
  }

  Future<void> _pickPowerOnMethod() async {
    final index = await showBottomPicker(
      context: context,
      options: _powerOnMethods,
      selectedIndex: _powerOnMethodIndex,
    );
    if (index == null || index == _powerOnMethodIndex) return;
    setState(() => _powerOnMethodIndex = index);
    await runWithBleLoading(context, () async {
      final ok = await widget.session.protocol.writeOffByMagnetic([index]);
      if (!mounted) return;
      if (!ok) {
        await _load();
        showProtocolResultToast(context, ok: false);
        return;
      }
      showProtocolResultToast(context, ok: true);
    });
  }

  Future<void> _powerOff() async {
    final ok = await showCommonConfirmDialog(
      context: context,
      title: 'Warning!',
      message:
          'Are you sure to turn off the device? Please make sure the device has a button to turn on!',
      confirmText: 'OK',
      actionColor: BleScanViewModel.titleBarColor,
    );
    if (!ok || !mounted) return;
    await runWithBleLoading(
      context,
      () => widget.session.protocol.writeCloseEmpty(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final api = widget.session.protocol;
    return DetailScaffold(
      title: 'ON/OFF Settings',
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          SettingsCard(
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsLabelRow(
                  label: 'Power-On Method',
                  child: BlueValueButton(
                    text: _powerOnMethods[_powerOnMethodIndex],
                    onTap: _pickPowerOnMethod,
                  ),
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  label: 'Shut-Down Payload',
                  value: _shutdownPayload,
                  onChanged: (_) => _toggle(
                    current: _shutdownPayload,
                    write: (v) => api.writeShutdownPayloadEnable([v]),
                    setLocal: (v) => _shutdownPayload = v,
                  ),
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  label: 'OFF by Button',
                  value: _offByButton,
                  onChanged: (_) => _toggle(
                    current: _offByButton,
                    write: (v) => api.writeOffByButton([v]),
                    setLocal: (v) => _offByButton = v,
                  ),
                ),
                if (_isLw011Mt) ...[
                  const SettingsDivider(),
                  SettingsSwitchRow(
                    label: 'Auto Power On',
                    value: _autoPowerOn,
                    onChanged: (_) => _toggle(
                      current: _autoPowerOn,
                      write: (v) => api.writeAutoPowerOnEnable([v]),
                      setLocal: (v) => _autoPowerOn = v,
                    ),
                  ),
                ],
                const SettingsDivider(),
                SettingsNavRow(
                  title: 'Power Off',
                  onTap: _powerOff,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
