import 'package:fluent_ui/fluent_ui.dart';
import 'package:provider/provider.dart';
import 'package:viper4windows/l10n/app_localizations.dart';
import 'package:viper4windows/models/viper_state.dart';
import 'package:viper4windows/theme/app_colors.dart';
import 'package:viper4windows/widgets/effect_card.dart';
import 'package:viper4windows/widgets/labeled_slider.dart';

class TonePage extends StatelessWidget {
  const TonePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ViperState>();
    final l = S.of(context)!;

    return ScaffoldPage.scrollable(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          l.pageTone,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 16),
        _buildViperBass(state, l),
        _buildViperBassMono(state, l),
        _buildPsychoBass(state, l),
        _buildViperClarity(state, l),
        _buildSpectrumExtension(state, l),
        _buildTubeSimulator(state, l),
        _buildAnalogX(state, l),
      ],
    );
  }

  Widget _buildViperBass(ViperState state, S l) {
    final isSubwoofer = state.active.bass.mode == 2;
    return EffectCard(
      title: l.viperBass,
      masterEnabled: state.masterEnabled,
      enabled: state.active.bass.enable,
      onToggle: (v) => state.update((s) => s.bass.enable = v),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  l.mode,
                  style: TextStyle(fontSize: 12, color: AppColors.subtitleText),
                ),
              ),
              Expanded(
                child: ComboBox<int>(
                  value: state.active.bass.mode,
                  items: [
                    ComboBoxItem(value: 0, child: Text(l.bassNatural)),
                    ComboBoxItem(value: 1, child: Text(l.bassPureBass)),
                    ComboBoxItem(value: 2, child: Text(l.bassSubwoofer)),
                  ],
                  onChanged: (v) {
                    if (v != null) state.update((s) => s.bass.mode = v);
                  },
                  isExpanded: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!isSubwoofer)
            LabeledSlider(
              label: l.frequency,
              value: state.active.bass.frequency.toDouble(),
              min: 15,
              max: 150,
              divisions: 135,
              valueFormatter: (v) => '${v.round()}Hz',
              unit: 'Hz',
              onChanged: (v) =>
                  state.update((s) => s.bass.frequency = v.round()),
            ),
          LabeledSlider(
            label: l.gain,
            value: state.active.bass.gain,
            min: 0.5,
            max: 10.0,
            valueFormatter: (v) => '${v.toStringAsFixed(1)}x',
            unit: 'x',
            decimals: 1,
            onChanged: (v) => state.update((s) => s.bass.gain = v),
          ),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  l.antiPop,
                  style: TextStyle(fontSize: 12, color: AppColors.subtitleText),
                ),
              ),
              ToggleSwitch(
                checked: state.active.bass.antiPop,
                onChanged: state.masterEnabled
                    ? (v) => state.update((s) => s.bass.antiPop = v)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildViperBassMono(ViperState state, S l) {
    final isSubwoofer = state.active.bassMono.mode == 2;
    return EffectCard(
      title: l.viperBassMono,
      masterEnabled: state.masterEnabled,
      enabled: state.active.bassMono.enable,
      onToggle: (v) => state.update((s) => s.bassMono.enable = v),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  l.mode,
                  style: TextStyle(fontSize: 12, color: AppColors.subtitleText),
                ),
              ),
              Expanded(
                child: ComboBox<int>(
                  value: state.active.bassMono.mode,
                  items: [
                    ComboBoxItem(value: 0, child: Text(l.bassNatural)),
                    ComboBoxItem(value: 1, child: Text(l.bassPureBass)),
                    ComboBoxItem(value: 2, child: Text(l.bassSubwoofer)),
                  ],
                  onChanged: (v) {
                    if (v != null) state.update((s) => s.bassMono.mode = v);
                  },
                  isExpanded: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!isSubwoofer)
            LabeledSlider(
              label: l.frequency,
              value: state.active.bassMono.frequency.toDouble(),
              min: 15,
              max: 150,
              divisions: 135,
              valueFormatter: (v) => '${v.round()}Hz',
              unit: 'Hz',
              onChanged: (v) =>
                  state.update((s) => s.bassMono.frequency = v.round()),
            ),
          LabeledSlider(
            label: l.gain,
            value: state.active.bassMono.gain,
            min: 0.5,
            max: 10.0,
            valueFormatter: (v) => '${v.toStringAsFixed(1)}x',
            unit: 'x',
            decimals: 1,
            onChanged: (v) => state.update((s) => s.bassMono.gain = v),
          ),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  l.antiPop,
                  style: TextStyle(fontSize: 12, color: AppColors.subtitleText),
                ),
              ),
              ToggleSwitch(
                checked: state.active.bassMono.antiPop,
                onChanged: state.masterEnabled
                    ? (v) => state.update((s) => s.bassMono.antiPop = v)
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPsychoBass(ViperState state, S l) {
    return EffectCard(
      title: l.psychoBass,
      masterEnabled: state.masterEnabled,
      enabled: state.active.psychoacousticBass.enable,
      onToggle: (v) => state.update((s) => s.psychoacousticBass.enable = v),
      child: Column(
        children: [
          const SizedBox(height: 8),
          LabeledSlider(
            label: l.cutoff,
            value: state.active.psychoacousticBass.cutoff.toDouble(),
            min: 60,
            max: 150,
            valueFormatter: (v) => '${v.round()} Hz',
            unit: 'Hz',
            onChanged: (v) =>
                state.update((s) => s.psychoacousticBass.cutoff = v.round()),
          ),
          LabeledSlider(
            label: l.intensity,
            value: state.active.psychoacousticBass.intensity,
            min: 0.0,
            max: 1.0,
            divisions: 100,
            valueFormatter: (v) => '${(v * 100).round()}%',
            toDisplay: (v) => v * 100,
            fromDisplay: (v) => v / 100,
            unit: '%',
            onChanged: (v) =>
                state.update((s) => s.psychoacousticBass.intensity = v),
          ),
          LabeledSlider(
            label: l.harmonicOrder,
            value: state.active.psychoacousticBass.harmonicOrder.toDouble(),
            min: 2,
            max: 5,
            divisions: 3,
            onChanged: (v) => state.update(
              (s) => s.psychoacousticBass.harmonicOrder = v.round(),
            ),
          ),
          LabeledSlider(
            label: l.originalLevel,
            value: state.active.psychoacousticBass.originalLevel,
            min: 0.0,
            max: 1.0,
            divisions: 100,
            valueFormatter: (v) => '${(v * 100).round()}%',
            toDisplay: (v) => v * 100,
            fromDisplay: (v) => v / 100,
            unit: '%',
            onChanged: (v) =>
                state.update((s) => s.psychoacousticBass.originalLevel = v),
          ),
        ],
      ),
    );
  }

  Widget _buildViperClarity(ViperState state, S l) {
    return EffectCard(
      title: l.viperClarity,
      masterEnabled: state.masterEnabled,
      enabled: state.active.clarity.enable,
      onToggle: (v) => state.update((s) => s.clarity.enable = v),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  l.mode,
                  style: TextStyle(fontSize: 12, color: AppColors.subtitleText),
                ),
              ),
              Expanded(
                child: ComboBox<int>(
                  value: state.active.clarity.mode,
                  items: [
                    ComboBoxItem(value: 0, child: Text(l.clarityNatural)),
                    ComboBoxItem(value: 1, child: Text(l.clarityOZone)),
                    ComboBoxItem(value: 2, child: Text(l.clarityXHiFi)),
                  ],
                  onChanged: (v) {
                    if (v != null) state.update((s) => s.clarity.mode = v);
                  },
                  isExpanded: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LabeledSlider(
            label: l.gain,
            value: state.active.clarity.gain,
            min: 0.0,
            max: 4.5,
            valueFormatter: (v) => '${v.toStringAsFixed(1)}x',
            unit: 'x',
            decimals: 1,
            onChanged: (v) => state.update((s) => s.clarity.gain = v),
          ),
        ],
      ),
    );
  }

  Widget _buildSpectrumExtension(ViperState state, S l) {
    return EffectCard(
      title: l.spectrumExtension,
      masterEnabled: state.masterEnabled,
      enabled: state.active.spectrumExtension.enable,
      onToggle: (v) => state.update((s) => s.spectrumExtension.enable = v),
      child: Column(
        children: [
          const SizedBox(height: 8),
          LabeledSlider(
            label: l.strength,
            value: state.active.spectrumExtension.strength.toDouble(),
            min: 2200,
            max: 8200,
            divisions: 1200,
            valueFormatter: (v) => '${v.round()} Hz',
            unit: 'Hz',
            onChanged: (v) =>
                state.update((s) => s.spectrumExtension.strength = v.round()),
          ),
          LabeledSlider(
            label: l.exciter,
            value: state.active.spectrumExtension.exciter,
            min: 0.0,
            max: 6.0,
            valueFormatter: (v) => v.toStringAsFixed(2),
            decimals: 2,
            onChanged: (v) =>
                state.update((s) => s.spectrumExtension.exciter = v),
          ),
        ],
      ),
    );
  }

  Widget _buildTubeSimulator(ViperState state, S l) {
    return EffectCard(
      title: l.tubeSimulator,
      masterEnabled: state.masterEnabled,
      enabled: state.active.tubeSimulator.enable,
      onToggle: (v) => state.update((s) => s.tubeSimulator.enable = v),
      controlsAlwaysEnabled: true,
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  l.model,
                  style: TextStyle(fontSize: 12, color: AppColors.subtitleText),
                ),
              ),
              Expanded(
                child: ComboBox<int>(
                  value: state.active.tubeSimulator.model,
                  items: [
                    ComboBoxItem(value: 0, child: Text('12AX7')),
                    ComboBoxItem(value: 1, child: Text('12AU7')),
                    ComboBoxItem(value: 2, child: Text('6N1P')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      state.update((s) => s.tubeSimulator.model = v);
                    }
                  },
                  isExpanded: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LabeledSlider(
            label: l.drive,
            value: state.active.tubeSimulator.drive,
            min: 0.0,
            max: 1.0,
            valueFormatter: (v) => '${(v * 100).round()}%',
            toDisplay: (v) => v * 100,
            fromDisplay: (v) => v / 100,
            onChanged: (v) => state.update((s) => s.tubeSimulator.drive = v),
          ),
          LabeledSlider(
            label: l.wetDryMix,
            value: state.active.tubeSimulator.mix,
            min: 0.0,
            max: 1.0,
            valueFormatter: (v) => '${(v * 100).round()}%',
            toDisplay: (v) => v * 100,
            fromDisplay: (v) => v / 100,
            onChanged: (v) => state.update((s) => s.tubeSimulator.mix = v),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalogX(ViperState state, S l) {
    return EffectCard(
      title: l.analogX,
      masterEnabled: state.masterEnabled,
      enabled: state.active.analogX.enable,
      onToggle: (v) => state.update((s) => s.analogX.enable = v),
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 100,
                child: Text(
                  l.mode,
                  style: TextStyle(fontSize: 12, color: AppColors.subtitleText),
                ),
              ),
              Expanded(
                child: ComboBox<int>(
                  value: state.active.analogX.mode,
                  items: [
                    ComboBoxItem(value: 0, child: Text(l.mild)),
                    ComboBoxItem(value: 1, child: Text(l.medium)),
                    ComboBoxItem(value: 2, child: Text(l.strong)),
                  ],
                  onChanged: (v) {
                    if (v != null) state.update((s) => s.analogX.mode = v);
                  },
                  isExpanded: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
