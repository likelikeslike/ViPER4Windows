import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:provider/provider.dart';
import 'package:viper4windows/l10n/app_localizations.dart';
import 'package:viper4windows/models/viper_state.dart';
import 'package:viper4windows/services/apo_registration_service.dart';
import 'package:viper4windows/services/file_logger.dart';
import 'package:viper4windows/theme/app_colors.dart';

final _log = AppLogger('SettingsPage');

class SettingsPage extends StatefulWidget {
  const SettingsPage({required this.onLocaleChanged, super.key});

  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final ApoRegistrationService _registration = ApoRegistrationService();
  List<ApoEndpointInfo> _endpoints = [];
  bool _loading = false;
  bool _startAtBoot = false;

  @override
  void initState() {
    super.initState();
    _refreshEndpoints();
    _checkStartAtBoot();
  }

  String get _startupVbsPath {
    final appdata = Platform.environment['APPDATA'] ?? '';
    return '$appdata\\Microsoft\\Windows\\Start Menu\\Programs\\Startup\\ViPER4Windows.vbs';
  }

  Future<void> _checkStartAtBoot() async {
    setState(() {
      _startAtBoot = File(_startupVbsPath).existsSync();
    });
  }

  Future<void> _setStartAtBoot(bool enabled) async {
    if (enabled) {
      final exe = Platform.resolvedExecutable;
      File(_startupVbsPath).writeAsStringSync(
        'WScript.Sleep 15000\r\n'
        'Set ws = CreateObject("WScript.Shell")\r\n'
        'ws.CurrentDirectory = "${File(exe).parent.path}"\r\n'
        'ws.Run """$exe"" --autostart", 0, False\r\n',
      );
    } else {
      try {
        File(_startupVbsPath).deleteSync();
      } catch (_) {}
    }
    setState(() => _startAtBoot = enabled);
  }

  Future<void> _refreshEndpoints() async {
    setState(() => _loading = true);
    try {
      _endpoints = await _registration.listRenderEndpoints();
    } catch (e) {
      _log.error('Endpoint refresh failed: $e');
      _endpoints = [];
    }
    setState(() => _loading = false);
  }

  Future<void> _runRegistrationAction(
    Future<bool> Function() action,
    String successMessage,
    String failureMessage,
  ) async {
    setState(() => _loading = true);
    try {
      final ok = await action();
      await _refreshEndpoints();
      if (mounted) {
        displayInfoBar(
          context,
          builder: (ctx, close) {
            return InfoBar(
              title: Text(ok ? successMessage : failureMessage),
              severity: ok ? InfoBarSeverity.success : InfoBarSeverity.error,
              action: IconButton(
                icon: const Icon(FluentIcons.clear),
                onPressed: close,
              ),
            );
          },
        );
      }
    } catch (e) {
      _log.error('Registration action failed: $e');
      if (mounted) {
        displayInfoBar(
          context,
          builder: (ctx, close) {
            return InfoBar(
              title: Text(S.of(context)!.errorGeneric(e.toString())),
              severity: InfoBarSeverity.error,
              action: IconButton(
                icon: const Icon(FluentIcons.clear),
                onPressed: close,
              ),
            );
          },
        );
      }
    }
    setState(() => _loading = false);
  }

  Future<void> _registerAll() {
    final l = S.of(context)!;
    return _runRegistrationAction(
      _registration.registerOnAllEndpoints,
      l.registerAllSuccess,
      l.registrationFailed,
    );
  }

  Future<void> _registerSingle(String endpointId) {
    final l = S.of(context)!;
    return _runRegistrationAction(
      () => _registration.registerOnEndpoint(endpointId),
      l.registerSingleSuccess,
      l.registrationFailed,
    );
  }

  Future<void> _unregisterSingle(String endpointId) {
    final l = S.of(context)!;
    return _runRegistrationAction(
      () => _registration.unregisterEndpoint(endpointId),
      l.unregisterSuccess,
      l.unregistrationFailed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ViperState>();
    final l = S.of(context)!;

    return ScaffoldPage.scrollable(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          l.pageSettings,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 16),
        _buildLanguageCard(l),
        const SizedBox(height: 12),
        _buildStatusCard(state, l),
        const SizedBox(height: 12),
        _buildEndpointsCard(l),
        const SizedBox(height: 12),
        _buildInfoCard(l, state),
        const SizedBox(height: 12),
        _buildStartAtBootCard(l),
      ],
    );
  }

  Widget _buildLanguageCard(S l) {
    final locale = Localizations.localeOf(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Text(
            l.language,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.enabledText,
            ),
          ),
          const Spacer(),
          DropDownButton(
            leading: const Icon(FluentIcons.locale_language, size: 14),
            title: Text(l.languageName),
            items: [
              for (final languageLocale in S.supportedLocales.where(
                (candidate) => candidate != const Locale('zh'),
              ))
                MenuFlyoutItem(
                  text: Text(lookupS(languageLocale).languageName),
                  selected: locale == languageLocale ||
                      locale == const Locale('zh') &&
                          languageLocale == const Locale('zh', 'TW'),
                  onPressed: () => widget.onLocaleChanged(languageLocale),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard(ViperState state, S l) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.apoStatus,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 12),
          _statusRow(
            l.driver,
            state.apoConnected ? l.installed : l.notFound,
            dotColor: state.apoConnected
                ? const Color(0xFF00E676)
                : const Color(0xFFFF5252),
          ),
          const Divider(),
          _statusRow(
            l.streaming,
            state.apoProcessing ? l.active : l.inactive,
            dotColor: state.apoProcessing
                ? const Color(0xFF00E676)
                : const Color(0xFFFFD740),
          ),
          const Divider(),
          _statusRow(
            l.samplingRate,
            state.apoSampleRate > 0 ? '${state.apoSampleRate} Hz' : l.unknown,
          ),
          const Divider(),
          _statusRow(
            l.masterEnable,
            state.masterEnabled ? l.on : l.off,
            dotColor: state.masterEnabled
                ? const Color(0xFF00E676)
                : AppColors.disabledText,
          ),
          const Divider(),
          _statusRow(
            l.fxMode,
            state.isCurrentDeviceHeadphone ? l.headphone : l.speaker,
          ),
        ],
      ),
    );
  }

  Widget _buildEndpointsCard(S l) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                l.audioEndpoints,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.accent,
                ),
              ),
              const Spacer(),
              if (_loading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: ProgressRing(strokeWidth: 2),
                )
              else ...[
                IconButton(
                  icon: const Icon(FluentIcons.refresh, size: 14),
                  onPressed: _refreshEndpoints,
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _registerAll,
                  child: Text(l.registerAll),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (_endpoints.isEmpty && !_loading)
            Text(
              l.noEndpointsFound,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.disabledText,
              ),
            ),
          ..._endpoints.map(
            (ep) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: ep.registered
                          ? const Color(0xFF00E676)
                          : const Color(0xFFFF5252),
                      boxShadow: [
                        BoxShadow(
                          color:
                              (ep.registered
                                      ? const Color(0xFF00E676)
                                      : const Color(0xFFFF5252))
                                  .withValues(alpha: 0.5),
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ep.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.enabledText,
                          ),
                        ),
                        Text(
                          ep.registered ? l.viperRegistered : l.notRegistered,
                          style: TextStyle(
                            fontSize: 11,
                            color: ep.registered
                                ? const Color(0xFF00E676)
                                : AppColors.disabledText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Button(
                    onPressed: _loading
                        ? null
                        : () => ep.registered
                              ? _unregisterSingle(ep.id)
                              : _registerSingle(ep.id),
                    child: Text(ep.registered ? l.unregister : l.register),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(S l, ViperState state) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.driverInformation,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 12),
          _infoRow(
            l.version,
            state.apoVersion.isEmpty ? '-' : state.apoVersion,
          ),
          const Divider(),
          _infoRow(l.architecture, state.apoArch.isEmpty ? '-' : state.apoArch),
          const Divider(),
          _infoRow(l.apoType, l.mfxComponent),
          const Divider(),
          _infoRow(l.ipc, l.sharedMemory),
        ],
      ),
    );
  }

  Widget _buildStartAtBootCard(S l) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Text(
            l.startAtBoot,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.enabledText,
            ),
          ),
          const Spacer(),
          ToggleSwitch(
            checked: _startAtBoot,
            onChanged: (v) => _setStartAtBoot(v),
          ),
        ],
      ),
    );
  }

  Widget _statusRow(String label, String value, {Color? dotColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.subtitleText,
              ),
            ),
          ),
          const Spacer(),
          if (dotColor != null) ...[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
                boxShadow: [
                  BoxShadow(
                    color: dotColor.withValues(alpha: 0.5),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.enabledText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.subtitleText,
              ),
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.enabledText,
            ),
          ),
        ],
      ),
    );
  }
}
