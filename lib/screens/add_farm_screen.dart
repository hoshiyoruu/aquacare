import 'package:flutter/material.dart';
import '../models/farm.dart';
import '../widgets/water_background.dart';

/// What the user entered. Returned to the previous screen as a request.
class NewFarm {
  final String name;
  final String location;
  final String species;
  final Map<String, double?> thresholds;

  const NewFarm({
    required this.name,
    required this.location,
    required this.species,
    required this.thresholds,
  });
}

class AddFarmScreen extends StatefulWidget {
  const AddFarmScreen({super.key});

  @override
  State<AddFarmScreen> createState() => _AddFarmScreenState();
}

class _AddFarmScreenState extends State<AddFarmScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _location = TextEditingController();
  String? _species;

  static const _speciesList = ['Tilapia', 'Catfish', 'Shrimp'];

  // SAMPLE VALUES ONLY, not verified safe ranges.
  // TODO: replace with per-species values from DOF or literature.
  static const Map<String, String> _sample = {
    'doMin': '5',
    'phMin': '6.5',
    'phMax': '8.5',
    'waterTempMin': '25',
    'waterTempMax': '32',
    'turbidityMax': '50',
  };

  static const _keys = [
    'doMin',
    'phMin',
    'phMax',
    'waterTempMin',
    'waterTempMax',
    'turbidityMax',
    'ambientTempMin',
    'ambientTempMax',
    'humidityMin',
    'humidityMax',
    'gasMax',
    'pressureMin',
    'pressureMax',
  ];

  late final Map<String, TextEditingController> _limits = {
    for (final key in _keys) key: TextEditingController(),
  };

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    for (final c in _limits.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onSpeciesChanged(String? species) {
    setState(() => _species = species);
    // Pre-fill only empty boxes, so the user's own edits are kept
    _sample.forEach((key, value) {
      if (_limits[key]!.text.isEmpty) _limits[key]!.text = value;
    });
  }

  double? _number(String key) => double.tryParse(_limits[key]!.text.trim());

  void _sendRequest() {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please check the highlighted fields.')),
      );
      return;
    }

    // TODO: save to Firestore with status: 'pending' and empty device IDs
    Navigator.pop(
      context,
      NewFarm(
        name: _name.text.trim(),
        location: _location.text.trim(),
        species: _species!,
        thresholds: {for (final key in _keys) key: _number(key)},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.darkNavy,
        title: const Text(
          'Add New Farm',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: WaterBackground(
        child: SafeArea(
          child: Form(
            key: _formKey,
            // Column (not ListView) so every field is validated on save
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _card('Farm details', [
                    Text(
                      'Submit your farm details. An admin will link your sensors once approved.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _textField(_name, 'Farm / pond name'),
                    _textField(_location, 'Location'),
                    DropdownButtonFormField<String>(
                      decoration: _inputStyle('Species'),
                      items: [
                        for (final s in _speciesList)
                          DropdownMenuItem(value: s, child: Text(s)),
                      ],
                      onChanged: _onSpeciesChanged,
                      validator: (v) => v == null ? 'Choose a species' : null,
                    ),
                  ]),
                  const SizedBox(height: 16),
                  _card('Thresholds', [
                    Text(
                      'Sample values. Please verify before use.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _limitField('doMin', 'Min dissolved oxygen (mg/L)'),
                    _range('phMin', 'phMax', 'pH'),
                    _range('waterTempMin', 'waterTempMax', 'Water °C'),
                    _limitField('turbidityMax', 'Max turbidity (NTU)'),
                    ExpansionTile(
                      title: const Text('Advanced settings'),
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(top: 8),
                      shape: const Border(),
                      maintainState: true,
                      children: [
                        _range('ambientTempMin', 'ambientTempMax', 'Air °C',
                            required: false),
                        _range('humidityMin', 'humidityMax', 'Humidity %',
                            required: false),
                        _limitField('gasMax', 'Max gas', required: false),
                        _range('pressureMin', 'pressureMax', 'hPa',
                            required: false),
                      ],
                    ),
                  ]),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _sendRequest,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.darkNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Send Request'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(String title, List<Widget> children) {
    return Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.darkNavy,
              ),
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  InputDecoration _inputStyle(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  Widget _textField(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        textInputAction: TextInputAction.next,
        decoration: _inputStyle(label),
        validator: (v) =>
            v == null || v.trim().isEmpty ? 'Required' : null,
      ),
    );
  }

  Widget _limitField(
    String key,
    String label, {
    bool required = true,
    String? minKey,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: _limits[key],
        keyboardType: const TextInputType.numberWithOptions(
            decimal: true, signed: true),
        decoration: _inputStyle(label),
        validator: (v) {
          final text = v?.trim() ?? '';
          if (text.isEmpty) return required ? 'Required' : null;
          final value = double.tryParse(text);
          if (value == null) return 'Enter a number';
          final min = minKey == null ? null : _number(minKey);
          if (min != null && value <= min) return 'Must be above min';
          return null;
        },
      ),
    );
  }

  Widget _range(String minKey, String maxKey, String label,
      {bool required = true}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _limitField(minKey, 'Min $label', required: required),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _limitField(maxKey, 'Max $label',
              required: required, minKey: minKey),
        ),
      ],
    );
  }
}