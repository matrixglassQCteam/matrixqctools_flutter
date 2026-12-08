import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/measurement_qr.dart';
import '../data/measurement_store.dart';

class SavedMeasurementsScreen extends StatefulWidget {
  const SavedMeasurementsScreen({
    super.key,
    required this.category,
    required this.onLoad,
    required this.onChanged,
  });

  final String category;
  final void Function(String category, Map<String, dynamic> values) onLoad;
  final VoidCallback onChanged;

  @override
  State<SavedMeasurementsScreen> createState() =>
      _SavedMeasurementsScreenState();
}

class _SavedMeasurementsScreenState extends State<SavedMeasurementsScreen> {
  final _searchController = TextEditingController();
  late Future<List<Map<String, dynamic>>> _measurements;
  String _query = '';

  static const _fieldLabels = {
    'sfo': 'SFO',
    'customer': 'Customer',
    'project': 'Project',
    'standerd': 'Standerd',
    'glassType': 'Glass type',
    'glassCategory': 'Panel',
    'glassThickness': 'Glass thickness',
    'width': 'Width',
    'height': 'Height',
    'diagonal': 'Diagonal',
    'spec': 'Spec',
    'zebra': 'Zebra',
    'rollerwave': 'Rollerwave',
    'edgeLift': 'Edge lift',
    'overallBow': 'Overall bow',
    'fragmentation': 'Fragmentation',
    'stress': 'Stress',
    'handoverTo': 'Handover to',
    'operator': 'Operator',
    'firstGlass': 'First glass',
    'spacerThickness': 'Spacer thickness',
    'bite': 'Bite',
    'secondGlass': 'Second glass',
    'interlayerType': 'Interlayer',
    'interlayerThickness': 'Interlayer thickness',
    'thirdGlass': 'Third glass',
    'edgeDeletion': 'Edge deletion',
    'parallelism': 'Parallelism',
    'measuredSiliconeBite': 'Measured silicone bite',
    'totalBite': 'Total bite',
    'make': 'Sealant make',
    'deltaT': 'Delta T',
    'base': 'Base batch',
    'catlist': 'Catlist batch',
  };

  @override
  void initState() {
    super.initState();
    _measurements = MeasurementStore.instance.list(widget.category);
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  void _reload() {
    setState(() {
      _measurements = MeasurementStore.instance.list(widget.category);
    });
    widget.onChanged();
  }

  String _formatDateTime(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'Unknown date';
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} · $hour:$minute $period';
  }

  List<MapEntry<String, dynamic>> _visibleFields(Map<String, dynamic> values) {
    final order = switch (widget.category) {
      'temp' => [
        'sfo',
        'customer',
        'project',
        'standerd',
        'width',
        'height',
        'spec',
        'zebra',
        'rollerwave',
        'edgeLift',
        'overallBow',
        'fragmentation',
        'stress',
        'handoverTo',
        'operator',
      ],
      'dgu' => [
        'sfo',
        'customer',
        'project',
        'standerd',
        'glassType',
        'spec',
        'width',
        'height',
        'edgeDeletion',
        'parallelism',
        'measuredSiliconeBite',
        'totalBite',
        'make',
        'deltaT',
        'base',
        'catlist',
      ],
      _ => [
        'sfo',
        'customer',
        'standerd',
        'glassCategory',
        'glassType',
        'glassThickness',
        'width',
        'height',
        'diagonal',
      ],
    };
    return [
      for (final key in order)
        if (values[key] != null &&
            values[key].toString().trim().isNotEmpty &&
            values[key].toString() != '--' &&
            values[key].toString() != '—')
          MapEntry(key, values[key]),
    ];
  }

  Future<void> _deleteMeasurement(Map<String, dynamic> values) async {
    final id = values['id'];
    if (id is! int) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete measurement?'),
        content: const Text('This record will be removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await MeasurementStore.instance.delete(id);
      if (!mounted) return;
      _reload();
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not delete measurement: $error'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _copyMeasurement(Map<String, dynamic> values) async {
    final text = _visibleFields(values)
        .map(
          (field) => '${_fieldLabels[field.key] ?? field.key}: ${field.value}',
        )
        .join('\n');
    try {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Measurement copied to clipboard.')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not copy measurement: $error'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _showQrCode(Map<String, dynamic> values) {
    try {
      final text = createMeasurementQrText(widget.category, values);
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Measurement QR'),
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
    } on Object catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not create QR code: $error'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _measurements,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 36),
                  const SizedBox(height: 12),
                  Text('Could not load saved measurements: ${snapshot.error}'),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _reload,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }

        final all = snapshot.data ?? const <Map<String, dynamic>>[];
        final filtered = all.where((measurement) {
          if (_query.isEmpty) return true;
          return measurement.values
              .where((value) => value != null)
              .any((value) => value.toString().toLowerCase().contains(_query));
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
              child: TextField(
                controller: _searchController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  hintText: 'Search SFO, customer, project…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: _searchController.clear,
                          icon: const Icon(Icons.close_rounded),
                        ),
                ),
              ),
            ),
            Expanded(
              child: all.isEmpty
                  ? _EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'No saved measurements yet',
                      message: 'Measurements you save on this device will appear here.',
                    )
                  : filtered.isEmpty
                  ? _EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No matching measurements',
                      message: 'Try a different search term.',
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        _reload();
                        await _measurements;
                      },
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 2, 18, 24),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final measurement = filtered[index];
                          return _MeasurementCard(
                            category: widget.category,
                            measurement: measurement,
                            dateLabel: _formatDateTime(measurement['time']),
                            fields: _visibleFields(measurement),
                            onLoad: () =>
                                widget.onLoad(widget.category, measurement),
                            onCopy: () => _copyMeasurement(measurement),
                            onQr: () => _showQrCode(measurement),
                            onDelete: () => _deleteMeasurement(measurement),
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _MeasurementCard extends StatelessWidget {
  const _MeasurementCard({
    required this.category,
    required this.measurement,
    required this.dateLabel,
    required this.fields,
    required this.onLoad,
    required this.onCopy,
    required this.onQr,
    required this.onDelete,
  });

  final String category;
  final Map<String, dynamic> measurement;
  final String dateLabel;
  final List<MapEntry<String, dynamic>> fields;
  final VoidCallback onLoad;
  final VoidCallback onCopy;
  final VoidCallback onQr;
  final VoidCallback onDelete;

  static const _labels = {
    'sfo': 'SFO',
    'customer': 'Customer',
    'project': 'Project',
    'standerd': 'Standerd',
    'glassType': 'Glass type',
    'glassCategory': 'Panel',
    'glassThickness': 'Glass thickness',
    'width': 'Width',
    'height': 'Height',
    'diagonal': 'Diagonal',
    'spec': 'Spec',
    'zebra': 'Zebra',
    'rollerwave': 'Rollerwave',
    'edgeLift': 'Edge lift',
    'overallBow': 'Overall bow',
    'fragmentation': 'Fragmentation',
    'stress': 'Stress',
    'handoverTo': 'Handover to',
    'operator': 'Operator',
    'firstGlass': 'First glass',
    'spacerThickness': 'Spacer thickness',
    'bite': 'Bite',
    'secondGlass': 'Second glass',
    'interlayerType': 'Interlayer',
    'interlayerThickness': 'Interlayer thickness',
    'thirdGlass': 'Third glass',
    'edgeDeletion': 'Edge deletion',
    'parallelism': 'Parallelism',
    'measuredSiliconeBite': 'Measured silicone bite',
    'totalBite': 'Total bite',
    'make': 'Sealant make',
    'deltaT': 'Delta T',
    'base': 'Base batch',
    'catlist': 'Catlist batch',
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 14, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    dateLabel,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: const Color(0xFF68728A)),
                  ),
                ),
                IconButton(
                  tooltip: 'Load into form',
                  onPressed: onLoad,
                  icon: const Icon(Icons.edit_note_rounded),
                ),
                IconButton(
                  tooltip: 'Show QR code',
                  onPressed: onQr,
                  icon: const Icon(Icons.qr_code_2_rounded),
                ),
                PopupMenuButton<String>(
                  onSelected: (action) {
                    if (action == 'copy') onCopy();
                    if (action == 'delete') onDelete();
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'copy',
                      child: ListTile(
                        leading: Icon(Icons.copy_rounded),
                        title: Text('Copy details'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                        leading: Icon(Icons.delete_outline_rounded),
                        title: Text('Delete'),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 12),
            for (final field in fields)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 132,
                      child: Text(
                        _labels[field.key] ?? field.key,
                        style: const TextStyle(color: Color(0xFF68728A)),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        field.key == 'glassCategory'
                            ? field.value.toString().toUpperCase()
                            : field.value.toString(),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: const Color(0xFF8892A8)),
            const SizedBox(height: 14),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF68728A)),
            ),
          ],
        ),
      ),
    );
  }
}
