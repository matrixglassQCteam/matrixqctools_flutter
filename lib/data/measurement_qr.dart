import 'dart:convert';

String createMeasurementQrText(
  String category,
  Map<String, dynamic> measurement,
) {
  final normalizedCategory =
      category == 'rg' && measurement['glassCategory'] == 'cp'
      ? 'cp'
      : category;
  final fields = switch (normalizedCategory) {
    'rg' || 'cp' => [
      'sfo',
      'customer',
      'standerd',
      'glassType',
      'glassThickness',
      'glassCategory',
      'width',
      'height',
    ],
    'temp' => [
      'sfo',
      'customer',
      'project',
      'standerd',
      'width',
      'height',
      'specThickness',
      'glassType',
      'glassTemp',
      'glassProcessing',
      'zebra',
      'rollerwave',
      'rollerwaveInput',
      'edgeLift',
      'edgeLiftInput',
      'overallBow',
      'overallBowInput',
      'fragmentation',
      'fragmentationInput',
      'stress',
      'stressInput',
      'handoverTo',
      'operator',
    ],
    'dgu' => [
      'sfo',
      'customer',
      'project',
      'standerd',
      'glassType',
      'firstGlass',
      'spacerThickness',
      'bite',
      'secondGlass',
      'interlayerType',
      'interlayerThickness',
      'thirdGlass',
      'width',
      'height',
      'edgeDeletion',
      'edgeDeletionInput',
      'parallelism',
      'parallelismInput',
      'measuredSiliconeBite',
      'measuredSiliconeBiteInput',
      'totalBite',
      'totalBiteInput',
      'make',
      'deltaT',
      'deltaTInput',
      'base',
      'catlist',
    ],
    _ => throw ArgumentError.value(
      category,
      'category',
      'Unsupported measurement type',
    ),
  };
  final values = <String, dynamic>{};
  for (final field in fields) {
    if (measurement.containsKey(field)) values[field] = measurement[field];
  }
  final payload = jsonEncode({
    'format': 'matrix-qc-measurement',
    'version': 1,
    'category': normalizedCategory,
    'values': values,
  });
  if (utf8.encode(payload).length > 2000) {
    throw ArgumentError('These values are too large to fit in a QR code.');
  }
  return payload;
}
