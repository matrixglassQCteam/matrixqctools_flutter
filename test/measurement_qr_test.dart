import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qctools_flutter/data/measurement_qr.dart';

void main() {
  test('RG/CP QR payload uses the web app transfer format', () {
    final text = createMeasurementQrText('rg', {
      'sfo': '123',
      'glassCategory': 'cp',
      'width': 1200,
      'height': 800,
      'id': 42,
    });
    final payload = jsonDecode(text) as Map<String, dynamic>;

    expect(payload['format'], 'matrix-qc-measurement');
    expect(payload['version'], 1);
    expect(payload['category'], 'cp');
    expect(payload['values'], {
      'sfo': '123',
      'glassCategory': 'cp',
      'width': 1200,
      'height': 800,
    });
  });
}
