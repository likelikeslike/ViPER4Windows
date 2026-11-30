import 'package:viper4windows/models/viper_units.dart';

class ParamRange {
  final num min;
  final num max;
  const ParamRange(this.min, this.max);
}

class ParamRanges {
  static final Map<String, ParamRange> ranges = {
    'masterLimiter.threshold': ParamRange(0.3, 1.0),
    'masterLimiter.outputVolume': ParamRange(0.01, 2.0),
    'masterLimiter.channelPan': ParamRange(-1.0, 1.0),
    'playbackGainControl.strength': ParamRange(0.5, 3.0),
    'playbackGainControl.maxGain': ParamRange(1.0, 10.0),
    'playbackGainControl.outputThreshold': ParamRange(0.3, 1.0),
    'lufs.target': ParamRange(-24.0, -8.0),
    'lufs.maxGain': ParamRange(0.0, 12.0),
    'lufs.speed': ParamRange(0, 2),
    'fetCompressor.threshold': ParamRange(compressorDbToRaw(-48.0), 0.0),
    'fetCompressor.ratio': ParamRange(-2.0, 0.0),
    'fetCompressor.knee': ParamRange(0.0, compressorDbToRaw(12.0)),
    'fetCompressor.kneeMulti': ParamRange(0.0, 4.0),
    'fetCompressor.gain': ParamRange(0.0, compressorDbToRaw(24.0)),
    'fetCompressor.attack': ParamRange(0.001, 0.1),
    'fetCompressor.maxAttack': ParamRange(0.001, 0.1),
    'fetCompressor.release': ParamRange(0.005, 0.5),
    'fetCompressor.maxRelease': ParamRange(0.005, 0.5),
    'fetCompressor.crest': ParamRange(0.005, 0.3),
    'fetCompressor.adapt': ParamRange(1.0, 16.0),
    'multibandCompressor.crossovers': ParamRange(30, 16000),
    'multibandCompressor.thresholds': ParamRange(compressorDbToRaw(-48.0), 0.0),
    'multibandCompressor.ratios': ParamRange(-2.0, 0.0),
    'multibandCompressor.gains': ParamRange(0.0, compressorDbToRaw(24.0)),
    'multibandCompressor.knees': ParamRange(0.0, compressorDbToRaw(12.0)),
    'multibandCompressor.kneeMultis': ParamRange(0.0, 4.0),
    'multibandCompressor.attacks': ParamRange(0.001, 0.1),
    'multibandCompressor.maxAttacks': ParamRange(0.001, 0.1),
    'multibandCompressor.releases': ParamRange(0.005, 0.5),
    'multibandCompressor.maxReleases': ParamRange(0.005, 0.5),
    'multibandCompressor.crests': ParamRange(0.005, 0.3),
    'multibandCompressor.adapts': ParamRange(1.0, 16.0),
    'spectrumExtension.strength': ParamRange(2200, 8200),
    'spectrumExtension.exciter': ParamRange(0.0, 6.0),
    'equalizer.bands': ParamRange(-12.0, 12.0),
    'dynamicEq.freqs': ParamRange(20, 20000),
    'dynamicEq.qs': ParamRange(0.5, 8.0),
    'dynamicEq.gains': ParamRange(-12.0, 12.0),
    'dynamicEq.thresholds': ParamRange(-80.0, 0.0),
    'dynamicEq.attacks': ParamRange(1.0, 100.0),
    'dynamicEq.releases': ParamRange(10.0, 500.0),
    'convolver.crossChannel': ParamRange(0.0, 1.0),
    'fieldSurround.widening': ParamRange(0.0, 8.0),
    'fieldSurround.midImage': ParamRange(1.0, 2.0),
    'fieldSurround.depth': ParamRange(200, 950),
    'diffSurround.delay': ParamRange(1.0, 20.0),
    'diffSurround.wetDryMix': ParamRange(0.0, 1.0),
    'diffSurround.lpCutoff': ParamRange(0, 20000),
    'stereoImager.lowWidth': ParamRange(0.0, 2.0),
    'stereoImager.midWidth': ParamRange(0.0, 2.0),
    'stereoImager.highWidth': ParamRange(0.0, 2.0),
    'stereoImager.lowCrossover': ParamRange(80, 400),
    'stereoImager.highCrossover': ParamRange(2000, 8000),
    'headphoneSurround.quality': ParamRange(0, 4),
    'reverb.roomSize': ParamRange(0.0, 1.0),
    'reverb.width': ParamRange(0.0, 1.0),
    'reverb.damp': ParamRange(0.0, 1.0),
    'reverb.wet': ParamRange(0.0, 1.0),
    'reverb.dry': ParamRange(0.0, 1.0),
    'dynamicSystem.strength': ParamRange(0.0, 1.0),
    'dynamicSystem.xLow': ParamRange(0, 2400),
    'dynamicSystem.xHigh': ParamRange(0, 12000),
    'dynamicSystem.yLow': ParamRange(0, 200),
    'dynamicSystem.yHigh': ParamRange(0, 300),
    'dynamicSystem.sideGainLow': ParamRange(0.0, 1.0),
    'dynamicSystem.sideGainHigh': ParamRange(0.0, 1.0),
    'psychoacousticBass.cutoff': ParamRange(60, 150),
    'psychoacousticBass.intensity': ParamRange(0.0, 1.0),
    'psychoacousticBass.harmonicOrder': ParamRange(2, 5),
    'psychoacousticBass.originalLevel': ParamRange(0.0, 1.0),
    'bass.frequency': ParamRange(15, 150),
    'bass.gain': ParamRange(0.5, 10.0),
    'bassMono.frequency': ParamRange(15, 150),
    'bassMono.gain': ParamRange(0.5, 10.0),
    'clarity.gain': ParamRange(0.0, 4.5),
    'tubeSimulator.model': ParamRange(0, 2),
    'tubeSimulator.drive': ParamRange(0.0, 1.0),
    'tubeSimulator.mix': ParamRange(0.0, 1.0),
  };

  static int clampInt(String group, String field, int value) {
    final r = ranges['$group.$field'];
    if (r == null) return value;
    return value.clamp(r.min.toInt(), r.max.toInt());
  }

  static List<int> clampIntList(String group, String field, List<int> values) {
    final r = ranges['$group.$field'];
    if (r == null) return values;
    final lo = r.min.toInt();
    final hi = r.max.toInt();
    return values.map((v) => v.clamp(lo, hi)).toList();
  }

  static double clampDouble(String group, String field, double value) {
    final r = ranges['$group.$field'];
    if (r == null) return value;
    return value.clamp(r.min.toDouble(), r.max.toDouble()).toDouble();
  }

  static List<double> clampDoubleList(
    String group,
    String field,
    List<double> values,
  ) {
    final r = ranges['$group.$field'];
    if (r == null) return values;
    final lo = r.min.toDouble();
    final hi = r.max.toDouble();
    return values.map((v) => v.clamp(lo, hi)).toList();
  }
}
