"""Convert ViPER4Windows preset JSON files to the v2.1 raw-value format.

Run as:

    uv run python tools/convert_preset.py preset.json
    uv run python tools/convert_preset.py --out converted.json preset.json
    uv run python tools/convert_preset.py --out v2_1_dir/ v2_dir/
"""

from __future__ import annotations

import argparse
import json
import math
import sys
import time
from copy import deepcopy
from pathlib import Path
from typing import Any

MULTIBAND_COMPRESSOR_BAND_COUNT = 5
DYNAMIC_EQ_BAND_CAPACITY = 10

FORBIDDEN_KEYS = {"mode", "fxType", "isHeadphone", "fx_type"}
REQUIRED_TOP_LEVEL_KEYS = {
    "schemaVersion",
    "name",
    "createdAt",
    "masterLimiter",
    "playbackGainControl",
    "lufs",
    "fetCompressor",
    "multibandCompressor",
    "ddc",
    "spectrumExtension",
    "equalizer",
    "dynamicEq",
    "convolver",
    "fieldSurround",
    "diffSurround",
    "stereoImager",
    "headphoneSurround",
    "reverb",
    "dynamicSystem",
    "psychoacousticBass",
    "bass",
    "bassMono",
    "clarity",
    "cure",
    "tubeSimulator",
    "analogX",
    "speakerCorrection",
}

RANGES: dict[tuple[str, str], tuple[float, float]] = {
    ("masterLimiter", "threshold"): (0.3, 1.0),
    ("masterLimiter", "outputVolume"): (0.01, 2.0),
    ("masterLimiter", "channelPan"): (-1.0, 1.0),
    ("playbackGainControl", "strength"): (0.5, 3.0),
    ("playbackGainControl", "maxGain"): (1.0, 10.0),
    ("playbackGainControl", "outputThreshold"): (0.3, 1.0),
    ("lufs", "target"): (-24.0, -8.0),
    ("lufs", "maxGain"): (0.0, 12.0),
    ("lufs", "speed"): (0, 2),
    ("fetCompressor", "threshold"): (-48 * (math.log(10.0) / 20.0), 0.0),
    ("fetCompressor", "ratio"): (-2.0, 0.0),
    ("fetCompressor", "knee"): (0.0, 12 * (math.log(10.0) / 20.0)),
    ("fetCompressor", "kneeMulti"): (0.0, 4.0),
    ("fetCompressor", "gain"): (0.0, 24 * (math.log(10.0) / 20.0)),
    ("fetCompressor", "attack"): (0.001, 0.1),
    ("fetCompressor", "maxAttack"): (0.001, 0.1),
    ("fetCompressor", "release"): (0.005, 0.5),
    ("fetCompressor", "maxRelease"): (0.005, 0.5),
    ("fetCompressor", "crest"): (0.005, 0.3),
    ("fetCompressor", "adapt"): (1.0, 16.0),
    ("multibandCompressor", "crossovers"): (30, 16000),
    ("multibandCompressor", "thresholds"): (-48 * (math.log(10.0) / 20.0), 0.0),
    ("multibandCompressor", "ratios"): (-2.0, 0.0),
    ("multibandCompressor", "gains"): (0.0, 24 * (math.log(10.0) / 20.0)),
    ("multibandCompressor", "knees"): (0.0, 12 * (math.log(10.0) / 20.0)),
    ("multibandCompressor", "kneeMultis"): (0.0, 4.0),
    ("multibandCompressor", "attacks"): (0.001, 0.1),
    ("multibandCompressor", "maxAttacks"): (0.001, 0.1),
    ("multibandCompressor", "releases"): (0.005, 0.5),
    ("multibandCompressor", "maxReleases"): (0.005, 0.5),
    ("multibandCompressor", "crests"): (0.005, 0.3),
    ("multibandCompressor", "adapts"): (1.0, 16.0),
    ("spectrumExtension", "strength"): (2200, 8200),
    ("spectrumExtension", "exciter"): (0.0, 6.0),
    ("equalizer", "bands"): (-12.0, 12.0),
    ("dynamicEq", "freqs"): (20, 20000),
    ("dynamicEq", "qs"): (0.5, 8.0),
    ("dynamicEq", "gains"): (-12.0, 12.0),
    ("dynamicEq", "thresholds"): (-80.0, 0.0),
    ("dynamicEq", "attacks"): (1.0, 100.0),
    ("dynamicEq", "releases"): (10.0, 500.0),
    ("convolver", "crossChannel"): (0.0, 1.0),
    ("fieldSurround", "widening"): (0.0, 8.0),
    ("fieldSurround", "midImage"): (1.0, 2.0),
    ("fieldSurround", "depth"): (200, 950),
    ("diffSurround", "delay"): (1.0, 20.0),
    ("diffSurround", "wetDryMix"): (0.0, 1.0),
    ("diffSurround", "lpCutoff"): (0, 20000),
    ("stereoImager", "lowWidth"): (0.0, 2.0),
    ("stereoImager", "midWidth"): (0.0, 2.0),
    ("stereoImager", "highWidth"): (0.0, 2.0),
    ("stereoImager", "lowCrossover"): (80, 400),
    ("stereoImager", "highCrossover"): (2000, 8000),
    ("headphoneSurround", "quality"): (0, 4),
    ("reverb", "roomSize"): (0.0, 1.0),
    ("reverb", "width"): (0.0, 1.0),
    ("reverb", "damp"): (0.0, 1.0),
    ("reverb", "wet"): (0.0, 1.0),
    ("reverb", "dry"): (0.0, 1.0),
    ("dynamicSystem", "strength"): (0.0, 1.0),
    ("dynamicSystem", "xLow"): (0, 2400),
    ("dynamicSystem", "xHigh"): (0, 12000),
    ("dynamicSystem", "yLow"): (0, 200),
    ("dynamicSystem", "yHigh"): (0, 300),
    ("dynamicSystem", "sideGainLow"): (0.0, 1.0),
    ("dynamicSystem", "sideGainHigh"): (0.0, 1.0),
    ("psychoacousticBass", "cutoff"): (60, 150),
    ("psychoacousticBass", "intensity"): (0.0, 1.0),
    ("psychoacousticBass", "harmonicOrder"): (2, 5),
    ("psychoacousticBass", "originalLevel"): (0.0, 1.0),
    ("bass", "frequency"): (15, 150),
    ("bass", "gain"): (0.5, 10.0),
    ("bassMono", "frequency"): (15, 150),
    ("bassMono", "gain"): (0.5, 10.0),
    ("clarity", "gain"): (0.0, 4.5),
}

LOG_GAIN_PER_DB = math.log(10.0) / 20.0
V21_SCHEMA_VERSION = 2.1


def _clamp_value(value: Any, lo: float, hi: float) -> Any:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return value
    return max(lo, min(hi, value))


def _clamp_ranges(v2: dict[str, Any]) -> dict[str, Any]:
    for (group, field), (lo, hi) in RANGES.items():
        grp = v2.get(group)
        if not isinstance(grp, dict) or field not in grp:
            continue
        val = grp[field]
        if isinstance(val, list):
            grp[field] = [_clamp_value(x, lo, hi) for x in val]
        else:
            grp[field] = _clamp_value(val, lo, hi)
    return v2


def _number(value: Any, default: float = 0.0) -> float:
    if isinstance(value, bool):
        return default
    try:
        return float(value)
    except (TypeError, ValueError):
        return default


def _convert_field(
    data: dict[str, Any],
    group: str,
    field: str,
    convert: Any,
) -> None:
    grp = data.get(group)
    if not isinstance(grp, dict) or field not in grp:
        return
    grp[field] = convert(grp[field])


def _convert_list_field(
    data: dict[str, Any],
    group: str,
    field: str,
    convert: Any,
) -> None:
    grp = data.get(group)
    if not isinstance(grp, dict) or not isinstance(grp.get(field), list):
        return
    grp[field] = [convert(x) for x in grp[field]]


def _percent_to_scale(value: Any) -> float:
    return _number(value) / 100.0


def _tenths_to_float(value: Any) -> float:
    return _number(value) / 10.0


def _db_to_compressor_raw(value: Any) -> float:
    return _number(value) * LOG_GAIN_PER_DB


def _ratio_to_raw(value: Any) -> float:
    return -_number(value) / 100.0


def _knee_multi_to_raw(value: Any) -> float:
    return _number(value) / 25.0


def _ms_to_seconds(value: Any) -> float:
    return _number(value) / 1000.0


def _adapt_to_seconds(value: Any) -> float:
    return math.pow(4.0, _number(value) / 100.0)


def _bass_frequency_to_raw(value: Any) -> int:
    return int(_number(value) + 15)


def _field_surround_mid_image_to_raw(value: Any) -> float:
    return 1.0 + _number(value) / 10.0


def _field_surround_depth_to_raw(value: Any) -> int:
    return int(_number(value) * 75.0 + 200.0)


def _spectrum_exciter_to_raw(value: Any) -> float:
    return _number(value) * 0.056


def convert_v2_to_v21(v2: dict[str, Any]) -> dict[str, Any]:
    v21 = deepcopy(v2)
    v21["schemaVersion"] = V21_SCHEMA_VERSION

    for field in ("threshold", "outputVolume"):
        _convert_field(v21, "masterLimiter", field, _percent_to_scale)
    _convert_field(v21, "masterLimiter", "channelPan", _percent_to_scale)

    for field in ("strength", "maxGain", "outputThreshold"):
        _convert_field(v21, "playbackGainControl", field, _percent_to_scale)

    _convert_field(v21, "lufs", "target", lambda v: -_tenths_to_float(v))
    _convert_field(v21, "lufs", "maxGain", _tenths_to_float)

    for field in ("threshold", "knee", "gain"):
        _convert_field(v21, "fetCompressor", field, _db_to_compressor_raw)
    _convert_field(v21, "fetCompressor", "ratio", _ratio_to_raw)
    _convert_field(v21, "fetCompressor", "kneeMulti", _knee_multi_to_raw)
    for field in ("attack", "maxAttack", "release", "maxRelease", "crest"):
        _convert_field(v21, "fetCompressor", field, _ms_to_seconds)
    _convert_field(v21, "fetCompressor", "adapt", _adapt_to_seconds)

    for field in ("thresholds", "gains", "knees"):
        _convert_list_field(v21, "multibandCompressor", field, _db_to_compressor_raw)
    _convert_list_field(v21, "multibandCompressor", "ratios", _ratio_to_raw)
    _convert_list_field(v21, "multibandCompressor", "kneeMultis", _knee_multi_to_raw)
    for field in ("attacks", "maxAttacks", "releases", "maxReleases", "crests"):
        _convert_list_field(v21, "multibandCompressor", field, _ms_to_seconds)
    _convert_list_field(v21, "multibandCompressor", "adapts", _adapt_to_seconds)

    _convert_field(v21, "spectrumExtension", "exciter", _spectrum_exciter_to_raw)

    _convert_list_field(v21, "dynamicEq", "qs", _percent_to_scale)
    for field in ("gains", "thresholds"):
        _convert_list_field(v21, "dynamicEq", field, _tenths_to_float)
    dynamic_eq = v21.get("dynamicEq")
    if isinstance(dynamic_eq, dict):
        band_count = dynamic_eq.get("bandCount")
        if isinstance(band_count, int) and 1 <= band_count <= DYNAMIC_EQ_BAND_CAPACITY:
            for field in (
                "freqs",
                "qs",
                "gains",
                "thresholds",
                "attacks",
                "releases",
                "filterTypes",
            ):
                if isinstance(dynamic_eq.get(field), list):
                    dynamic_eq[field] = dynamic_eq[field][:band_count]

    _convert_field(v21, "convolver", "crossChannel", _percent_to_scale)
    _convert_field(v21, "fieldSurround", "midImage", _field_surround_mid_image_to_raw)
    _convert_field(v21, "fieldSurround", "depth", _field_surround_depth_to_raw)

    _convert_field(v21, "diffSurround", "wetDryMix", _percent_to_scale)

    for field in ("lowWidth", "midWidth", "highWidth"):
        _convert_field(v21, "stereoImager", field, _percent_to_scale)

    for field in ("roomSize", "width", "damp"):
        _convert_field(v21, "reverb", field, _tenths_to_float)
    for field in ("wet", "dry"):
        _convert_field(v21, "reverb", field, _percent_to_scale)

    _convert_field(v21, "dynamicSystem", "strength", _percent_to_scale)
    for field in ("sideGainLow", "sideGainHigh"):
        _convert_field(v21, "dynamicSystem", field, _percent_to_scale)

    for field in ("intensity", "originalLevel"):
        _convert_field(v21, "psychoacousticBass", field, _percent_to_scale)

    _convert_field(v21, "bass", "frequency", _bass_frequency_to_raw)
    _convert_field(v21, "bass", "gain", _percent_to_scale)
    _convert_field(v21, "bassMono", "frequency", _bass_frequency_to_raw)
    _convert_field(v21, "bassMono", "gain", _percent_to_scale)
    _convert_field(v21, "clarity", "gain", _percent_to_scale)

    return _clamp_ranges(v21)


def convert_to_v21(source: dict[str, Any]) -> dict[str, Any]:
    schema_version = source.get("schemaVersion")
    if schema_version == V21_SCHEMA_VERSION:
        return _clamp_ranges(deepcopy(source))
    if schema_version == 2:
        return convert_v2_to_v21(source)
    if schema_version is not None:
        raise ValueError(f"unsupported schemaVersion: {schema_version!r}")
    return convert_v2_to_v21(convert_v1_to_v2(source))


def _convert_master_limiter(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "threshold": int(v1.get("limiter", 100)),
        "outputVolume": int(v1.get("outputVolume", 100)),
        "channelPan": int(v1.get("channelPan", 0)),
    }


def _convert_playback_gain_control(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("playbackGainEnabled", False)),
        "strength": int(v1.get("playbackGainStrength", 50)),
        "maxGain": int(v1.get("playbackGainMaxGain", 100)),
        "outputThreshold": int(v1.get("playbackGainOutputThreshold", 100)),
    }


def _convert_lufs(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("lufsEnabled", False)),
        "target": int(v1.get("lufsTarget", 140)),
        "maxGain": int(v1.get("lufsMaxGain", 60)),
        "speed": int(v1.get("lufsSpeed", 1)),
    }


def _convert_fet_compressor(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("fetCompressorEnabled", False)),
        "threshold": int(v1.get("fetCompressorThreshold", -18)),
        "ratio": int(v1.get("fetCompressorRatio", 100)),
        "kneeAuto": bool(v1.get("fetCompressorAutoKnee", True)),
        "knee": int(v1.get("fetCompressorKnee", 0)),
        "kneeMulti": int(v1.get("fetCompressorKneeMulti", 0)),
        "gainAuto": bool(v1.get("fetCompressorAutoGain", True)),
        "gain": int(v1.get("fetCompressorGain", 0)),
        "attackAuto": bool(v1.get("fetCompressorAutoAttack", True)),
        "attack": int(v1.get("fetCompressorAttack", 1)),
        "maxAttack": int(v1.get("fetCompressorMaxAttack", 44)),
        "releaseAuto": bool(v1.get("fetCompressorAutoRelease", True)),
        "release": int(v1.get("fetCompressorRelease", 100)),
        "maxRelease": int(v1.get("fetCompressorMaxRelease", 200)),
        "crest": int(v1.get("fetCompressorCrest", 100)),
        "adapt": int(v1.get("fetCompressorAdapt", 50)),
        "noClip": bool(v1.get("fetCompressorNoClip", True)),
    }


def _ints_n(values: Any, n: int, default: int) -> list[int]:
    if not isinstance(values, list):
        return [default] * n
    out: list[int] = []
    for i in range(n):
        if i < len(values):
            try:
                out.append(int(values[i]))
            except (TypeError, ValueError):
                out.append(default)
        else:
            out.append(default)
    return out


def _bools_n(values: Any, n: int, default: bool) -> list[bool]:
    if not isinstance(values, list):
        return [default] * n
    return [bool(values[i]) if i < len(values) else default for i in range(n)]


def _convert_multiband_compressor(v1: dict[str, Any]) -> dict[str, Any]:
    n = MULTIBAND_COMPRESSOR_BAND_COUNT
    return {
        "enable": bool(v1.get("mbcEnabled", False)),
        "bandEnables": _bools_n(v1.get("mbcBandEnables"), n, True),
        # v1 ships exactly N-1 crossovers (lower edges between bands).
        "crossovers": _ints_n(
            v1.get("mbcCrossovers", [120, 500, 4000, 8000]), n - 1, 0
        ),
        "thresholds": _ints_n(v1.get("mbcThresholds"), n, -18),
        "ratios": _ints_n(v1.get("mbcRatios"), n, 50),
        "gains": _ints_n(v1.get("mbcGains"), n, 0),
        "knees": _ints_n(v1.get("mbcKnees"), n, 0),
        "kneeMultis": _ints_n(v1.get("mbcKneeMultis"), n, 0),
        "attacks": _ints_n(v1.get("mbcAttacks"), n, 1),
        "maxAttacks": _ints_n(v1.get("mbcMaxAttacks"), n, 44),
        "releases": _ints_n(v1.get("mbcReleases"), n, 100),
        "maxReleases": _ints_n(v1.get("mbcMaxReleases"), n, 200),
        "crests": _ints_n(v1.get("mbcCrests"), n, 100),
        "adapts": _ints_n(v1.get("mbcAdapts"), n, 50),
        "kneeAutos": _bools_n(v1.get("mbcAutoKnees"), n, True),
        "gainAutos": _bools_n(v1.get("mbcAutoGains"), n, True),
        "attackAutos": _bools_n(v1.get("mbcAutoAttacks"), n, True),
        "releaseAutos": _bools_n(v1.get("mbcAutoReleases"), n, True),
        "noClips": _bools_n(v1.get("mbcNoClips"), n, True),
    }


def _convert_ddc(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("ddcEnabled", False)),
        "device": str(v1.get("ddcFilePath", "")),
    }


def _convert_spectrum_extension(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("spectrumExtensionEnabled", False)),
        "strength": int(v1.get("spectrumExtensionBark", 7600)),
        "exciter": int(v1.get("spectrumExtensionExciter", 0)),
    }


def _convert_equalizer(v1: dict[str, Any]) -> dict[str, Any]:
    band_count = int(v1.get("equalizerBandCount", 10))
    raw_bands = v1.get("equalizerBands")
    if isinstance(raw_bands, list):
        bands = [float(b) for b in raw_bands]
    else:
        bands = [0.0] * band_count
    return {
        "enable": bool(v1.get("equalizerEnabled", False)),
        "bandCount": band_count,
        "bands": bands,
        "presetId": None,
    }


def _convert_dynamic_eq(v1: dict[str, Any]) -> dict[str, Any]:
    n = max(0, min(int(v1.get("dynEqBandCount", 3)), DYNAMIC_EQ_BAND_CAPACITY))
    return {
        "enable": bool(v1.get("dynEqEnabled", False)),
        "bandCount": int(v1.get("dynEqBandCount", 3)),
        "freqs": _ints_n(v1.get("dynEqFreqs"), n, 60),
        "qs": _ints_n(v1.get("dynEqQs"), n, 100),
        "gains": _ints_n(v1.get("dynEqGains"), n, 0),
        "thresholds": _ints_n(v1.get("dynEqThresholds"), n, -200),
        "attacks": _ints_n(v1.get("dynEqAttacks"), n, 10),
        "releases": _ints_n(v1.get("dynEqReleases"), n, 100),
        "filterTypes": _ints_n(v1.get("dynEqFilterTypes"), n, 0),
    }


def _convert_convolver(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("convolutionEnabled", False)),
        "kernelFile": str(v1.get("convolutionKernelPath", "")),
        "crossChannel": int(v1.get("convolutionCrossChannel", 0)),
    }


def _convert_field_surround(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("fieldSurroundEnabled", False)),
        "widening": int(v1.get("fieldSurroundWidening", 0)),
        "midImage": int(v1.get("fieldSurroundMidImage", 5)),
        "depth": int(v1.get("fieldSurroundDepth", 0)),
    }


def _convert_diff_surround(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("diffSurroundEnabled", False)),
        "delay": int(v1.get("diffSurroundDelay", 5)),
        "reverse": bool(v1.get("diffSurroundReverse", False)),
        "wetDryMix": int(v1.get("diffSurroundWetDryMix", 100)),
        "lpCutoff": int(v1.get("diffSurroundLpCutoff", 0)),
    }


def _convert_stereo_imager(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("stereoImagerEnabled", False)),
        "lowWidth": int(v1.get("stereoImagerLowWidth", 100)),
        "midWidth": int(v1.get("stereoImagerMidWidth", 100)),
        "highWidth": int(v1.get("stereoImagerHighWidth", 100)),
        "lowCrossover": int(v1.get("stereoImagerLowCrossover", 200)),
        "highCrossover": int(v1.get("stereoImagerHighCrossover", 4000)),
    }


def _convert_headphone_surround(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("vheEnabled", False)),
        "quality": int(v1.get("vheQuality", 0)),
    }


def _convert_reverb(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("reverberationEnabled", False)),
        "roomSize": int(v1.get("reverberationRoomSize", 0)),
        "width": int(v1.get("reverberationRoomWidth", 0)),
        "damp": int(v1.get("reverberationRoomDampening", 0)),
        "wet": int(v1.get("reverberationWetSignal", 0)),
        "dry": int(v1.get("reverberationDrySignal", 50)),
    }


def _convert_dynamic_system(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("dynamicSystemEnabled", False)),
        "presetId": None,
        "device": int(v1.get("dynamicSystemDevice", 0)),
        "strength": int(v1.get("dynamicSystemStrength", 50)),
        "xLow": int(v1.get("dsXLow", 100)),
        "xHigh": int(v1.get("dsXHigh", 5600)),
        "yLow": int(v1.get("dsYLow", 40)),
        "yHigh": int(v1.get("dsYHigh", 80)),
        "sideGainLow": int(v1.get("dsSideGainLow", 50)),
        "sideGainHigh": int(v1.get("dsSideGainHigh", 50)),
    }


def _convert_psychoacoustic_bass(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("psychoBassEnabled", False)),
        "cutoff": int(v1.get("psychoBassCutoff", 80)),
        "intensity": int(v1.get("psychoBassIntensity", 50)),
        "harmonicOrder": int(v1.get("psychoBassHarmonicOrder", 3)),
        "originalLevel": int(v1.get("psychoBassOriginalLevel", 100)),
    }


def _convert_bass(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("viperBassEnabled", False)),
        "mode": int(v1.get("viperBassMode", 0)),
        "frequency": int(v1.get("viperBassFrequency", 55)),
        "gain": int(v1.get("viperBassGain", 50)),
        "antiPop": bool(v1.get("viperBassAntiPop", True)),
    }


def _convert_bass_mono(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("viperBassMonoEnabled", False)),
        "mode": int(v1.get("viperBassMonoMode", 0)),
        "frequency": int(v1.get("viperBassMonoFrequency", 55)),
        "gain": int(v1.get("viperBassMonoGain", 50)),
        "antiPop": bool(v1.get("viperBassMonoAntiPop", True)),
    }


def _convert_clarity(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("viperClarityEnabled", False)),
        "mode": int(v1.get("viperClarityMode", 0)),
        "gain": int(v1.get("viperClarityGain", 50)),
    }


def _convert_cure(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("cureEnabled", False)),
        "crossfeedPreset": int(v1.get("cureCrossfeedStrength", 0)),
    }


def _convert_tube_simulator(v1: dict[str, Any]) -> dict[str, Any]:
    return {"enable": bool(v1.get("tubeSimulatorEnabled", False))}


def _convert_analog_x(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("analogXEnabled", False)),
        "mode": int(v1.get("analogXMode", 0)),
    }


def _convert_speaker_correction(v1: dict[str, Any]) -> dict[str, Any]:
    return {
        "enable": bool(v1.get("speakerCorrectionEnabled", False)),
    }


def convert_v1_to_v2(v1: dict[str, Any]) -> dict[str, Any]:
    name = v1.get("name", "")
    created_at = v1.get("createdAt", int(time.time() * 1000))
    if not isinstance(name, str):
        name = str(name)
    if not isinstance(created_at, int):
        try:
            created_at = int(created_at)
        except (TypeError, ValueError):
            created_at = int(time.time() * 1000)

    v2 = {
        "schemaVersion": 2,
        "name": name,
        "createdAt": created_at,
        "masterLimiter": _convert_master_limiter(v1),
        "playbackGainControl": _convert_playback_gain_control(v1),
        "lufs": _convert_lufs(v1),
        "fetCompressor": _convert_fet_compressor(v1),
        "multibandCompressor": _convert_multiband_compressor(v1),
        "ddc": _convert_ddc(v1),
        "spectrumExtension": _convert_spectrum_extension(v1),
        "equalizer": _convert_equalizer(v1),
        "dynamicEq": _convert_dynamic_eq(v1),
        "convolver": _convert_convolver(v1),
        "fieldSurround": _convert_field_surround(v1),
        "diffSurround": _convert_diff_surround(v1),
        "stereoImager": _convert_stereo_imager(v1),
        "headphoneSurround": _convert_headphone_surround(v1),
        "reverb": _convert_reverb(v1),
        "dynamicSystem": _convert_dynamic_system(v1),
        "psychoacousticBass": _convert_psychoacoustic_bass(v1),
        "bass": _convert_bass(v1),
        "bassMono": _convert_bass_mono(v1),
        "clarity": _convert_clarity(v1),
        "cure": _convert_cure(v1),
        "tubeSimulator": _convert_tube_simulator(v1),
        "analogX": _convert_analog_x(v1),
        "speakerCorrection": _convert_speaker_correction(v1),
    }
    return v2


def validate_v21(v21: dict[str, Any]) -> None:
    missing = REQUIRED_TOP_LEVEL_KEYS - set(v21.keys())
    if missing:
        raise ValueError(f"v2.1 output missing keys: {sorted(missing)}")
    if v21["schemaVersion"] != V21_SCHEMA_VERSION:
        raise ValueError(
            f"schemaVersion must be {V21_SCHEMA_VERSION}, got {v21['schemaVersion']!r}"
        )

    forbidden_top = FORBIDDEN_KEYS & set(v21.keys())
    if forbidden_top:
        raise ValueError(
            f"v2.1 output contains forbidden top-level keys: {sorted(forbidden_top)}"
        )

    mbc = v21["multibandCompressor"]
    n = MULTIBAND_COMPRESSOR_BAND_COUNT
    for field in (
        "bandEnables",
        "thresholds",
        "ratios",
        "gains",
        "knees",
        "kneeMultis",
        "attacks",
        "maxAttacks",
        "releases",
        "maxReleases",
        "crests",
        "adapts",
        "kneeAutos",
        "gainAutos",
        "attackAutos",
        "releaseAutos",
        "noClips",
    ):
        if len(mbc[field]) != n:
            raise ValueError(
                f"multibandCompressor.{field} must have {n} entries, got {len(mbc[field])}"
            )
    if len(mbc["crossovers"]) != n - 1:
        raise ValueError(
            f"multibandCompressor.crossovers must have {n - 1} entries, "
            f"got {len(mbc['crossovers'])}"
        )

    dyn = v21["dynamicEq"]
    band_count = dyn["bandCount"]
    if not 1 <= band_count <= DYNAMIC_EQ_BAND_CAPACITY:
        raise ValueError(
            f"dynamicEq.bandCount must be 1..{DYNAMIC_EQ_BAND_CAPACITY}, got {band_count}"
        )
    for field in (
        "freqs",
        "qs",
        "gains",
        "thresholds",
        "attacks",
        "releases",
        "filterTypes",
    ):
        if len(dyn[field]) != band_count:
            raise ValueError(
                f"dynamicEq.{field} must have bandCount ({band_count}) entries, "
                f"got {len(dyn[field])}"
            )

    sc = v21["speakerCorrection"]
    if set(sc.keys()) != {"enable"}:
        raise ValueError(
            f"speakerCorrection must contain only 'enable' (SCHEMA.md §6.2), "
            f"got keys {sorted(sc.keys())}"
        )


def _read_input(source: str) -> dict[str, Any]:
    if source == "-":
        return json.loads(sys.stdin.read())
    with open(source, "r", encoding="utf-8") as fh:
        return json.load(fh)


def _write_output(target: str, v21: dict[str, Any], pretty: bool) -> None:
    indent = 2 if pretty else None
    separators = (",", ": ") if pretty else (",", ":")
    payload = json.dumps(v21, indent=indent, separators=separators, ensure_ascii=False)
    if target == "-":
        sys.stdout.write(payload)
        if pretty:
            sys.stdout.write("\n")
        return
    with open(target, "w", encoding="utf-8") as fh:
        fh.write(payload)
        if pretty:
            fh.write("\n")


def _convert_path(input_path: Path, output_path: Path, pretty: bool) -> None:
    data = _read_input(str(input_path))
    v21 = convert_to_v21(data)
    validate_v21(v21)
    _write_output(str(output_path), v21, pretty)


def _default_output_for_file(input_path: Path) -> Path:
    return input_path.with_suffix(".v2.1.json")


def _run(args: argparse.Namespace) -> int:
    pretty = args.pretty if args.pretty is not None else True

    if args.input == "-":
        data = _read_input("-")
        v21 = convert_to_v21(data)
        validate_v21(v21)
        target = args.out if args.out else "-"
        _write_output(target, v21, pretty)
        return 0

    input_path = Path(args.input)
    if not input_path.exists():
        print(f"error: input not found: {input_path}", file=sys.stderr)
        return 2

    if input_path.is_file():
        if args.out:
            output_path = Path(args.out)
            if output_path.is_dir() or str(args.out).endswith(("/", "\\")):
                output_path.mkdir(parents=True, exist_ok=True)
                output_path = output_path / _default_output_for_file(input_path).name
        else:
            output_path = _default_output_for_file(input_path)
        _convert_path(input_path, output_path, pretty)
        print(f"converted: {input_path} -> {output_path}", file=sys.stderr)
        return 0

    if input_path.is_dir():
        if args.out:
            output_dir = Path(args.out)
        else:
            output_dir = input_path / "v2.1"
        output_dir.mkdir(parents=True, exist_ok=True)
        files = sorted(p for p in input_path.glob("*.json") if p.is_file())
        if not files:
            print(f"error: no .json files in directory: {input_path}", file=sys.stderr)
            return 2
        for f in files:
            target = output_dir / f"{f.stem}.v2.1.json"
            _convert_path(f, target, pretty)
            print(f"converted: {f} -> {target}", file=sys.stderr)
        return 0

    print(f"error: unsupported input type: {input_path}", file=sys.stderr)
    return 2


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Convert ViPER4Windows preset JSON files to the v2.1 raw-value format.",
    )
    parser.add_argument(
        "input",
        help="Input v1 preset path (.json file, directory of .json files, or '-' for stdin).",
    )
    parser.add_argument(
        "--out",
        help=(
            "Output path. For a file input, default is '<input>.v2.1.json'. "
            "For a directory input, default is '<input>/v2.1/'. "
            "Use '-' to write the converted JSON to stdout (only with file/stdin input)."
        ),
    )
    fmt = parser.add_mutually_exclusive_group()
    fmt.add_argument(
        "--pretty",
        dest="pretty",
        action="store_true",
        default=None,
        help="Pretty-print output (default).",
    )
    fmt.add_argument(
        "--compact",
        dest="pretty",
        action="store_false",
        help="Generate minified JSON (matches ViPER4Windows on-disk format).",
    )
    return parser


def main(argv: list[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    return _run(args)


if __name__ == "__main__":
    raise SystemExit(main())
