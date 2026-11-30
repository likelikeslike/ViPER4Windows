import 'dart:math';

final double _logGainPerDb = log(10.0) / 20.0;

double compressorDbToRaw(double db) => db * _logGainPerDb;

double compressorRawToDb(double raw) => raw / _logGainPerDb;

double compressorMsToSeconds(double ms) => ms / 1000.0;

double compressorSecondsToMs(double seconds) => seconds * 1000.0;

double compressorRatioToRaw(double ratio) => -ratio;

double compressorRawToRatio(double raw) => -raw;

double compressorAdaptAmountToSeconds(double amount) =>
    pow(4.0, amount).toDouble();

double compressorSecondsToAdaptAmount(double seconds) =>
    log(seconds) / log(4.0);

double scaleToDb(double scale) => 20.0 * log(scale) / ln10;

double dbToScale(double db) => pow(10.0, db / 20.0).toDouble();
