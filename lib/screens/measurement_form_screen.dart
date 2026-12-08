import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/measurement_qr.dart';
import '../data/measurement_store.dart';

class _InputSpec {
  const _InputSpec(
    this.key,
    this.label, {
    this.section = '',
    this.required = false,
    this.numeric = false,
    this.options = const [],
    this.initialValue = '',
  });

  final String key;
  final String label;
  final String section;
  final bool required;
  final bool numeric;
  final List<String> options;
  final String initialValue;
}

class MeasurementFormScreen extends StatefulWidget {
  const MeasurementFormScreen({
    super.key,
    required this.category,
    required this.onSaved,
    this.initialValues,
  });

  final String category;
  final Map<String, dynamic>? initialValues;
  final VoidCallback onSaved;

  @override
  State<MeasurementFormScreen> createState() => _MeasurementFormScreenState();
}

class _MeasurementFormScreenState extends State<MeasurementFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};
  final _values = <String, String>{};
  bool _isSaving = false;

  String get _draftKey => 'qctools.draft.${widget.category}';

  @override
  void initState() {
    super.initState();
    _initializeValues();
    _restoreDraft();
  }

  void _initializeValues() {
    final initial = widget.initialValues ?? const <String, dynamic>{};
    for (final spec in _specs) {
      final value = initial[spec.key]?.toString() ?? spec.initialValue;
      _values[spec.key] = _cleanOptional(value);
    }
    _syncControllers();
  }

  void _syncControllers() {
    for (final spec in _specs) {
      if (spec.options.isNotEmpty) continue;
      final controller = _controllers.putIfAbsent(
        spec.key,
        () => TextEditingController(),
      );
      controller.text = _values[spec.key] ?? '';
    }
  }

  Future<void> _restoreDraft() async {
    if (widget.initialValues != null) return;
    final preferences = await SharedPreferences.getInstance();
    final stored = preferences.getString(_draftKey);
    if (!mounted || stored == null) return;

    try {
      final decoded = jsonDecode(stored);
      if (decoded is! Map<String, dynamic>) return;
      setState(() {
        for (final spec in _specs) {
          final value = decoded[spec.key]?.toString();
          if (value != null) _values[spec.key] = _cleanOptional(value);
        }
        _syncControllers();
      });
    } on FormatException {
      await preferences.remove(_draftKey);
    }
  }

  String _cleanOptional(String value) {
    final trimmed = value.trim();
    if (trimmed == '--' || trimmed == '—' || trimmed == 'â€”') return '';
    return value;
  }

  List<_InputSpec> get _specs {
    switch (widget.category) {
      case 'temp':
        return [
          const _InputSpec(
            'standerd',
            'Standerd',
            section: 'Job details',
            required: true,
          ),
          const _InputSpec(
            'sfo',
            'SFO',
            section: 'Job details',
            required: true,
          ),
          const _InputSpec(
            'customer',
            'Customer',
            section: 'Job details',
            required: true,
          ),
          const _InputSpec('project', 'Project', section: 'Job details'),
          const _InputSpec(
            'width',
            'Width (mm)',
            section: 'Dimensions',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'height',
            'Height (mm)',
            section: 'Dimensions',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'specThickness',
            'Spec thickness',
            section: 'Glass spec',
            options: ['5mm', '6mm', '8mm', '10mm', '12mm', '15mm'],
            initialValue: '5mm',
          ),
          const _InputSpec(
            'glassType',
            'Glass type',
            section: 'Glass spec',
            required: true,
          ),
          const _InputSpec(
            'glassTemp',
            'Glass process',
            section: 'Glass spec',
            options: ['HS', 'TG'],
            initialValue: 'HS',
          ),
          const _InputSpec(
            'glassProcessing',
            'Glass processing',
            section: 'Glass spec',
            options: ['RG', 'CP'],
            initialValue: 'RG',
          ),
          const _InputSpec(
            'zebra',
            'Zebra',
            section: 'Quality checks',
            options: ['OK', 'Not OK'],
            initialValue: 'OK',
          ),
          const _InputSpec(
            'rollerwave',
            'Rollerwave',
            section: 'Quality checks',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'edgeLift',
            'Edge lift',
            section: 'Quality checks',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'overallBow',
            'Overall bow',
            section: 'Quality checks',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'fragmentation',
            'Fragmentation',
            section: 'Quality checks',
            numeric: true,
          ),
          const _InputSpec(
            'stress',
            'Stress (MPa)',
            section: 'Quality checks',
            numeric: true,
          ),
          const _InputSpec(
            'handoverTo',
            'Handover to',
            section: 'Handover',
            options: ['Lami', 'DGU', 'Dispatch'],
            initialValue: 'Lami',
          ),
          const _InputSpec(
            'operator',
            'Operator',
            section: 'Handover',
            options: ['Maiku Lal', 'Dhanunjay', 'Santosh'],
            initialValue: 'Maiku Lal',
          ),
        ];
      case 'dgu':
        final lami = _values['glassType'] == 'LAMI+DGU';
        return [
          const _InputSpec(
            'standerd',
            'Standerd',
            section: 'Job details',
            required: true,
          ),
          const _InputSpec(
            'sfo',
            'SFO',
            section: 'Job details',
            required: true,
          ),
          const _InputSpec(
            'customer',
            'Customer',
            section: 'Job details',
            required: true,
          ),
          const _InputSpec('project', 'Project', section: 'Job details'),
          const _InputSpec(
            'glassType',
            'Glass type',
            section: 'Glass build-up',
            options: ['DGU', 'LAMI+DGU'],
            initialValue: 'DGU',
          ),
          const _InputSpec(
            'firstGlass',
            'First glass',
            section: 'Glass build-up',
            required: true,
          ),
          const _InputSpec(
            'spacerThickness',
            'Spacer thickness (mm)',
            section: 'Glass build-up',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'bite',
            'Bite (mm)',
            section: 'Glass build-up',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'secondGlass',
            'Second glass',
            section: 'Glass build-up',
            required: true,
          ),
          if (lami) ...[
            const _InputSpec(
              'interlayerType',
              'Interlayer type',
              section: 'Glass build-up',
              required: true,
            ),
            const _InputSpec(
              'interlayerThickness',
              'Interlayer thickness',
              section: 'Glass build-up',
              required: true,
              numeric: true,
            ),
            const _InputSpec(
              'thirdGlass',
              'Third glass',
              section: 'Glass build-up',
              required: true,
            ),
          ],
          const _InputSpec(
            'width',
            'Width (mm)',
            section: 'Dimensions & checks',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'height',
            'Height (mm)',
            section: 'Dimensions & checks',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'edgeDeletion',
            'Edge deletion (mm)',
            section: 'Dimensions & checks',
            numeric: true,
          ),
          const _InputSpec(
            'parallelism',
            'Parallelism (mm)',
            section: 'Dimensions & checks',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'measuredSiliconeBite',
            'Measured silicone bite (mm)',
            section: 'Dimensions & checks',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'totalBite',
            'Total bite (mm)',
            section: 'Dimensions & checks',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'make',
            'Sealant make',
            section: 'Sealant',
            options: ['Silinde MF 882', 'Dowsil 982'],
            initialValue: 'Silinde MF 882',
          ),
          const _InputSpec(
            'deltaT',
            'Delta T (°C)',
            section: 'Sealant',
            required: true,
            numeric: true,
          ),
          const _InputSpec('base', 'Base (batch no)', section: 'Sealant'),
          const _InputSpec('catlist', 'Catlist (batch no)', section: 'Sealant'),
        ];
      default:
        return [
          const _InputSpec(
            'standerd',
            'Standerd',
            section: 'Job details',
            required: true,
          ),
          const _InputSpec('sfo', 'SFO', section: 'Job details'),
          const _InputSpec('customer', 'Customer', section: 'Job details'),
          const _InputSpec(
            'glassCategory',
            'Panel category',
            section: 'Glass details',
            options: ['rg', 'cp'],
            initialValue: 'rg',
          ),
          const _InputSpec('glassType', 'Glass type', section: 'Glass details'),
          const _InputSpec(
            'glassThickness',
            'Glass thickness (mm)',
            section: 'Glass details',
            options: ['4', '5', '6', '8', '10', '12', '15', '19'],
            initialValue: '4',
          ),
          const _InputSpec(
            'width',
            'Width (mm)',
            section: 'Dimensions',
            required: true,
            numeric: true,
          ),
          const _InputSpec(
            'height',
            'Height (mm)',
            section: 'Dimensions',
            required: true,
            numeric: true,
          ),
        ];
    }
  }

  void _onValueChanged(String key, String value) {
    setState(() => _values[key] = value);
    unawaited(_saveDraft());
  }

  Future<void> _saveDraft() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_draftKey, jsonEncode(_values));
  }

  Future<void> _clearForm() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_draftKey);
    if (!mounted) return;
    setState(() {
      _values.clear();
      _initializeValues();
    });
  }

  double? _number(String key) {
    final value = double.tryParse(_values[key]?.trim() ?? '');
    if (value == null || !value.isFinite) return null;
    return value;
  }

  String _formattedHundredths(String key) {
    final value = _number(key) ?? 0;
    return '${(value / 100).toStringAsFixed(2)} mm';
  }

  Map<String, dynamic> _measurementData() {
    final data = <String, dynamic>{};
    for (final entry in _values.entries) {
      final spec = _specs.where((item) => item.key == entry.key).firstOrNull;
      if (spec?.numeric == true) {
        data[entry.key] = _number(entry.key) ?? 0;
      } else {
        data[entry.key] = entry.value.trim();
      }
    }

    if (widget.category == 'rg') {
      final width = _number('width')!;
      final height = _number('height')!;
      data['diagonal'] = math.sqrt(width * width + height * height).round();
      data['glassThickness'] = int.parse(_values['glassThickness'] ?? '4');
      data['glassCategory'] = _values['glassCategory'] ?? 'rg';
    } else if (widget.category == 'temp') {
      final thickness = (_values['specThickness'] ?? '5mm')
          .replaceAll('mm', '')
          .padLeft(2, '0');
      data['spec'] =
          '${thickness}mm ${_values['glassType']!.toUpperCase()} ${_values['glassTemp']} ${_values['glassProcessing']}';
      data['rollerwaveInput'] = _values['rollerwave']!.trim();
      data['edgeLiftInput'] = _values['edgeLift']!.trim();
      data['overallBowInput'] = _values['overallBow']!.trim();
      data['fragmentationInput'] = _values['fragmentation']?.trim() ?? '';
      data['stressInput'] = _values['stress']?.trim() ?? '';
      data['rollerwave'] = _formattedHundredths('rollerwave');
      data['edgeLift'] = _formattedHundredths('edgeLift');
      data['overallBow'] = '${_values['overallBow']!.trim()} mm';
      data['fragmentation'] = _values['fragmentation']!.trim().isEmpty
          ? '--'
          : "${_values['fragmentation']!.trim()} no's";
      data['stress'] = _values['stress']!.trim().isEmpty
          ? '--'
          : '${_values['stress']!.trim()} MPa';
      data['project'] = _values['project']!.trim().isEmpty
          ? '--'
          : _values['project']!.trim().toUpperCase();
    } else if (widget.category == 'dgu') {
      final type = _values['glassType'];
      final spec = type == 'LAMI+DGU'
          ? '${_values['firstGlass']} + ${_values['spacerThickness']}mm Airgap With ${_values['bite']}mm Bite + ${_values['secondGlass']} + ${_values['interlayerThickness']} ${_values['interlayerType']} + ${_values['thirdGlass']}'
          : '${_values['firstGlass']} +${_values['spacerThickness']}mm Airgap With ${_values['bite']}mm Bite + ${_values['secondGlass']}';
      data['spec'] = spec;
      data['project'] = _values['project']!.trim().isEmpty
          ? '--'
          : _values['project']!.trim().toUpperCase();
      for (final field in [
        'edgeDeletion',
        'parallelism',
        'measuredSiliconeBite',
        'totalBite',
        'deltaT',
      ]) {
        final input = _values[field]?.trim() ?? '';
        data['${field}Input'] = input;
        if (field == 'edgeDeletion') {
          data[field] = input.isEmpty ? '—' : '$input mm';
        } else if (field == 'deltaT') {
          data[field] = '$input °C';
        } else {
          data[field] = '$input mm';
        }
      }
    }

    return data;
  }

  Future<void> _saveMeasurement() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await MeasurementStore.instance.save(widget.category, _measurementData());
      await _clearForm();
      widget.onSaved();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Measurement saved on this device.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save measurement: $error'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showQrCode() {
    final data = _measurementData();
    final text = createMeasurementQrText(widget.category, data);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Share measurement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            QrImageView(data: text, size: 220),
            const SizedBox(height: 8),
            const Text(
              'Scan this code from another QC Tools device.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final specs = _specs;
    final sections = <String, List<_InputSpec>>{};
    for (final spec in specs) {
      sections.putIfAbsent(spec.section, () => []).add(spec);
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'New measurement',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: _clearForm,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final section in sections.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 14, 2, 10),
              child: Text(
                section.key,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final spec in section.value) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildField(spec),
              ),
              if (widget.category == 'rg' && spec.key == 'height')
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    key: ValueKey(
                      'diagonal-${_values['width']}-${_values['height']}',
                    ),
                    initialValue: _diagonal,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Diagonal (mm)',
                      prefixIcon: Icon(Icons.straighten_rounded),
                    ),
                  ),
                ),
            ],
          ],
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _isSaving ? null : _saveMeasurement,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_isSaving ? 'Saving…' : 'Save measurement'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _showQrCode,
            icon: const Icon(Icons.qr_code_2_rounded),
            label: const Text('Show transfer QR'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(_InputSpec spec) {
    if (spec.options.isNotEmpty) {
      final options = spec.options;
      var selected = _values[spec.key] ?? spec.initialValue;
      if (!options.contains(selected)) selected = options.first;
      return DropdownButtonFormField<String>(
        initialValue: selected,
        decoration: InputDecoration(labelText: spec.label),
        items: [
          for (final option in options)
            DropdownMenuItem(
              value: option,
              child: Text(
                spec.key == 'glassCategory' ? option.toUpperCase() : option,
              ),
            ),
        ],
        onChanged: (value) {
          if (value != null) _onValueChanged(spec.key, value);
        },
      );
    }

    final controller = _controllers.putIfAbsent(
      spec.key,
      () => TextEditingController(text: _values[spec.key] ?? ''),
    );
    return TextFormField(
      controller: controller,
      textCapitalization: spec.numeric
          ? TextCapitalization.none
          : TextCapitalization.characters,
      keyboardType: spec.numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: spec.label),
      onChanged: (value) =>
          _onValueChanged(spec.key, spec.numeric ? value : value.toUpperCase()),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (spec.required && text.isEmpty) return 'Required';
        if (spec.numeric && text.isNotEmpty) {
          final number = double.tryParse(text);
          if (number == null || !number.isFinite) return 'Enter a valid number';
          if ((spec.key == 'width' || spec.key == 'height') && number <= 0) {
            return 'Must be greater than zero';
          }
        }
        return null;
      },
    );
  }

  String get _diagonal {
    final width = _number('width');
    final height = _number('height');
    if (width == null || height == null || width <= 0 || height <= 0) return '';
    return math.sqrt(width * width + height * height).round().toString();
  }
}
