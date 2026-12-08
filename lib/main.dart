import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'screens/measurement_form_screen.dart';
import 'screens/qr_scanner_screen.dart';
import 'screens/saved_measurements_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QcToolsApp());
}

class QcToolsApp extends StatelessWidget {
  const QcToolsApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF1F5EFF);
    return MaterialApp(
      title: 'QC Tools',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
          surface: const Color(0xFFF7F8FC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F8FC),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E6EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE2E6EF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: seedColor, width: 1.5),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFE8EAF0)),
          ),
        ),
      ),
      home: const QcToolsHome(),
    );
  }
}

class QcToolsHome extends StatefulWidget {
  const QcToolsHome({super.key});

  @override
  State<QcToolsHome> createState() => _QcToolsHomeState();
}

class _QcToolsHomeState extends State<QcToolsHome> {
  static const _categories = ['rg', 'temp', 'dgu', 'wtr'];
  static const _categoryNames = {
    'rg': 'RG / CP',
    'temp': 'Tempering',
    'dgu': 'DGU',
    'wtr': 'Water',
  };
  static const _categoryIcons = {
    'rg': Icons.crop_square_rounded,
    'temp': Icons.device_thermostat_rounded,
    'dgu': Icons.window_rounded,
    'wtr': Icons.water_drop_outlined,
  };

  String _category = 'rg';
  bool _showSaved = false;
  Map<String, dynamic>? _loadedValues;
  int _formVersion = 0;
  int _savedVersion = 0;

  void _showMessage(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: error ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  Future<void> _scanQrCode() async {
    final result = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const QrScannerScreen()));
    if (!mounted || result == null) return;

    try {
      final payload = jsonDecode(result);
      if (payload is! Map<String, dynamic> ||
          payload['format'] != 'matrix-qc-measurement' ||
          payload['version'] != 1) {
        throw const FormatException(
          'This is not a supported QC measurement QR code.',
        );
      }

      final category = payload['category'];
      final values = payload['values'];
      if (category is! String ||
          !const ['rg', 'cp', 'temp', 'dgu'].contains(category) ||
          category == 'wtr' ||
          values is! Map<String, dynamic>) {
        throw const FormatException(
          'This QR code does not contain a supported measurement.',
        );
      }

      final normalizedValues = <String, dynamic>{};
      for (final entry in values.entries) {
        final value = entry.value;
        if (value == null || value is String || value is num || value is bool) {
          normalizedValues[entry.key] = value?.toString() ?? '';
        } else {
          throw const FormatException(
            'This QR code contains invalid field values.',
          );
        }
      }

      setState(() {
        _category = category == 'cp' ? 'rg' : category;
        if (category == 'cp') normalizedValues['glassCategory'] = 'cp';
        _loadedValues = normalizedValues;
        _showSaved = false;
        _formVersion++;
      });
      _showMessage('Measurement loaded from QR code.');
    } on FormatException catch (error) {
      _showMessage(error.message, error: true);
    } on Object {
      _showMessage('Could not read this measurement QR code.', error: true);
    }
  }

  void _loadRecord(String category, Map<String, dynamic> values) {
    final normalized = <String, dynamic>{...values};
    if (category == 'temp') {
      normalized['rollerwave'] =
          normalized['rollerwaveInput'] ?? normalized['rollerwave'] ?? '';
      normalized['edgeLift'] =
          normalized['edgeLiftInput'] ?? normalized['edgeLift'] ?? '';
      normalized['overallBow'] =
          normalized['overallBowInput'] ?? normalized['overallBow'] ?? '';
      normalized['fragmentation'] =
          normalized['fragmentationInput'] ?? normalized['fragmentation'] ?? '';
      normalized['stress'] =
          normalized['stressInput'] ?? normalized['stress'] ?? '';
    } else if (category == 'dgu') {
      for (final field in [
        'edgeDeletion',
        'parallelism',
        'measuredSiliconeBite',
        'totalBite',
        'deltaT',
      ]) {
        normalized[field] =
            normalized['${field}Input'] ?? normalized[field] ?? '';
      }
    }

    setState(() {
      _category = category;
      _loadedValues = normalized;
      _showSaved = false;
      _formVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = _categoryNames[_category]!;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'QC TOOLS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
                color: Color(0xFF68728A),
              ),
            ),
            Text(
              name,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          IconButton.filledTonal(
            tooltip: 'Scan measurement QR',
            onPressed: _scanQrCode,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.edit_note_rounded),
                  label: Text('Set'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.inventory_2_outlined),
                  label: Text('Saved'),
                ),
              ],
              selected: {_showSaved},
              onSelectionChanged: (selection) =>
                  setState(() => _showSaved = selection.first),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _showSaved ? 1 : 0,
              children: [
                _category == 'wtr'
                    ? const _ComingSoonPage()
                    : MeasurementFormScreen(
                        key: ValueKey('$_category-$_formVersion'),
                        category: _category,
                        initialValues: _loadedValues,
                        onSaved: () {
                          setState(() => _savedVersion++);
                        },
                      ),
                SavedMeasurementsScreen(
                  key: ValueKey('$_category-$_savedVersion'),
                  category: _category,
                  onLoad: _loadRecord,
                  onChanged: () => setState(() => _savedVersion++),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _categories.indexOf(_category),
        onDestinationSelected: (index) {
          setState(() {
            _category = _categories[index];
            _loadedValues = null;
          });
        },
        destinations: [
          for (final category in _categories)
            NavigationDestination(
              icon: Icon(_categoryIcons[category]),
              label: _categoryNames[category]!,
            ),
        ],
      ),
    );
  }
}

class _ComingSoonPage extends StatelessWidget {
  const _ComingSoonPage();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.water_drop_outlined,
                  size: 42,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  'Water testing form coming soon',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'The current web app does not yet define the WTR measurement fields.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
