import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'db/dairy_database.dart';
import 'widgets/qr_scanner_widgets.dart';
import 'services/batch_qr_pdf_service.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
    await DairyDatabase.instance.syncAllFromCloud();
  } catch (_) {}
  await FarmNotificationService.instance.init();
  runApp(const FriendsModernDairyApp());
}

class FriendsModernDairyApp extends StatelessWidget {
  const FriendsModernDairyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Friends Modern Dairy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B4332)),
        useMaterial3: true,
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _activitySub;
  String? _lastSeenActivityId;
  bool _initialActivityLoaded = false;

  final List<Widget> _pages = const [
    DashboardScreen(),
    HerdScreen(),
    MilkFeedScreen(),
    BreedingCalvingScreen(),
    HealthVacScreen(),
    ProfitLossScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _startCloudSyncListener();
  }

  void _startCloudSyncListener() {
    try {
      _activitySub = DairyDatabase.instance.watchActivityFeed(limit: 1).listen((snap) async {
        if (snap.docs.isEmpty) {
          _initialActivityLoaded = true;
          return;
        }
        final doc = snap.docs.first;
        if (!_initialActivityLoaded) {
          _lastSeenActivityId = doc.id;
          _initialActivityLoaded = true;
          return;
        }
        if (doc.id != _lastSeenActivityId) {
          _lastSeenActivityId = doc.id;
          await DairyDatabase.instance.syncAllFromCloud();
          final data = doc.data();
          final summary = (data['summary'] ?? 'Farm record updated').toString();
          final by = (data['updated_by'] ?? 'Partner').toString();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Cloud Sync ($by): $summary'),
                backgroundColor: const Color(0xFF1B4332),
                duration: const Duration(seconds: 4),
              ),
            );
            setState(() {});
          }
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _activitySub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Expanded(child: _pages[_selectedIndex]),
          Container(
            width: double.infinity,
            color: const Color(0xFF1B4332),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.verified, color: Colors.amberAccent, size: 16),
                SizedBox(width: 6),
                Text(
                  'Developer: Mohammad Abid Akhoon',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.pets), label: 'Herd'),
          NavigationDestination(icon: Icon(Icons.water_drop), label: 'Milk/Feed'),
          NavigationDestination(icon: Icon(Icons.favorite), label: 'AI/Calv'),
          NavigationDestination(icon: Icon(Icons.medical_services), label: 'Health'),
          NavigationDestination(icon: Icon(Icons.currency_rupee), label: 'P&L'),
        ],
      ),
    );
  }
}

// 1. DASHBOARD SCREEN
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _summary;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await DairyDatabase.instance.syncAllFromCloud();
    final data = await DairyDatabase.instance.getDashboardSummary();
    if (mounted) setState(() => _summary = data);
  }

  Future<void> _scanAndLookupCow() async {
    final tagId = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrTagScannerPage(title: 'Scan Ear-Tag for Cow Profile')),
    );
    if (tagId == null || tagId.isEmpty || !mounted) return;

    final record = await DairyDatabase.instance.getAnimalFullRecord(tagId);
    if (!mounted) return;

    if (record == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No animal registered with Tag ID "$tagId". Add it in the Herd tab.')),
      );
      return;
    }

    final animal = Map<String, dynamic>.from(record['animal'] as Map);
    final milk = (record['milk'] as List?) ?? [];
    final ai = (record['ai'] as List?) ?? [];
    final meds = (record['meds'] as List?) ?? [];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: const Color(0xFF1B4332),
                  foregroundColor: Colors.white,
                  child: Text(animal['tag_id'].toString().split('-').last),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${animal['tag_id']} — ${animal['name']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('${animal['breed']} | ${animal['status']} | Lactation #${animal['lactation_no']}'),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.qr_code_2, size: 30),
                  onPressed: () => showPrintableQrDialog(
                    ctx,
                    tagId: animal['tag_id'],
                    name: animal['name'],
                    breed: animal['breed'],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            const Text('Recent Milk Yields', style: TextStyle(fontWeight: FontWeight.bold)),
            if (milk.isEmpty)
              const Text('No milk logs yet.')
            else
              ...milk.map((m) => Text('• ${m['date']} (${m['shift']}): ${m['liters']} L (${m['saleable'] == 1 ? "Saleable" : "DO NOT SELL"})')),
            const SizedBox(height: 12),
            const Text('Latest Breeding / AI', style: TextStyle(fontWeight: FontWeight.bold)),
            if (ai.isEmpty)
              const Text('No AI records yet.')
            else
              ...ai.map((a) => Text('• AI: ${a['ai_date']} | PD: ${a['pd_result']} | Calving: ${a['expected_calving_280d']}')),
            const SizedBox(height: 12),
            const Text('Recent Treatments', style: TextStyle(fontWeight: FontWeight.bold)),
            if (meds.isEmpty)
              const Text('No treatments logged.')
            else
              ...meds.map((t) => Text('• ${t['date']}: ${t['diagnosis']} — ${t['medicine_name']} (Safe milk: ${t['safe_milk_date']})')),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _exportAllCSV() async {
    final db = await DairyDatabase.instance.database;
    final tables = ['animals', 'milk_log', 'feed_ration', 'breeding_ai', 'calving_log', 'medicine_treatment', 'vaccination_deworming'];
    final dir = await getTemporaryDirectory();
    List<XFile> files = [];

    for (final t in tables) {
      final rows = await db.query(t);
      if (rows.isEmpty) continue;
      final headers = rows.first.keys.toList();
      final csvData = [headers, ...rows.map((r) => headers.map((h) => r[h]).toList())];
      final csvStr = const ListToCsvConverter().convert(csvData);
      final file = File('${dir.path}/$t.csv');
      await file.writeAsString(csvStr);
      files.add(XFile(file.path));
    }
    if (files.isNotEmpty) {
      await Share.shareXFiles(files, text: 'Friends Modern Dairy Farming - Full Farm Records');
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No records available to export yet.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Friends Modern Dairy'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.cloud_sync),
            tooltip: 'Sync Now Across Devices',
            onPressed: () async {
              await _load();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Synced latest records from cloud.')),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_active),
            tooltip: 'Test Local Push Alerts',
            onPressed: () => FarmNotificationService.instance.showInstantTestNotification(),
          ),
          IconButton(icon: const Icon(Icons.download), tooltip: 'Export CSV', onPressed: _exportAllCSV),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        onPressed: _scanAndLookupCow,
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('Scan Ear-Tag'),
      ),
      body: _summary == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                children: [
                  Row(
                    children: [
                      _kpiCard('Active Herd', '${_summary!['total_animals']}', Colors.green.shade800),
                      const SizedBox(width: 10),
                      _kpiCard('Milking Cows', '${_summary!['milking_cows']}', Colors.teal.shade700),
                      const SizedBox(width: 10),
                      _kpiCard("Today's Milk", '${_summary!['today_milk']} L', Colors.blue.shade800),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text('Recent Partner Updates (Live Cloud Feed)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1B4332))),
                  const SizedBox(height: 6),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: DairyDatabase.instance.watchActivityFeed(limit: 4),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return const Card(
                          child: ListTile(
                            leading: Icon(Icons.cloud_done, color: Color(0xFF1B4332)),
                            title: Text('Cloud Sync Active (4 Devices)'),
                            subtitle: Text('Any update logged on mobile data will appear here live.'),
                          ),
                        );
                      }
                      return Column(
                        children: snapshot.data!.docs.map((doc) {
                          final d = doc.data();
                          return Card(
                            color: Colors.green.shade50,
                            child: ListTile(
                              dense: true,
                              leading: const Icon(Icons.sync, color: Color(0xFF1B4332)),
                              title: Text((d['summary'] ?? 'Record updated').toString()),
                              subtitle: Text('Updated by: ${d['updated_by'] ?? 'Partner'}'),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  const Text('Active Milk Withdrawals (Do Not Sell)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                  const SizedBox(height: 6),
                  if ((_summary!['withdrawals'] as List).isEmpty)
                    const Card(child: ListTile(leading: Icon(Icons.check_circle, color: Colors.green), title: Text('No active antibiotic milk withdrawals')))
                  else
                    ...(_summary!['withdrawals'] as List).map((w) => Card(
                          color: Colors.red.shade50,
                          child: ListTile(
                            leading: const Icon(Icons.warning, color: Colors.red),
                            title: Text('Tag ${w['tag_id']} — ${w['medicine_name']}'),
                            subtitle: Text('Safe to sell milk on: ${w['safe_milk_date']}'),
                          ),
                        )),
                  const SizedBox(height: 18),
                  const Text('Due / Overdue Vaccines & Deworming', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  if ((_summary!['due_vac'] as List).isEmpty)
                    const Card(child: ListTile(leading: Icon(Icons.verified, color: Colors.green), title: Text('All herd vaccinations & deworming up to date')))
                  else
                    ...(_summary!['due_vac'] as List).map((v) => Card(
                          color: Colors.amber.shade50,
                          child: ListTile(
                            leading: const Icon(Icons.vaccines, color: Colors.orange),
                            title: Text('${v['type']}: ${v['product_name']} (${v['tag_or_batch']})'),
                            subtitle: Text('Due Date: ${v['next_due_date']}'),
                          ),
                        )),
                  const SizedBox(height: 18),
                  const Text('Upcoming Confirmed Calvings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  if ((_summary!['upcoming_calving'] as List).isEmpty)
                    const Card(child: ListTile(title: Text('No confirmed pregnancies logged yet')))
                  else
                    ...(_summary!['upcoming_calving'] as List).map((c) => Card(
                          child: ListTile(
                            leading: const Icon(Icons.child_friendly, color: Colors.brown),
                            title: Text('Cow ${c['tag_id']} (Bull: ${c['bull_straw_id']})'),
                            subtitle: Text('Dry-Off: ${c['dry_off_220d']} | Expected Calving: ${c['expected_calving_280d']}'),
                          ),
                        )),
                  const SizedBox(height: 20),
                  Card(
                    color: const Color(0xFFE8F5E9),
                    child: const Padding(
                      padding: EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.engineering, color: Color(0xFF1B4332)),
                          SizedBox(width: 8),
                          Text(
                            'Developer: Mohammad Abid Akhoon',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1B4332),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _kpiCard(String title, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withOpacity(0.3))),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

// 2. HERD REGISTRY SCREEN (With Add, Edit, Delete & Cloud Sync)
class HerdScreen extends StatefulWidget {
  const HerdScreen({super.key});
  @override
  State<HerdScreen> createState() => _HerdScreenState();
}

class _HerdScreenState extends State<HerdScreen> {
  List<Map<String, dynamic>> _animals = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    await DairyDatabase.instance.syncAllFromCloud();
    final db = await DairyDatabase.instance.database;
    final data = await db.query('animals', orderBy: 'tag_id ASC');
    if (mounted) setState(() => _animals = data);
  }

  Future<void> _exportBatchQrPdf() async {
    if (_animals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No animals in herd to print QR tags for.')));
      return;
    }
    await BatchQrPdfService.printOrShareAllEarTags(
      _animals.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
    );
  }

  Future<void> _deleteAnimal(Map<String, dynamic> animal) async {
    final tagId = (animal['tag_id'] ?? '').toString();
    final name = (animal['name'] ?? tagId).toString();
    final category = (animal['category'] ?? 'Animal').toString();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete $category?'),
        content: Text('Remove "$name" (Tag: $tagId) from the herd list? This will also delete its linked milk, breeding, calving, and treatment logs across all 4 phones.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final db = await DairyDatabase.instance.database;
    await db.transaction((txn) async {
      await txn.delete('milk_log', where: 'tag_id = ?', whereArgs: [tagId]);
      await txn.delete('breeding_ai', where: 'tag_id = ?', whereArgs: [tagId]);
      await txn.delete('calving_log', where: 'mother_tag_id = ? OR calf_tag_id = ?', whereArgs: [tagId, tagId]);
      await txn.delete('medicine_treatment', where: 'tag_id = ?', whereArgs: [tagId]);
      await txn.delete('vaccination_deworming', where: 'tag_or_batch = ?', whereArgs: [tagId]);
      await txn.delete('animals', where: 'tag_id = ?', whereArgs: [tagId]);
    });

    await DairyDatabase.instance.deleteRowFromCloud(
      'animals',
      tagId,
      summary: 'Deleted $category $name ($tagId) from Herd',
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted $name ($tagId) from herd list.')),
    );
    await _refresh();
  }

  void _showAnimalDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final oldTagId = existing?['tag_id']?.toString() ?? '';
    final tagCtrl = TextEditingController(text: oldTagId);
    final nameCtrl = TextEditingController(text: existing?['name']?.toString() ?? '');
    final breedCtrl = TextEditingController(text: existing?['breed']?.toString() ?? 'Holstein Friesian');
    final dobCtrl = TextEditingController(text: existing?['dob']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final sireCtrl = TextEditingController(text: existing?['sire_id']?.toString() ?? '');
    final damCtrl = TextEditingController(text: existing?['dam_id']?.toString() ?? '');
    final lactCtrl = TextEditingController(text: '${existing?['lactation_no'] ?? 1}');

    const categories = ['Cow', 'Heifer', 'Calf', 'Bull'];
    const statuses = ['Milking', 'Dry', 'Pregnant', 'Heifer', 'Calf', 'Sick/Isolation', 'Sold'];

    String category = categories.contains(existing?['category']) ? existing!['category'] : 'Cow';
    String status = statuses.contains(existing?['status']) ? existing!['status'] : 'Milking';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(isEdit ? 'Edit Animal ($oldTagId)' : 'Register Animal'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TagIdScanField(controller: tagCtrl, label: 'Ear Tag ID (or Scan New QR)'),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
                TextField(controller: breedCtrl, decoration: const InputDecoration(labelText: 'Breed')),
                DropdownButtonFormField<String>(
                  value: category,
                  items: categories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setDlgState(() => category = v!),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                DropdownButtonFormField<String>(
                  value: status,
                  items: statuses.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setDlgState(() => status = v!),
                  decoration: const InputDecoration(labelText: 'Status'),
                ),
                TextField(controller: dobCtrl, decoration: const InputDecoration(labelText: 'DOB (YYYY-MM-DD)')),
                TextField(controller: sireCtrl, decoration: const InputDecoration(labelText: 'Sire / Bull ID')),
                TextField(controller: damCtrl, decoration: const InputDecoration(labelText: 'Dam / Mother ID')),
                TextField(controller: lactCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Lactation No')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final newTag = tagCtrl.text.trim();
                if (newTag.isEmpty) return;
                final db = await DairyDatabase.instance.database;
                final payload = {
                  'tag_id': newTag,
                  'name': nameCtrl.text.trim(),
                  'breed': breedCtrl.text.trim(),
                  'category': category,
                  'dob': dobCtrl.text.trim(),
                  'sire_id': sireCtrl.text.trim(),
                  'dam_id': damCtrl.text.trim(),
                  'status': status,
                  'lactation_no': int.tryParse(lactCtrl.text) ?? 0,
                };
                if (isEdit) {
                  await db.update('animals', payload, where: 'tag_id = ?', whereArgs: [oldTagId]);
                  if (oldTagId != newTag) {
                    await DairyDatabase.instance.deleteRowFromCloud('animals', oldTagId);
                  }
                } else {
                  await db.insert('animals', payload, conflictAlgorithm: ConflictAlgorithm.replace);
                }
                await DairyDatabase.instance.pushRowToCloud(
                  'animals',
                  newTag,
                  payload,
                  summary: '${isEdit ? "Updated" : "Added"} $category ${payload['name']} ($newTag)',
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _refresh();
              },
              child: Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Herd Registry'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print Batch A4 QR Tag Sheet (PDF)',
            onPressed: _exportBatchQrPdf,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _showAnimalDialog(), child: const Icon(Icons.add)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView.builder(
          padding: const EdgeInsets.only(bottom: 80),
          itemCount: _animals.length,
          itemBuilder: (_, i) {
            final a = _animals[i];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: const Color(0xFF2D6A4F), foregroundColor: Colors.white, child: Text(a['tag_id'].toString().split('-').last)),
                title: Text('${a['tag_id']} — ${a['name']} (${a['breed']})'),
                subtitle: Text('${a['category']} | Status: ${a['status']} | Lactation: ${a['lactation_no']} | DOB: ${a['dob']}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blueGrey),
                      tooltip: 'Edit Animal',
                      onPressed: () => _showAnimalDialog(existing: a),
                    ),
                    IconButton(
                      icon: const Icon(Icons.qr_code_2, color: Color(0xFF1B4332)),
                      tooltip: 'Show Single Ear-Tag QR',
                      onPressed: () => showPrintableQrDialog(
                        context,
                        tagId: a['tag_id'],
                        name: a['name'],
                        breed: a['breed'],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline, color: Colors.red.shade700),
                      tooltip: 'Delete Cow/Calf',
                      onPressed: () => _deleteAnimal(a),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// 3. MILK & FEED SCREEN (With Edit & Cloud Sync)
class MilkFeedScreen extends StatefulWidget {
  const MilkFeedScreen({super.key});
  @override
  State<MilkFeedScreen> createState() => _MilkFeedScreenState();
}

class _MilkFeedScreenState extends State<MilkFeedScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<Map<String, dynamic>> _milkLogs = [];
  List<Map<String, dynamic>> _feedLogs = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _refresh();
  }

  Future<void> _refresh() async {
    await DairyDatabase.instance.syncAllFromCloud();
    final db = await DairyDatabase.instance.database;
    final m = await db.query('milk_log', orderBy: 'id DESC', limit: 50);
    final f = await db.query('feed_ration', orderBy: 'id DESC', limit: 50);
    if (mounted) setState(() { _milkLogs = m; _feedLogs = f; });
  }

  void _showMilkDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final dateCtrl = TextEditingController(text: existing?['date']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final tagCtrl = TextEditingController(text: existing?['tag_id']?.toString() ?? '');
    final litersCtrl = TextEditingController(text: existing != null ? '${existing['liters']}' : '');
    final fatCtrl = TextEditingController(text: existing != null ? '${existing['fat']}' : '4.0');
    final snfCtrl = TextEditingController(text: existing != null ? '${existing['snf']}' : '8.5');
    String shift = (existing?['shift'] == 'Evening') ? 'Evening' : 'Morning';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(isEdit ? 'Edit Milk Entry' : 'Log Daily Milk'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
                TagIdScanField(controller: tagCtrl, label: 'Cow Tag ID'),
                DropdownButtonFormField<String>(
                  value: shift,
                  items: ['Morning', 'Evening'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setDlgState(() => shift = v!),
                  decoration: const InputDecoration(labelText: 'Shift'),
                ),
                TextField(controller: litersCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Yield (Liters)')),
                TextField(controller: fatCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Fat %')),
                TextField(controller: snfCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'SNF %')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (tagCtrl.text.trim().isEmpty) return;
                final logDate = dateCtrl.text.trim().isEmpty ? DateFormat('yyyy-MM-dd').format(DateTime.now()) : dateCtrl.text.trim();
                final tag = tagCtrl.text.trim();
                final blocked = await DairyDatabase.instance.hasActiveWithdrawal(tag, logDate);
                final db = await DairyDatabase.instance.database;
                final liters = double.tryParse(litersCtrl.text) ?? 0.0;
                final payload = {
                  'date': logDate,
                  'shift': shift,
                  'tag_id': tag,
                  'liters': liters,
                  'fat': double.tryParse(fatCtrl.text) ?? 0.0,
                  'snf': double.tryParse(snfCtrl.text) ?? 0.0,
                  'saleable': blocked ? 0 : 1,
                  'notes': blocked ? 'AUTO-BLOCKED: Active medicine withdrawal' : 'Normal',
                };
                int rowId;
                if (isEdit) {
                  rowId = existing['id'] as int;
                  await db.update('milk_log', payload, where: 'id = ?', whereArgs: [rowId]);
                } else {
                  rowId = await db.insert('milk_log', payload);
                }
                await DairyDatabase.instance.pushRowToCloud(
                  'milk_log',
                  rowId.toString(),
                  {'id': rowId, ...payload},
                  summary: '${isEdit ? "Updated" : "Logged"} $liters L ($shift) for $tag',
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _refresh();
              },
              child: Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFeedDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final dateCtrl = TextEditingController(text: existing?['date']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final grpCtrl = TextEditingController(text: existing?['group_or_tag']?.toString() ?? 'Milking Group');
    final greenCtrl = TextEditingController(text: existing != null ? '${existing['green_fodder_kg']}' : '25');
    final dryCtrl = TextEditingController(text: existing != null ? '${existing['dry_fodder_kg']}' : '6');
    final concCtrl = TextEditingController(text: existing != null ? '${existing['concentrate_kg']}' : '5.5');
    final minCtrl = TextEditingController(text: existing != null ? '${existing['mineral_gm']}' : '50');
    final suppCtrl = TextEditingController(text: existing?['supplement']?.toString() ?? 'Fortigrain + Homemade Mix');
    final costCtrl = TextEditingController(text: existing != null ? '${existing['cost_inr']}' : '350');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit Feed & Ration' : 'Log Feed & Ration'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
              TagIdScanField(controller: grpCtrl, label: 'Group or Scan Cow Tag ID'),
              TextField(controller: greenCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Green Fodder (kg)')),
              TextField(controller: dryCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Dry Fodder (kg)')),
              TextField(controller: concCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Concentrate Mix (kg)')),
              TextField(controller: minCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Mineral Mix (g)')),
              TextField(controller: suppCtrl, decoration: const InputDecoration(labelText: 'Supplements / Herbal Tonic')),
              TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Cost (INR)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final logDate = dateCtrl.text.trim().isEmpty ? DateFormat('yyyy-MM-dd').format(DateTime.now()) : dateCtrl.text.trim();
              final db = await DairyDatabase.instance.database;
              final cost = double.tryParse(costCtrl.text) ?? 0;
              final payload = {
                'date': logDate,
                'group_or_tag': grpCtrl.text.trim(),
                'green_fodder_kg': double.tryParse(greenCtrl.text) ?? 0,
                'dry_fodder_kg': double.tryParse(dryCtrl.text) ?? 0,
                'concentrate_kg': double.tryParse(concCtrl.text) ?? 0,
                'mineral_gm': double.tryParse(minCtrl.text) ?? 0,
                'supplement': suppCtrl.text.trim(),
                'cost_inr': cost,
              };
              int rowId;
              if (isEdit) {
                rowId = existing['id'] as int;
                await db.update('feed_ration', payload, where: 'id = ?', whereArgs: [rowId]);
              } else {
                rowId = await db.insert('feed_ration', payload);
              }
              await DairyDatabase.instance.pushRowToCloud(
                'feed_ration',
                rowId.toString(),
                {'id': rowId, ...payload},
                summary: '${isEdit ? "Updated" : "Logged"} feed for ${payload['group_or_tag']} (₹$cost)',
              );
              if (ctx.mounted) Navigator.pop(ctx);
              _refresh();
            },
            child: Text(isEdit ? 'Update' : 'Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Milk & Feeding'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        bottom: TabBar(controller: _tabCtrl, labelColor: Colors.white, unselectedLabelColor: Colors.white70, tabs: const [Tab(text: 'Milk Log'), Tab(text: 'Feed & Ration')]),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _tabCtrl.index == 0 ? _showMilkDialog() : _showFeedDialog(),
        child: const Icon(Icons.add),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: _milkLogs.length,
            itemBuilder: (_, i) {
              final m = _milkLogs[i];
              final saleable = m['saleable'] == 1;
              return Card(
                color: saleable ? null : Colors.red.shade50,
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: ListTile(
                  title: Text('${m['date']} (${m['shift']}) — ${m['tag_id']}: ${m['liters']} L'),
                  subtitle: Text('Fat: ${m['fat']}% | SNF: ${m['snf']}% | ${saleable ? "Saleable" : "DO NOT SELL"}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blueGrey),
                    tooltip: 'Edit Milk Entry',
                    onPressed: () => _showMilkDialog(existing: m),
                  ),
                ),
              );
            },
          ),
          ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: _feedLogs.length,
            itemBuilder: (_, i) {
              final f = _feedLogs[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: ListTile(
                  title: Text('${f['date']} — ${f['group_or_tag']} (₹${f['cost_inr']})'),
                  subtitle: Text('Green: ${f['green_fodder_kg']}kg | Dry: ${f['dry_fodder_kg']}kg | Conc: ${f['concentrate_kg']}kg | ${f['supplement']}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blueGrey),
                    tooltip: 'Edit Feed Entry',
                    onPressed: () => _showFeedDialog(existing: f),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// 4. BREEDING, AI & CALVING SCREEN (With Edit & Cloud Sync)
class BreedingCalvingScreen extends StatefulWidget {
  const BreedingCalvingScreen({super.key});
  @override
  State<BreedingCalvingScreen> createState() => _BreedingCalvingScreenState();
}

class _BreedingCalvingScreenState extends State<BreedingCalvingScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<Map<String, dynamic>> _aiLogs = [];
  List<Map<String, dynamic>> _calvingLogs = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _refresh();
  }

  Future<void> _refresh() async {
    await DairyDatabase.instance.syncAllFromCloud();
    final db = await DairyDatabase.instance.database;
    final ai = await db.query('breeding_ai', orderBy: 'id DESC');
    final calv = await db.query('calving_log', orderBy: 'id DESC');
    if (mounted) setState(() { _aiLogs = ai; _calvingLogs = calv; });
  }

  void _showAIDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final tagCtrl = TextEditingController(text: existing?['tag_id']?.toString() ?? '');
    final aiDateCtrl = TextEditingController(text: existing?['ai_date']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final bullCtrl = TextEditingController(text: existing?['bull_straw_id']?.toString() ?? '');
    final techCtrl = TextEditingController(text: existing?['technician']?.toString() ?? 'Dr. Abid');
    const pdOptions = ['Pending', 'Positive', 'Negative'];
    String pdResult = pdOptions.contains(existing?['pd_result']) ? existing!['pd_result'] : 'Pending';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(isEdit ? 'Edit AI Record' : 'Record AI & Schedule Alerts'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TagIdScanField(controller: tagCtrl, label: 'Cow Tag ID'),
                TextField(controller: aiDateCtrl, decoration: const InputDecoration(labelText: 'AI Date (YYYY-MM-DD)')),
                TextField(controller: bullCtrl, decoration: const InputDecoration(labelText: 'Bull / Semen Straw ID')),
                TextField(controller: techCtrl, decoration: const InputDecoration(labelText: 'Veterinarian / Technician')),
                DropdownButtonFormField<String>(
                  value: pdResult,
                  items: pdOptions.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setDlgState(() => pdResult = v!),
                  decoration: const InputDecoration(labelText: 'PD Result'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final tag = tagCtrl.text.trim();
                if (tag.isEmpty) return;
                final aiDt = DateTime.tryParse(aiDateCtrl.text.trim()) ?? DateTime.now();
                final fmt = DateFormat('yyyy-MM-dd');
                final db = await DairyDatabase.instance.database;
                final payload = {
                  'tag_id': tag,
                  'heat_date': fmt.format(aiDt),
                  'ai_date': fmt.format(aiDt),
                  'bull_straw_id': bullCtrl.text.trim(),
                  'technician': techCtrl.text.trim(),
                  'heat_check_21d': fmt.format(aiDt.add(const Duration(days: 21))),
                  'pd_check_60d': fmt.format(aiDt.add(const Duration(days: 60))),
                  'pd_result': pdResult,
                  'dry_off_220d': fmt.format(aiDt.add(const Duration(days: 220))),
                  'expected_calving_280d': fmt.format(aiDt.add(const Duration(days: 280))),
                };
                int rowId;
                if (isEdit) {
                  rowId = existing['id'] as int;
                  await db.update('breeding_ai', payload, where: 'id = ?', whereArgs: [rowId]);
                } else {
                  rowId = await db.insert('breeding_ai', payload);
                }
                await DairyDatabase.instance.pushRowToCloud(
                  'breeding_ai',
                  rowId.toString(),
                  {'id': rowId, ...payload},
                  summary: '${isEdit ? "Updated" : "Logged"} AI for $tag (PD: $pdResult)',
                );
                if (pdResult == 'Positive') {
                  await db.update('animals', {'status': 'Pregnant'}, where: 'tag_id = ?', whereArgs: [tag]);
                  await DairyDatabase.instance.pushRowToCloud('animals', tag, {'tag_id': tag, 'status': 'Pregnant'});
                }
                await FarmNotificationService.instance.scheduleBreedingMilestones(
                  baseId: rowId,
                  tagId: tag,
                  aiDate: aiDt,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(isEdit ? 'AI record updated & synced.' : 'AI saved, synced & local notifications scheduled.')),
                  );
                }
                _refresh();
              },
              child: Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showCalvingDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final motherCtrl = TextEditingController(text: existing?['mother_tag_id']?.toString() ?? '');
    final dateCtrl = TextEditingController(text: existing?['calving_date']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final calfTagCtrl = TextEditingController(text: existing?['calf_tag_id']?.toString() ?? '');
    final calfNameCtrl = TextEditingController();
    final weightCtrl = TextEditingController(text: existing != null ? '${existing['birth_weight_kg']}' : '35');
    String gender = (existing?['calf_gender'] == 'Male') ? 'Male' : 'Female';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(isEdit ? 'Edit Calving Record' : 'Record Calving & Register Calf'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TagIdScanField(controller: motherCtrl, label: 'Mother Tag ID'),
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Calving Date (YYYY-MM-DD)')),
                TagIdScanField(controller: calfTagCtrl, label: 'New Calf Tag ID (or Scan Tag)'),
                if (!isEdit)
                  TextField(controller: calfNameCtrl, decoration: const InputDecoration(labelText: 'New Calf Name')),
                DropdownButtonFormField<String>(
                  value: gender,
                  items: ['Female', 'Male'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setDlgState(() => gender = v!),
                  decoration: const InputDecoration(labelText: 'Calf Gender'),
                ),
                TextField(controller: weightCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Birth Weight (kg)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final motherTag = motherCtrl.text.trim();
                final calfTag = calfTagCtrl.text.trim();
                if (motherTag.isEmpty || calfTag.isEmpty) return;
                final db = await DairyDatabase.instance.database;
                final payload = {
                  'mother_tag_id': motherTag,
                  'calving_date': dateCtrl.text.trim(),
                  'calf_tag_id': calfTag,
                  'calf_gender': gender,
                  'birth_weight_kg': double.tryParse(weightCtrl.text) ?? 32.0,
                  'calving_ease': existing?['calving_ease'] ?? 'Normal',
                  'colostrum_fed': existing?['colostrum_fed'] ?? 1,
                };
                int rowId;
                if (isEdit) {
                  rowId = existing['id'] as int;
                  await db.update('calving_log', payload, where: 'id = ?', whereArgs: [rowId]);
                } else {
                  rowId = await db.insert('calving_log', payload);
                  final calfPayload = {
                    'tag_id': calfTag,
                    'name': calfNameCtrl.text.trim().isEmpty ? 'Calf-$calfTag' : calfNameCtrl.text.trim(),
                    'breed': 'Holstein Friesian',
                    'category': 'Calf',
                    'dob': dateCtrl.text.trim(),
                    'dam_id': motherTag,
                    'status': 'Calf',
                    'lactation_no': 0,
                  };
                  await db.insert('animals', calfPayload, conflictAlgorithm: ConflictAlgorithm.replace);
                  await DairyDatabase.instance.pushRowToCloud('animals', calfTag, calfPayload);
                  await db.rawUpdate("UPDATE animals SET status = 'Milking', lactation_no = lactation_no + 1 WHERE tag_id = ?", [motherTag]);
                  await DairyDatabase.instance.pushRowToCloud('animals', motherTag, {'tag_id': motherTag, 'status': 'Milking'});
                }
                await DairyDatabase.instance.pushRowToCloud(
                  'calving_log',
                  rowId.toString(),
                  {'id': rowId, ...payload},
                  summary: '${isEdit ? "Updated" : "Logged"} calving: Mother $motherTag -> Calf $calfTag ($gender)',
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _refresh();
              },
              child: Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Breeding, AI & Calving'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        bottom: TabBar(controller: _tabCtrl, labelColor: Colors.white, unselectedLabelColor: Colors.white70, tabs: const [Tab(text: 'AI & Due Dates'), Tab(text: 'Calving Log')]),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _tabCtrl.index == 0 ? _showAIDialog() : _showCalvingDialog(),
        child: const Icon(Icons.add),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: _aiLogs.length,
            itemBuilder: (_, i) {
              final a = _aiLogs[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Cow ${a['tag_id']} — AI Date: ${a['ai_date']} (Straw: ${a['bull_straw_id']})', style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('21d Heat Check: ${a['heat_check_21d']} | 60d PD: ${a['pd_check_60d']} (${a['pd_result']})'),
                            Text('Dry-Off (220d): ${a['dry_off_220d']} | Expected Calving (280d): ${a['expected_calving_280d']}', style: const TextStyle(color: Color(0xFF1B4332), fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blueGrey),
                        tooltip: 'Edit AI Record',
                        onPressed: () => _showAIDialog(existing: a),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: _calvingLogs.length,
            itemBuilder: (_, i) {
              final c = _calvingLogs[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text('Mother: ${c['mother_tag_id']} -> Calf: ${c['calf_tag_id']} (${c['calf_gender']})'),
                  subtitle: Text('Date: ${c['calving_date']} | Birth Wt: ${c['birth_weight_kg']} kg'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blueGrey),
                    tooltip: 'Edit Calving Record',
                    onPressed: () => _showCalvingDialog(existing: c),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// 5. HEALTH, MEDICINE, VACCINATION & DEWORMING SCREEN (With Edit & Cloud Sync)
class HealthVacScreen extends StatefulWidget {
  const HealthVacScreen({super.key});
  @override
  State<HealthVacScreen> createState() => _HealthVacScreenState();
}

class _HealthVacScreenState extends State<HealthVacScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<Map<String, dynamic>> _meds = [];
  List<Map<String, dynamic>> _vacs = [];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _refresh();
  }

  Future<void> _refresh() async {
    await DairyDatabase.instance.syncAllFromCloud();
    final db = await DairyDatabase.instance.database;
    final m = await db.query('medicine_treatment', orderBy: 'id DESC');
    final v = await db.query('vaccination_deworming', orderBy: 'next_due_date ASC');
    if (mounted) setState(() { _meds = m; _vacs = v; });
  }

  void _showMedicineDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final dateCtrl = TextEditingController(text: existing?['date']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final tagCtrl = TextEditingController(text: existing?['tag_id']?.toString() ?? '');
    final sympCtrl = TextEditingController(text: existing?['symptoms']?.toString() ?? '');
    final diagCtrl = TextEditingController(text: existing?['diagnosis']?.toString() ?? '');
    final medCtrl = TextEditingController(text: existing?['medicine_name']?.toString() ?? '');
    final doseCtrl = TextEditingController(text: existing?['dosage']?.toString() ?? '');
    final costCtrl = TextEditingController(text: existing != null ? '${existing['cost_inr']}' : '250');
    final withCtrl = TextEditingController(text: existing != null ? '${existing['withdrawal_days']}' : '0');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit ? 'Edit Treatment Entry' : 'Log Medicine & Withdrawal'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Treatment Date (YYYY-MM-DD)')),
              TagIdScanField(controller: tagCtrl, label: 'Animal Tag ID'),
              TextField(controller: sympCtrl, decoration: const InputDecoration(labelText: 'Clinical Symptoms')),
              TextField(controller: diagCtrl, decoration: const InputDecoration(labelText: 'Diagnosis')),
              TextField(controller: medCtrl, decoration: const InputDecoration(labelText: 'Medicine / Herbal Formula')),
              TextField(controller: doseCtrl, decoration: const InputDecoration(labelText: 'Dosage & Route')),
              TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Medicine Cost (INR)')),
              TextField(controller: withCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Milk Withdrawal Days (0 if herbal)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final tag = tagCtrl.text.trim();
              if (tag.isEmpty) return;
              final baseDt = DateTime.tryParse(dateCtrl.text.trim()) ?? DateTime.now();
              final fmt = DateFormat('yyyy-MM-dd');
              final wDays = int.tryParse(withCtrl.text) ?? 0;
              final safeDate = baseDt.add(Duration(days: wDays));
              final db = await DairyDatabase.instance.database;
              final payload = {
                'date': fmt.format(baseDt),
                'tag_id': tag,
                'symptoms': sympCtrl.text.trim(),
                'diagnosis': diagCtrl.text.trim(),
                'medicine_name': medCtrl.text.trim(),
                'dosage': doseCtrl.text.trim(),
                'cost_inr': double.tryParse(costCtrl.text) ?? 0,
                'withdrawal_days': wDays,
                'safe_milk_date': fmt.format(safeDate),
              };
              int rowId;
              if (isEdit) {
                rowId = existing['id'] as int;
                await db.update('medicine_treatment', payload, where: 'id = ?', whereArgs: [rowId]);
              } else {
                rowId = await db.insert('medicine_treatment', payload);
              }
              await DairyDatabase.instance.pushRowToCloud(
                'medicine_treatment',
                rowId.toString(),
                {'id': rowId, ...payload},
                summary: '${isEdit ? "Updated" : "Logged"} treatment for $tag: ${payload['medicine_name']}',
              );
              if (wDays > 0) {
                await FarmNotificationService.instance.scheduleWithdrawalClearReminder(
                  baseId: rowId,
                  tagId: tag,
                  medicineName: medCtrl.text.trim(),
                  safeMilkDate: safeDate,
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
              _refresh();
            },
            child: Text(isEdit ? 'Update' : 'Save'),
          ),
        ],
      ),
    );
  }

  void _showVacDialog({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final dateCtrl = TextEditingController(text: existing?['date_given']?.toString() ?? DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final targetCtrl = TextEditingController(text: existing?['tag_or_batch']?.toString() ?? 'All Herd');
    final prodCtrl = TextEditingController(text: existing?['product_name']?.toString() ?? 'FMD + HS + BQ');
    final batchCtrl = TextEditingController(text: existing?['batch_no']?.toString() ?? '');
    final costCtrl = TextEditingController(text: existing != null ? '${existing['cost_inr']}' : '400');
    final intervalCtrl = TextEditingController(text: existing != null ? '${existing['interval_days']}' : '180');
    String type = (existing?['type'] == 'Deworming') ? 'Deworming' : 'Vaccination';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(isEdit ? 'Edit Vaccine / Deworming' : 'Log Vaccination / Deworming'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  items: ['Vaccination', 'Deworming'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                  onChanged: (v) => setDlgState(() {
                    type = v!;
                    if (!isEdit) {
                      intervalCtrl.text = v == 'Deworming' ? '90' : '180';
                    }
                  }),
                  decoration: const InputDecoration(labelText: 'Type'),
                ),
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date Given (YYYY-MM-DD)')),
                TagIdScanField(controller: targetCtrl, label: 'Tag ID or Herd Group'),
                TextField(controller: prodCtrl, decoration: const InputDecoration(labelText: 'Vaccine / Dewormer Name')),
                TextField(controller: batchCtrl, decoration: const InputDecoration(labelText: 'Batch Number')),
                TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Cost (INR)')),
                TextField(controller: intervalCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Next Booster Interval (Days)')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final givenDt = DateTime.tryParse(dateCtrl.text.trim()) ?? DateTime.now();
                final fmt = DateFormat('yyyy-MM-dd');
                final days = int.tryParse(intervalCtrl.text) ?? 180;
                final dueDate = givenDt.add(Duration(days: days));
                final db = await DairyDatabase.instance.database;
                final payload = {
                  'date_given': fmt.format(givenDt),
                  'tag_or_batch': targetCtrl.text.trim(),
                  'type': type,
                  'product_name': prodCtrl.text.trim(),
                  'batch_no': batchCtrl.text.trim(),
                  'cost_inr': double.tryParse(costCtrl.text) ?? 0,
                  'interval_days': days,
                  'next_due_date': fmt.format(dueDate),
                };
                int rowId;
                if (isEdit) {
                  rowId = existing['id'] as int;
                  await db.update('vaccination_deworming', payload, where: 'id = ?', whereArgs: [rowId]);
                } else {
                  rowId = await db.insert('vaccination_deworming', payload);
                }
                await DairyDatabase.instance.pushRowToCloud(
                  'vaccination_deworming',
                  rowId.toString(),
                  {'id': rowId, ...payload},
                  summary: '${isEdit ? "Updated" : "Logged"} $type (${payload['product_name']}) for ${payload['tag_or_batch']}',
                );
                await FarmNotificationService.instance.scheduleHealthDueReminder(
                  baseId: rowId,
                  type: type,
                  productName: prodCtrl.text.trim(),
                  target: targetCtrl.text.trim(),
                  dueDate: dueDate,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _refresh();
              },
              child: Text(isEdit ? 'Update' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health, Medicine & Vaccines'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        bottom: TabBar(controller: _tabCtrl, labelColor: Colors.white, unselectedLabelColor: Colors.white70, tabs: const [Tab(text: 'Treatments'), Tab(text: 'Vaccine / Deworm')]),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _tabCtrl.index == 0 ? _showMedicineDialog() : _showVacDialog(),
        child: const Icon(Icons.add),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: _meds.length,
            itemBuilder: (_, i) {
              final m = _meds[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text('${m['date']} — Tag ${m['tag_id']}: ${m['diagnosis']} (₹${m['cost_inr']})'),
                  subtitle: Text('Rx: ${m['medicine_name']} (${m['dosage']})
Safe Milk Date: ${m['safe_milk_date']}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blueGrey),
                    tooltip: 'Edit Treatment Entry',
                    onPressed: () => _showMedicineDialog(existing: m),
                  ),
                ),
              );
            },
          ),
          ListView.builder(
            padding: const EdgeInsets.only(bottom: 80),
            itemCount: _vacs.length,
            itemBuilder: (_, i) {
              final v = _vacs[i];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: ListTile(
                  title: Text('${v['type']}: ${v['product_name']} (${v['tag_or_batch']}) — ₹${v['cost_inr']}'),
                  subtitle: Text('Given: ${v['date_given']} | Next Due: ${v['next_due_date']}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blueGrey),
                    tooltip: 'Edit Vaccine/Deworm Entry',
                    onPressed: () => _showVacDialog(existing: v),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// 6. DAILY & MONTHLY PROFIT & LOSS (P&L) SCREEN
class ProfitLossScreen extends StatefulWidget {
  const ProfitLossScreen({super.key});
  @override
  State<ProfitLossScreen> createState() => _ProfitLossScreenState();
}

class _ProfitLossScreenState extends State<ProfitLossScreen> {
  String _period = 'This Month';
  Map<String, dynamic>? _report;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _getStartDate() {
    final now = DateTime.now();
    final fmt = DateFormat('yyyy-MM-dd');
    if (_period == 'Today') return fmt.format(now);
    if (_period == 'Last 7 Days') return fmt.format(now.subtract(const Duration(days: 7)));
    if (_period == 'This Month') return fmt.format(DateTime(now.year, now.month, 1));
    return '2000-01-01';
  }

  Future<void> _load() async {
    await DairyDatabase.instance.syncAllFromCloud();
    final data = await DairyDatabase.instance.getProfitLossReport(_getStartDate());
    if (mounted) setState(() => _report = data);
  }

  void _editMilkRateDialog() {
    final rateCtrl = TextEditingController(text: '${_report?['rate'] ?? 55.0}');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set Milk Sale Rate (₹ / Liter)'),
        content: TextField(
          controller: rateCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Selling Price per Liter (INR)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final r = double.tryParse(rateCtrl.text) ?? 55.0;
              await DairyDatabase.instance.setMilkRate(r);
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final netProfit = (_report?['net_profit'] ?? 0.0) as double;
    final isProfit = netProfit >= 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Farm Profit & Loss'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit Milk Rate (₹/L)',
            onPressed: _editMilkRateDialog,
          ),
        ],
      ),
      body: _report == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Today', label: Text('Today')),
                    ButtonSegment(value: 'Last 7 Days', label: Text('7 Days')),
                    ButtonSegment(value: 'This Month', label: Text('Month')),
                    ButtonSegment(value: 'All Time', label: Text('All')),
                  ],
                  selected: {_period},
                  onSelectionChanged: (s) {
                    setState(() => _period = s.first);
                    _load();
                  },
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isProfit ? Colors.green.shade50 : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: isProfit ? Colors.green.shade400 : Colors.red.shade400),
                  ),
                  child: Column(
                    children: [
                      Text('NET OPERATING ${isProfit ? "PROFIT" : "LOSS"} ($_period)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(
                        '₹${netProfit.toStringAsFixed(0)}',
                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: isProfit ? Colors.green.shade900 : Colors.red.shade900),
                      ),
                      const SizedBox(height: 4),
                      Text('Milk Rate: ₹${_report!['rate']}/L  |  Production Cost: ₹${(_report!['cost_per_liter'] as double).toStringAsFixed(1)}/L', style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.water_drop, color: Colors.blue),
                        title: const Text('Saleable Milk Revenue'),
                        subtitle: Text('${_report!['saleable_milk']} L sold (${_report!['discarded_milk']} L blocked due to withdrawal)'),
                        trailing: Text('+ ₹${(_report!['revenue'] as double).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 15)),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.grass, color: Colors.orange),
                        title: const Text('Feed & Ration Cost'),
                        trailing: Text('- ₹${(_report!['feed_cost'] as double).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 15)),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.medical_services, color: Colors.purple),
                        title: const Text('Medicine, Vaccine & Deworming Cost'),
                        trailing: Text('- ₹${(_report!['med_cost'] as double).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red, fontSize: 15)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Recent Daily Breakdown (Milk Revenue vs. Feed)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                if ((_report!['daily_breakdown'] as List).isEmpty)
                  const Card(child: ListTile(title: Text('No milk/feed records in this date range yet.')))
                else
                  ...(_report!['daily_breakdown'] as List).map((row) {
                    final double rev = (row['saleable_liters'] as num).toDouble() * (_report!['rate'] as double);
                    final double feed = (row['feed_cost'] as num).toDouble();
                    final double diff = rev - feed;
                    return Card(
                      child: ListTile(
                        title: Text('${row['date']} — ${row['saleable_liters']} L Saleable'),
                        subtitle: Text('Rev: ₹${rev.toStringAsFixed(0)} | Feed: ₹${feed.toStringAsFixed(0)}'),
                        trailing: Text(
                          '${diff >= 0 ? "+" : ""}₹${diff.toStringAsFixed(0)}',
                          style: TextStyle(fontWeight: FontWeight.bold, color: diff >= 0 ? Colors.green.shade800 : Colors.red),
                        ),
                      ),
                    );
                  }),
              ],
            ),
    );
  }
}
