import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() {
  runApp(const MedTraceApp());
}

class MedTraceApp extends StatelessWidget {
  const MedTraceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Traçabilité des médicaments',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MedicationListScreen(),
    );
  }
}

class MedicationListScreen extends StatefulWidget {
  const MedicationListScreen({super.key});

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
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(successMessage)));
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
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
    return Scaffold(
      appBar: AppBar(title: const Text('Traçabilité des médicaments')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter'),
                  onPressed: () => _showAddDialog(context),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text('Rafraîchir'),
                  onPressed: _loadMedications,
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _medications.length,
                    itemBuilder: (context, index) {
                      final med = _medications[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        child: ListTile(
                          title: Text('${med['medId']} — ${med['status']}'),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Propriétaire : ${med['owner']}'),
                              if (med['patientId'] != null) Text('Patient : ${med['patientId']}'),
                              if (med['details'] != null && (med['details'] as String).isNotEmpty)
                                Text('Détails : ${med['details']}'),
                            ],
                          ),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) => _handleAction(value, med),
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'transfer', child: Text('Transférer')),
                              PopupMenuItem(value: 'administer', child: Text('Administrer')),
                              PopupMenuItem(value: 'history', child: Text('Historique')),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _handleAction(String value, Map<String, dynamic> med) {
    switch (value) {
      case 'transfer':
        _showTransferDialog(context, med);
        break;
      case 'administer':
        _updateStatus(med['medId'] as String, 'administered', med['owner'] as String);
        break;
      case 'history':
        _showHistoryDialog(med['medId'] as String);
        break;
    }
  }

  Future<void> _showAddDialog(BuildContext context) async {
    final medIdController = TextEditingController();
    final ownerController = TextEditingController();
    final detailsController = TextEditingController();
    final patientIdController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un médicament'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: medIdController, decoration: const InputDecoration(labelText: 'Identifiant')), 
              TextField(controller: ownerController, decoration: const InputDecoration(labelText: 'Propriétaire')),
              TextField(controller: patientIdController, decoration: const InputDecoration(labelText: 'ID patient (optionnel)')),
              TextField(controller: detailsController, decoration: const InputDecoration(labelText: 'Détails (optionnel)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              _addMedication(
                medIdController.text.trim(),
                ownerController.text.trim(),
                detailsController.text.trim(),
                patientIdController.text.trim(),
              );
              Navigator.of(context).pop();
            },
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }

  Future<void> _showTransferDialog(BuildContext context, Map<String, dynamic> med) async {
    final toOwnerController = TextEditingController();
    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Transférer ${med['medId']}'),
        content: TextField(controller: toOwnerController, decoration: const InputDecoration(labelText: 'Nouveau propriétaire')),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              _transferMedication(med['medId'] as String, med['owner'] as String, toOwnerController.text.trim());
              Navigator.of(context).pop();
            },
            child: const Text('Transférer'),
          ),
        ],
      ),
    );
  }

  Future<void> _showHistoryDialog(String medId) async {
    final history = await _fetchHistory(medId);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Historique $medId'),
        content: SizedBox(
          width: 420,
          child: history.isEmpty
              ? const Text('Aucun événement enregistré')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: history.length,
                  itemBuilder: (context, index) {
                    final item = history[index] as Map<String, dynamic>;
                    return ListTile(
                      title: Text(item['action'] ?? ''),
                      subtitle: Text('${item['status'] ?? ''}\n${item['occurredAt'] ?? ''}'),
                      isThreeLine: true,
                      trailing: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('De: ${item['fromOwner'] ?? '-'}'),
                          Text('À: ${item['toOwner'] ?? '-'}'),
                        ],
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fermer')),
        ],
      ),
    );
  }
}
