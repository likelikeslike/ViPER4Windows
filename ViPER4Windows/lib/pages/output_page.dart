import 'package:fluent_ui/fluent_ui.dart';
import 'package:provider/provider.dart';
import 'package:viper4windows/l10n/app_localizations.dart';
import 'package:viper4windows/models/viper_units.dart';
import 'package:viper4windows/models/viper_state.dart';
import 'package:viper4windows/theme/app_colors.dart';
import 'package:viper4windows/widgets/labeled_slider.dart';

class OutputPage extends StatelessWidget {
  const OutputPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ViperState>();
    final l = S.of(context)!;

    return ScaffoldPage.scrollable(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          l.pageMasterLimiter,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 16),
        _buildOutputCard(state, l),
      ],
    );
  }

  Widget _buildOutputCard(ViperState state, S l) {
    return AnimatedOpacity(
      opacity: state.masterEnabled ? 1.0 : 0.5,
      duration: const Duration(milliseconds: 200),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LabeledSlider(
              label: l.outputGain,
              value: state.active.out.volume,
              min: 0.01,
              max: 2.0,
              enabled: state.masterEnabled,
              valueFormatter: (v) {
                final dB = v > 0 ? scaleToDb(v) : -99.9;
                return '${dB.toStringAsFixed(1)}dB';
              },
              toDisplay: (v) => v > 0 ? scaleToDb(v) : -99.9,
              fromDisplay: dbToScale,
              unit: 'dB',
              decimals: 1,
              onChanged: (v) => state.update((s) => s.out.volume = v),
            ),
            LabeledSlider(
              label: l.outputPan,
              value: state.active.out.channelPan,
              min: -1.0,
              max: 1.0,
              divisions: 200,
              enabled: state.masterEnabled,
              valueFormatter: (v) {
                final iv = (v * 100).round();
                if (iv == 0) return l.panCenter;
                return iv > 0 ? l.panRight(iv) : l.panLeft(-iv);
              },
              onChanged: (v) => state.update((s) => s.out.channelPan = v),
            ),
            LabeledSlider(
              label: l.thresholdLimit,
              value: state.active.out.limiter,
              min: 0.3,
              max: 1.0,
              enabled: state.masterEnabled,
              valueFormatter: (v) {
                final dB = v > 0 ? scaleToDb(v) : -99.9;
                return '${dB.toStringAsFixed(1)}dB';
              },
              toDisplay: (v) => v > 0 ? scaleToDb(v) : -99.9,
              fromDisplay: dbToScale,
              unit: 'dB',
              decimals: 1,
              onChanged: (v) => state.update((s) => s.out.limiter = v),
            ),
          ],
        ),
      ),
    );
  }
}
