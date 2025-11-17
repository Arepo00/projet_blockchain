import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MedTraceApp());
}

class MedTraceApp extends StatefulWidget {
  const MedTraceApp({super.key});

  @override
  State<MedTraceApp> createState() => _MedTraceAppState();
}

class _MedTraceAppState extends State<MedTraceApp> {
  ThemeMode _mode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _mode = _mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Traçabilité des médicaments',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _mode,
      home: MedicationListScreen(
        themeMode: _mode,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}

class MedicationListScreen extends StatefulWidget {
  const MedicationListScreen({super.key, required this.themeMode, required this.onToggleTheme});

  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<MedicationListScreen> createState() => _MedicationListScreenState();
}

class _MedicationListScreenState extends State<MedicationListScreen> {
  final List<Map<String, dynamic>> _medications = [];
  bool _loading = false;

  String get _baseUrl {
    const envUrl = String.fromEnvironment('API_URL');
    if (envUrl.isNotEmpty) return envUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  @override
  void initState() {
    super.initState();
    _loadMedications();
  }

  Future<void> _loadMedications() async {
    setState(() => _loading = true);
    try {
      final response = await http.get(Uri.parse('$_baseUrl/api/medications'));
      if (response.statusCode == 200) {
        final items = json.decode(response.body) as List<dynamic>;
        setState(() {
          _medications
            ..clear()
            ..addAll(items.map((e) => e as Map<String, dynamic>));
        });
      } else {
        _showError('Erreur de chargement (${response.statusCode})');
      }
    } catch (e) {
      _showError('Impossible de contacter l\'API ($_baseUrl)');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addMedication(String medId, String owner, String details, String patientId) async {
    final payload = {
      'medId': medId,
      'owner': owner,
      'details': details,
      if (patientId.isNotEmpty) 'patientId': int.tryParse(patientId),
    };
    await _postAndRefresh('$_baseUrl/api/medications', payload, 'Médicament ajouté');
  }

  Future<void> _transferMedication(String medId, String fromOwner, String toOwner) async {
    final payload = {'medId': medId, 'fromOwner': fromOwner, 'toOwner': toOwner};
    await _postAndRefresh('$_baseUrl/api/medications/transfer', payload, 'Transfert effectué');
  }

  Future<void> _updateStatus(String medId, String status, String actor) async {
    final payload = {'medId': medId, 'status': status, 'actor': actor};
    await _postAndRefresh('$_baseUrl/api/medications/status', payload, 'Statut mis à jour');
  }

  Future<void> _postAndRefresh(String url, Map<String, dynamic> payload, String successMessage) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );
      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(successMessage)),
          );
        }
        await _loadMedications();
      } else {
        final body = response.body.isNotEmpty ? json.decode(response.body) as Map<String, dynamic> : {};
        _showError(body['error']?.toString() ?? 'Erreur (${response.statusCode})');
      }
    } catch (_) {
      _showError('Impossible de contacter l\'API ($_baseUrl)');
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<List<dynamic>> _fetchHistory(String medId) async {
    try {
      final response = await http.get(Uri.parse('$_baseUrl/api/medications/$medId/history'));
      if (response.statusCode == 200) {
        return json.decode(response.body) as List<dynamic>;
      }
    } catch (_) {
      _showError('Historique indisponible');
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Traçabilité des médicaments'),
        actions: [
          IconButton(
            tooltip: widget.themeMode == ThemeMode.dark ? 'Mode clair' : 'Mode sombre',
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.themeMode == ThemeMode.dark ? Icons.wb_sunny : Icons.nightlight_round),
          ),
        ],
      ),
      body: Column(
        children: [
          _HeroHeader(onAdd: () => _showAddDialog(context)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                _GradientButton(
                  icon: Icons.refresh,
                  label: 'Rafraîchir',
                  onPressed: _loadMedications,
                ),
                const SizedBox(width: 12),
                _GradientButton(
                  icon: Icons.history,
                  label: 'Historique global',
                  onPressed: _medications.isEmpty
                      ? null
                      : () => _showHistoryDialog(_medications.first['medId'] as String),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadMedications,
                    child: _medications.isEmpty
                        ? const _EmptyState()
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            itemCount: _medications.length,
                            itemBuilder: (context, index) {
                              final med = _medications[index];
                              return _MedicationCard(
                                med: med,
                                colorScheme: colorScheme,
                                onTransfer: () => _showTransferDialog(context, med),
                                onAdminister: () => _updateStatus(
                                  med['medId'] as String,
                                  'administered',
                                  med['owner'] as String,
                                ),
                                onHistory: () => _showHistoryDialog(med['medId'] as String),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddDialog(BuildContext context) async {
    final medIdController = TextEditingController();
    final ownerController = TextEditingController();
    final detailsController = TextEditingController();
    final patientIdController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ajouter un médicament', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                _LabeledField(label: 'Identifiant', controller: medIdController),
                _LabeledField(label: 'Propriétaire', controller: ownerController),
                _LabeledField(label: 'ID patient (optionnel)', controller: patientIdController, keyboardType: TextInputType.number),
                _LabeledField(label: 'Détails (optionnel)', controller: detailsController, maxLines: 2),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: Wrap(
                    spacing: 12,
                    children: [
                      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.save),
                        label: const Text('Enregistrer'),
                        onPressed: () {
                          _addMedication(
                            medIdController.text.trim(),
                            ownerController.text.trim(),
                            detailsController.text.trim(),
                            patientIdController.text.trim(),
                          );
                          Navigator.of(context).pop();
                        },
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showTransferDialog(BuildContext context, Map<String, dynamic> med) async {
    final toOwnerController = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Transférer ${med['medId']}', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              _LabeledField(label: 'Nouveau propriétaire', controller: toOwnerController),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: Wrap(
                  spacing: 12,
                  children: [
                    TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.send),
                      label: const Text('Transférer'),
                      onPressed: () {
                        _transferMedication(
                          med['medId'] as String,
                          med['owner'] as String,
                          toOwnerController.text.trim(),
                        );
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showHistoryDialog(String medId) async {
    final history = await _fetchHistory(medId);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Historique $medId', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                history.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text('Aucun événement enregistré'),
                      )
                    : Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: history.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = history[index] as Map<String, dynamic>;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(item['action'] ?? ''),
                              subtitle: Text('${item['status'] ?? ''}\n${item['occurredAt'] ?? ''}'),
                              isThreeLine: true,
                              trailing: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text('De: ${item['fromOwner'] ?? '-'}'),
                                  Text('À: ${item['toOwner'] ?? '-'}'),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Fermer'),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colorScheme.primary, colorScheme.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colorScheme.onPrimary.withOpacity(0.15),
            ),
            child: Icon(Icons.shield, color: colorScheme.onPrimary, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Traçabilité Ethereum',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(color: colorScheme.onPrimary)),
                const SizedBox(height: 4),
                Text(
                  'Suivez chaque mouvement de vos médicaments avec une traçabilité infalsifiable.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colorScheme.onPrimary.withOpacity(0.85)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Ajouter'),
            style: ElevatedButton.styleFrom(backgroundColor: colorScheme.onPrimary, foregroundColor: colorScheme.primary),
          ),
        ],
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  const _MedicationCard({
    required this.med,
    required this.colorScheme,
    required this.onTransfer,
    required this.onAdminister,
    required this.onHistory,
  });

  final Map<String, dynamic> med;
  final ColorScheme colorScheme;
  final VoidCallback onTransfer;
  final VoidCallback onAdminister;
  final VoidCallback onHistory;

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'administered':
        return Colors.greenAccent.shade400;
      case 'in transit':
      case 'transit':
      case 'in_transit':
        return Colors.amberAccent.shade700;
      default:
        return colorScheme.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [colorScheme.primary, colorScheme.secondary]),
                  ),
                  child: const Icon(Icons.vaccines, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(med['medId'] as String? ?? '', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text('Propriétaire : ${med['owner']}', style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
                StatusChip(label: med['status']?.toString() ?? '', color: _statusColor(med['status'] ?? '')),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (med['patientId'] != null)
                  _InfoPill(icon: Icons.person, text: 'Patient ${med['patientId']}'),
                if (med['details'] != null && (med['details'] as String).isNotEmpty)
                  _InfoPill(icon: Icons.notes, text: med['details'] as String),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(onPressed: onTransfer, icon: const Icon(Icons.swap_horiz), label: const Text('Transférer')),
                const SizedBox(width: 8),
                TextButton.icon(onPressed: onAdminister, icon: const Icon(Icons.verified), label: const Text('Administrer')),
                const SizedBox(width: 8),
                OutlinedButton.icon(onPressed: onHistory, icon: const Icon(Icons.history), label: const Text('Historique')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final onColor = color.computeLuminance() > 0.5 ? Colors.black : Colors.white;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: color.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Text(label.isEmpty ? 'N/A' : label, style: TextStyle(color: onColor, fontWeight: FontWeight.w600)),
    );
  }
}

class _GradientButton extends StatelessWidget {
  const _GradientButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: enabled
              ? [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.secondary]
              : [Colors.grey.shade400, Colors.grey.shade500],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Theme.of(context).colorScheme.primary.withOpacity(0.2), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon, size: 16), const SizedBox(width: 6), Flexible(child: Text(text))],
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.controller, this.maxLines = 1, this.keyboardType});

  final String label;
  final TextEditingController controller;
  final int maxLines;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        decoration: InputDecoration(labelText: label, filled: true, fillColor: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.4)),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(shape: BoxShape.circle, color: colorScheme.primaryContainer.withOpacity(0.4)),
            child: Icon(Icons.inventory_2, color: colorScheme.primary, size: 32),
          ),
          const SizedBox(height: 12),
          const Text('Aucun médicament pour le moment'),
          const SizedBox(height: 8),
          Text('Ajoutez un premier lot pour commencer le suivi', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class AppTheme {
  static const ColorScheme _lightScheme = ColorScheme.light(
    primary: Color(0xFF6BA6FF),
    secondary: Color(0xFF627EEA),
    tertiary: Color(0xFF5ED0FB),
    background: Color(0xFFF7F9FC),
    surface: Colors.white,
  );

  static const ColorScheme _darkScheme = ColorScheme.dark(
    primary: Color(0xFF90C4FF),
    secondary: Color(0xFF6F8FFF),
    tertiary: Color(0xFF4C6FFF),
    background: Color(0xFF0D1A2B),
    surface: Color(0xFF0F1E33),
  );

  static final ThemeData light = ThemeData(
    useMaterial3: true,
    colorScheme: _lightScheme,
    scaffoldBackgroundColor: _lightScheme.background,
    textTheme: GoogleFonts.interTextTheme(),
    appBarTheme: AppBarTheme(
      backgroundColor: _lightScheme.surface,
      foregroundColor: _lightScheme.onSurface,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: _lightScheme.onSurface),
    ),
    cardTheme: CardTheme(
      color: _lightScheme.surface,
      shadowColor: _lightScheme.primary.withOpacity(0.1),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _lightScheme.outlineVariant)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _lightScheme.primary, width: 1.6)),
    ),
  );

  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    colorScheme: _darkScheme,
    scaffoldBackgroundColor: _darkScheme.background,
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: _darkScheme.surface,
      foregroundColor: _darkScheme.onSurface,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.inter(fontSize: 20, fontWeight: FontWeight.w700, color: _darkScheme.onSurface),
    ),
    cardTheme: CardTheme(
      color: _darkScheme.surface,
      shadowColor: _darkScheme.primary.withOpacity(0.24),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _darkScheme.outlineVariant)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _darkScheme.primary, width: 1.6)),
    ),
  );
}
