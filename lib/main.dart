import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'db/dairy_database.dart';
import 'widgets/qr_scanner_widgets.dart';
import 'services/batch_qr_pdf_service.dart';
import 'services/notification_service.dart';

const String kDeveloperFootnote = 'Application developed by Mohammad Abid';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B4332),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class DeveloperFootnoteBanner extends StatelessWidget {
  const DeveloperFootnoteBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 8),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFA5D6A7)),
          ),
          child: const Text(
            kDeveloperFootnote,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1B4332),
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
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

  final List<Widget> _pages = const [
    DashboardScreen(),
    HerdScreen(),
    MilkFeedScreen(),
    BreedingCalvingScreen(),
    HealthVacScreen(),
    ProfitLossScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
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
    final data = await DairyDatabase.instance.getDashboardSummary();
    if (mounted) setState(() => _summary = data);
  }

  Future<void> _scanAndLookupCow() async {
    final tagId = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const QrTagScannerPage(title: 'Scan Ear-Tag for Cow Profile'),
      ),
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

    final animal = record['animal'] as Map<String, dynamic>;
    final milk = record['milk'] as List>;
    final ai = record['ai'] as List>;
    final meds = record['meds'] as List>;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${animal['name']} (${animal['tag_id']})',
              style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text('Breed: ${animal['breed']}  •  Category: ${animal['category']}  •  Status: ${animal['status']}'),
            Text('DOB: ${animal['dob']}  •  Lactation: ${animal['lactation_no']}'),
            const Divider(height: 24),
            Text('Recent Milk Logs: ${milk.length} entries'),
            if (milk.isNotEmpty)
              Text('Latest Milk: ${milk.first['date']} (${milk.first['shift']}) - ${milk.first['liters']} L'),
            const SizedBox(height: 8),
            Text('Breeding / AI Records: ${ai.length}'),
            if (ai.isNotEmpty)
              Text('Latest AI: ${ai.first['ai_date']} (Bull: ${ai.first['bull_straw_id'] ?? '-'})'),
            const SizedBox(height: 8),
            Text('Health / Deworming / Vaccination Logs: ${meds.length}'),
            if (meds.isNotEmpty)
              Text('Latest Treatment: ${meds.first['date']} - ${meds.first['medicine_or_vaccine']}'),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Friends Modern Dairy'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            tooltip: 'Scan Cow QR Tag',
            onPressed: _scanAndLookupCow,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: s == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1B4332), Color(0xFF2D6A4F)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.16),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.agriculture, color: Colors.white, size: 32),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Srinagar Dairy Operations',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Offline Herd, Milk, Breeding, Health & P&L',
                                style: TextStyle(color: Color(0xFFD8F3DC), fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _scanAndLookupCow,
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan Ear-Tag QR Code (Instant Lookup)'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: const Color(0xFF2D6A4F),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 1.35,
                    children: [
                      _statCard('Active Herd', '${s['activeAnimals']} Animals', Icons.pets, Colors.teal),
                      _statCard('Today Milk', '${(s['todayMilk'] as double).toStringAsFixed(1)} L', Icons.water_drop, Colors.blue),
                      _statCard('Milking Cows', '${s['milkingCows']}', Icons.check_circle, Colors.green),
                      _statCard('Active Withdrawals', '${s['withdrawals']}', Icons.warning_amber, Colors.orange),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.notifications_active, color: Color(0xFF1B4332)),
                      title: const Text('Offline Daily Farm Reminders'),
                      subtitle: const Text(
                        '8:00 AM daily alerts for Calving, Dry-off, Heat/PD, Vaccination/Deworming & Safe Milk Date.',
                      ),
                    ),
                  ),
                  const DeveloperFootnoteBanner(),
                ],
              ),
            ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                Icon(icon, color: color, size: 22),
              ],
            ),
            Text(
              value,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

// 2. HERD SCREEN (With Add, QR PDF Sheet, and Delete Cow/Calf Option)
class HerdScreen extends StatefulWidget {
  const HerdScreen({super.key});

  @override
  State<HerdScreen> createState() => _HerdScreenState();
}

class _HerdScreenState extends State<HerdScreen> {
  List> _animals = [];
  String _filterCategory = 'All';

  @override
  void initState() {
    super.initState();
    _loadAnimals();
  }

  Future<void> _loadAnimals() async {
    final rows = await DairyDatabase.instance.getAllAnimals();
    if (mounted) setState(() => _animals = rows);
  }

  Future<void> _deleteAnimal(Map<String, dynamic> animal) async {
    final tagId = (animal['tag_id'] ?? '').toString();
    final name = (animal['name'] ?? tagId).toString();
    final category = (animal['category'] ?? 'Animal').toString();

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete $category?'),
        content: Text(
          'Remove "$name" (Tag: $tagId) from the herd list? This will also delete its linked milk, breeding, and health logs.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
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
      await txn.delete('health_meds', where: 'tag_id = ?', whereArgs: [tagId]);
      await txn.delete('animals', where: 'tag_id = ?', whereArgs: [tagId]);
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Removed $name ($tagId) from herd list.')),
    );
    await _loadAnimals();
  }

  Future<void> _showAddAnimalDialog() async {
    final tagCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final breedCtrl = TextEditingController(text: 'HF Cross');
    final dobCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final sireCtrl = TextEditingController();
    final damCtrl = TextEditingController();
    final lactCtrl = TextEditingController(text: '0');
    String category = 'Cow';
    String status = 'Milking';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Add Cow / Calf'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: tagCtrl,
                  decoration: const InputDecoration(labelText: 'Ear-Tag ID * (e.g. FMDF-001)'),
                ),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name *'),
                ),
                TextField(
                  controller: breedCtrl,
                  decoration: const InputDecoration(labelText: 'Breed (e.g. HF, Jersey, Cross)'),
                ),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'Cow', child: Text('Cow')),
                    DropdownMenuItem(value: 'Heifer', child: Text('Heifer')),
                    DropdownMenuItem(value: 'Calf', child: Text('Calf')),
                  ],
                  onChanged: (v) => setLocal(() => category = v ?? 'Cow'),
                ),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'Milking', child: Text('Milking')),
                    DropdownMenuItem(value: 'Dry', child: Text('Dry')),
                    DropdownMenuItem(value: 'Pregnant', child: Text('Pregnant')),
                    DropdownMenuItem(value: 'Growing', child: Text('Growing')),
                  ],
                  onChanged: (v) => setLocal(() => status = v ?? 'Milking'),
                ),
                TextField(
                  controller: dobCtrl,
                  decoration: const InputDecoration(labelText: 'DOB (YYYY-MM-DD)'),
                ),
                TextField(
                  controller: lactCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Lactation No.'),
                ),
                TextField(
                  controller: sireCtrl,
                  decoration: const InputDecoration(labelText: 'Sire / Bull ID (Optional)'),
                ),
                TextField(
                  controller: damCtrl,
                  decoration: const InputDecoration(labelText: 'Dam / Mother ID (Optional)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (tagCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) return;
                await DairyDatabase.instance.insertAnimal({
                  'tag_id': tagCtrl.text.trim(),
                  'name': nameCtrl.text.trim(),
                  'breed': breedCtrl.text.trim().isEmpty ? 'HF Cross' : breedCtrl.text.trim(),
                  'category': category,
                  'dob': dobCtrl.text.trim(),
                  'sire_id': sireCtrl.text.trim(),
                  'dam_id': damCtrl.text.trim(),
                  'status': status,
                  'lactation_no': int.tryParse(lactCtrl.text.trim()) ?? 0,
                });
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadAnimals();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _printQrSheet() async {
    if (_animals.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one animal first to generate QR tags.')),
      );
      return;
    }
    await BatchQrPdfService.instance.printEarTagSheet(context, _animals);
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filterCategory == 'All'
        ? _animals
        : _animals.where((a) => (a['category'] ?? '').toString() == _filterCategory).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Herd & Ear-Tags'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf),
            tooltip: 'Print Batch QR Sheet',
            onPressed: _printQrSheet,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddAnimalDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add Animal'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Row(
              children: ['All', 'Cow', 'Heifer', 'Calf'].map((cat) {
                final selected = _filterCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: selected,
                    onSelected: (_) => setState(() => _filterCategory = cat),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: const [
                      SizedBox(height: 60),
                      Icon(Icons.pets, size: 54, color: Colors.grey),
                      SizedBox(height: 12),
                      Center(
                        child: Text(
                          'No cows or calves in this view. Tap "Add Animal" to add one.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      DeveloperFootnoteBanner(),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 88),
                    itemCount: filtered.length + 1,
                    itemBuilder: (ctx, idx) {
                      if (idx == filtered.length) {
                        return const DeveloperFootnoteBanner();
                      }
                      final a = filtered[idx];
                      final isCalf = (a['category'] ?? '').toString().toLowerCase() == 'calf';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isCalf ? Colors.amber.shade100 : const Color(0xFFD8F3DC),
                            child: Icon(
                              isCalf ? Icons.child_care : Icons.pets,
                              color: const Color(0xFF1B4332),
                            ),
                          ),
                          title: Text(
                            '${a['name']}  •  ${a['tag_id']}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${a['category']} • ${a['breed']} • ${a['status']} • Lactation ${a['lactation_no'] ?? 0}',
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.delete_outline, color: Colors.red.shade700),
                            tooltip: 'Delete Cow / Calf',
                            onPressed: () => _deleteAnimal(a),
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
}

// 3. MILK & FEED SCREEN
class MilkFeedScreen extends StatefulWidget {
  const MilkFeedScreen({super.key});

  @override
  State<MilkFeedScreen> createState() => _MilkFeedScreenState();
}

class _MilkFeedScreenState extends State<MilkFeedScreen> {
  final _milkTagCtrl = TextEditingController();
  final _milkLitersCtrl = TextEditingController();
  final _fatCtrl = TextEditingController();
  final _snfCtrl = TextEditingController();
  String _shift = 'Morning';
  bool _saleable = true;

  final _feedGroupCtrl = TextEditingController(text: 'ALL_HERD');
  final _greenFodderCtrl = TextEditingController(text: '0');
  final _dryFodderCtrl = TextEditingController(text: '0');
  final _concCtrl = TextEditingController(text: '0');
  final _mineralCtrl = TextEditingController(text: '0');
  final _suppCtrl = TextEditingController();
  final _feedCostCtrl = TextEditingController(text: '0');

  Future<void> _scanTagFor(TextEditingController target) async {
    final tag = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => const QrTagScannerPage(title: 'Scan Ear-Tag'),
      ),
    );
    if (tag != null && tag.isNotEmpty) {
      setState(() => target.text = tag);
    }
  }

  Future<void> _saveMilk() async {
    final tag = _milkTagCtrl.text.trim();
    final liters = double.tryParse(_milkLitersCtrl.text.trim()) ?? 0;
    if (tag.isEmpty || liters <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid Tag ID and Milk Liters.')),
      );
      return;
    }

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final blocked = await DairyDatabase.instance.hasActiveWithdrawal(tag, today);
    final effectiveSaleable = blocked ? false : _saleable;

    if (blocked && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Active antibiotic withdrawal detected: marked NON-SALEABLE automatically.'),
        ),
      );
    }

    await DairyDatabase.instance.insertMilkLog({
      'date': today,
      'shift': _shift,
      'tag_id': tag,
      'liters': liters,
      'fat': double.tryParse(_fatCtrl.text.trim()),
      'snf': double.tryParse(_snfCtrl.text.trim()),
      'saleable': effectiveSaleable ? 1 : 0,
      'notes': blocked ? 'Auto-flagged withdrawal' : '',
    });

    _milkLitersCtrl.clear();
    _fatCtrl.clear();
    _snfCtrl.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Milk entry saved.')),
      );
    }
  }

  Future<void> _saveFeed() async {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await DairyDatabase.instance.insertFeedRation({
      'date': today,
      'group_or_tag': _feedGroupCtrl.text.trim().isEmpty ? 'ALL_HERD' : _feedGroupCtrl.text.trim(),
      'green_fodder_kg': double.tryParse(_greenFodderCtrl.text.trim()) ?? 0,
      'dry_fodder_kg': double.tryParse(_dryFodderCtrl.text.trim()) ?? 0,
      'concentrate_kg': double.tryParse(_concCtrl.text.trim()) ?? 0,
      'mineral_gm': double.tryParse(_mineralCtrl.text.trim()) ?? 0,
      'supplement': _suppCtrl.text.trim(),
      'cost_inr': double.tryParse(_feedCostCtrl.text.trim()) ?? 0,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feed & ration entry saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Milk & Feed Logs'),
          backgroundColor: const Color(0xFF1B4332),
          foregroundColor: Colors.white,
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: 'Milk Recording'),
              Tab(text: 'Feed & Ration'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<String>(
                  value: _shift,
                  decoration: const InputDecoration(labelText: 'Shift'),
                  items: const [
                    DropdownMenuItem(value: 'Morning', child: Text('Morning')),
                    DropdownMenuItem(value: 'Evening', child: Text('Evening')),
                  ],
                  onChanged: (v) => setState(() => _shift = v ?? 'Morning'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _milkTagCtrl,
                  decoration: InputDecoration(
                    labelText: 'Cow Ear-Tag ID *',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      onPressed: () => _scanTagFor(_milkTagCtrl),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _milkLitersCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Milk Yield (Liters) *'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _fatCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Fat % (Optional)'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _snfCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'SNF % (Optional)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  title: const Text('Saleable Milk'),
                  subtitle: const Text('Turn off if milk is kept for calf or under withdrawal'),
                  value: _saleable,
                  onChanged: (v) => setState(() => _saleable = v),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _saveMilk,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Milk Log'),
                ),
                const DeveloperFootnoteBanner(),
              ],
            ),
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _feedGroupCtrl,
                  decoration: InputDecoration(
                    labelText: 'Tag ID or Group (e.g. ALL_HERD)',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      onPressed: () => _scanTagFor(_feedGroupCtrl),
                    ),
                  ),
                ),
                TextField(
                  controller: _greenFodderCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Green Fodder (kg)'),
                ),
                TextField(
                  controller: _dryFodderCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Dry Fodder / Hay (kg)'),
                ),
                TextField(
                  controller: _concCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Concentrate / Feed Mix (kg)'),
                ),
                TextField(
                  controller: _mineralCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Mineral Mixture (gm)'),
                ),
                TextField(
                  controller: _suppCtrl,
                  decoration: const InputDecoration(labelText: 'Supplement / Herbal Tonic Notes'),
                ),
                TextField(
                  controller: _feedCostCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Total Ration Cost (INR)'),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _saveFeed,
                  icon: const Icon(Icons.save),
                  label: const Text('Save Feed & Ration'),
                ),
                const DeveloperFootnoteBanner(),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// 4. BREEDING & CALVING SCREEN
class BreedingCalvingScreen extends StatefulWidget {
  const BreedingCalvingScreen({super.key});

  @override
  State<BreedingCalvingScreen> createState() => _BreedingCalvingScreenState();
}

class _BreedingCalvingScreenState extends State<BreedingCalvingScreen> {
  final _tagCtrl = TextEditingController();
  final _heatDateCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
  final _aiDateCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
  final _bullCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  Future<void> _scanTag() async {
    final tag = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrTagScannerPage(title: 'Scan Cow Tag for AI')),
    );
    if (tag != null && tag.isNotEmpty) {
      setState(() => _tagCtrl.text = tag);
    }
  }

  Future<void> _saveAi() async {
    final tag = _tagCtrl.text.trim();
    if (tag.isEmpty) return;

    final aiDate = DateTime.tryParse(_aiDateCtrl.text.trim()) ?? DateTime.now();
    final expectedCalving = aiDate.add(const Duration(days: 280));
    final dryOffDate = expectedCalving.subtract(const Duration(days: 60));

    await DairyDatabase.instance.insertBreedingAi({
      'tag_id': tag,
      'heat_date': _heatDateCtrl.text.trim(),
      'ai_date': DateFormat('yyyy-MM-dd').format(aiDate),
      'bull_straw_id': _bullCtrl.text.trim(),
      'pd_result': 'Pending',
      'expected_calving': DateFormat('yyyy-MM-dd').format(expectedCalving),
      'dry_off_date': DateFormat('yyyy-MM-dd').format(dryOffDate),
      'notes': _notesCtrl.text.trim(),
    });

    await FarmNotificationService.instance.scheduleBreedingReminders(
      tagId: tag,
      aiDate: aiDate,
      expectedCalving: expectedCalving,
      dryOffDate: dryOffDate,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'AI saved! Expected calving: ${DateFormat('yyyy-MM-dd').format(expectedCalving)}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Breeding, AI & Calving'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _tagCtrl,
            decoration: InputDecoration(
              labelText: 'Cow Ear-Tag ID *',
              suffixIcon: IconButton(
                icon: const Icon(Icons.qr_code_scanner),
                onPressed: _scanTag,
              ),
            ),
          ),
          TextField(
            controller: _heatDateCtrl,
            decoration: const InputDecoration(labelText: 'Heat Date (YYYY-MM-DD)'),
          ),
          TextField(
            controller: _aiDateCtrl,
            decoration: const InputDecoration(labelText: 'AI Date (YYYY-MM-DD)'),
          ),
          TextField(
            controller: _bullCtrl,
            decoration: const InputDecoration(labelText: 'Bull / Semen Straw ID'),
          ),
          TextField(
            controller: _notesCtrl,
            decoration: const InputDecoration(labelText: 'Notes'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saveAi,
            icon: const Icon(Icons.event_available),
            label: const Text('Save AI & Schedule Reminders'),
          ),
          const DeveloperFootnoteBanner(),
        ],
      ),
    );
  }
}

// 5. HEALTH, VACCINATION & DEWORMING SCREEN
class HealthVacScreen extends StatefulWidget {
  const HealthVacScreen({super.key});

  @override
  State<HealthVacScreen> createState() => _HealthVacScreenState();
}

class _HealthVacScreenState extends State<HealthVacScreen> {
  final _tagCtrl = TextEditingController();
  final _medCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _withdrawalDaysCtrl = TextEditingController(text: '0');
  final _nextDueDaysCtrl = TextEditingController(text: '0');
  final _costCtrl = TextEditingController(text: '0');
  String _entryType = 'Treatment';

  Future<void> _scanTag() async {
    final tag = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const QrTagScannerPage(title: 'Scan Tag for Health Log')),
    );
    if (tag != null && tag.isNotEmpty) {
      setState(() => _tagCtrl.text = tag);
    }
  }

  Future<void> _saveHealth() async {
    final tag = _tagCtrl.text.trim();
    final med = _medCtrl.text.trim();
    if (tag.isEmpty || med.isEmpty) return;

    final now = DateTime.now();
    final wDays = int.tryParse(_withdrawalDaysCtrl.text.trim()) ?? 0;
    final nextDays = int.tryParse(_nextDueDaysCtrl.text.trim()) ?? 0;

    final safeMilkDate = wDays > 0
        ? DateFormat('yyyy-MM-dd').format(now.add(Duration(days: wDays)))
        : null;
    final nextDueDate = nextDays > 0
        ? DateFormat('yyyy-MM-dd').format(now.add(Duration(days: nextDays)))
        : null;

    await DairyDatabase.instance.insertHealthMed({
      'tag_id': tag,
      'date': DateFormat('yyyy-MM-dd').format(now),
      'entry_type': _entryType,
      'medicine_or_vaccine': med,
      'dosage': _dosageCtrl.text.trim(),
      'withdrawal_days': wDays,
      'safe_milk_date': safeMilkDate,
      'next_due_date': nextDueDate,
      'cost_inr': double.tryParse(_costCtrl.text.trim()) ?? 0,
    });

    if (wDays > 0) {
      await FarmNotificationService.instance.scheduleWithdrawalSafeAlert(
        tagId: tag,
        safeMilkDate: now.add(Duration(days: wDays)),
      );
    }
    if (nextDays > 0) {
      await FarmNotificationService.instance.scheduleHealthDueAlert(
        tagId: tag,
        title: '$_entryType Due: $med',
        dueDate: now.add(Duration(days: nextDays)),
      );
    }

    _medCtrl.clear();
    _dosageCtrl.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Health / Vaccination record saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Health, Vaccination & Deworming'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _tagCtrl,
            decoration: InputDecoration(
              labelText: 'Cow / Calf Ear-Tag ID *',
              suffixIcon: IconButton(
                icon: const Icon(Icons.qr_code_scanner),
                onPressed: _scanTag,
              ),
            ),
          ),
          DropdownButtonFormField<String>(
            value: _entryType,
            decoration: const InputDecoration(labelText: 'Record Type'),
            items: const [
              DropdownMenuItem(value: 'Treatment', child: Text('Treatment')),
              DropdownMenuItem(value: 'Vaccination', child: Text('Vaccination')),
              DropdownMenuItem(value: 'Deworming', child: Text('Deworming')),
            ],
            onChanged: (v) => setState(() => _entryType = v ?? 'Treatment'),
          ),
          TextField(
            controller: _medCtrl,
            decoration: const InputDecoration(labelText: 'Medicine / Vaccine / Supplement Name *'),
          ),
          TextField(
            controller: _dosageCtrl,
            decoration: const InputDecoration(labelText: 'Dosage / Route'),
          ),
          TextField(
            controller: _withdrawalDaysCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Milk Withdrawal Days (0 if none)'),
          ),
          TextField(
            controller: _nextDueDaysCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Next Due in How Many Days? (0 if none)'),
          ),
          TextField(
            controller: _costCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Cost (INR)'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _saveHealth,
            icon: const Icon(Icons.medical_services),
            label: const Text('Save Health Record'),
          ),
          const DeveloperFootnoteBanner(),
        ],
      ),
    );
  }
}

// 6. PROFIT & LOSS (P&L) + CSV EXPORT SCREEN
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
    _loadReport();
  }

  String _getStartDate() {
    final now = DateTime.now();
    if (_period == 'Today') return DateFormat('yyyy-MM-dd').format(now);
    if (_period == 'Last 7 Days') return DateFormat('yyyy-MM-dd').format(now.subtract(const Duration(days: 7)));
    if (_period == 'This Month') return DateFormat('yyyy-MM-01').format(now);
    return '2000-01-01';
  }

  Future<void> _loadReport() async {
    final data = await DairyDatabase.instance.getProfitLossReport(_getStartDate());
    if (mounted) setState(() => _report = data);
  }

  Future<void> _exportCsv() async {
    final rows = await DairyDatabase.instance.exportAllRowsForCsv();
    final csvStr = const ListToCsvConverter().convert(rows);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/friends_modern_dairy_export.csv');
    await file.writeAsString(csvStr, encoding: utf8);
    await Share.shareXFiles([XFile(file.path)], text: 'Friends Modern Dairy CSV Export');
  }

  Future<void> _setMilkRateDialog() async {
    final currentRate = (_report?['milkRate'] as double?) ?? 45.0;
    final ctrl = TextEditingController(text: currentRate.toStringAsFixed(2));
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Set Saleable Milk Rate (₹/L)'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Rate per Liter (INR)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final r = double.tryParse(ctrl.text.trim());
              if (r != null && r > 0) {
                await DairyDatabase.instance.setMilkRate(r);
                if (ctx.mounted) Navigator.pop(ctx);
                await _loadReport();
              }
            },
            child: const Text('Save Rate'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _report;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profit & Loss (P&L)'),
        backgroundColor: const Color(0xFF1B4332),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.price_change),
            tooltip: 'Set Milk Rate',
            onPressed: _setMilkRateDialog,
          ),
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export CSV',
            onPressed: _exportCsv,
          ),
        ],
      ),
      body: r == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<String>(
                  value: _period,
                  decoration: const InputDecoration(labelText: 'Reporting Period'),
                  items: const [
                    DropdownMenuItem(value: 'Today', child: Text('Today')),
                    DropdownMenuItem(value: 'Last 7 Days', child: Text('Last 7 Days')),
                    DropdownMenuItem(value: 'This Month', child: Text('This Month')),
                    DropdownMenuItem(value: 'All-Time', child: Text('All-Time')),
                  ],
                  onChanged: (v) {
                    setState(() => _period = v ?? 'This Month');
                    _loadReport();
                  },
                ),
                const SizedBox(height: 16),
                _pnlRow('Saleable Milk (${(r['saleableLiters'] as double).toStringAsFixed(1)} L @ ₹${(r['milkRate'] as double).toStringAsFixed(0)}/L)',
                    '₹${(r['milkRevenue'] as double).toStringAsFixed(0)}', Colors.green),
                _pnlRow('Feed & Ration Cost', '- ₹${(r['feedCost'] as double).toStringAsFixed(0)}', Colors.red),
                _pnlRow('Medicine / Vaccine Cost', '- ₹${(r['medCost'] as double).toStringAsFixed(0)}', Colors.red),
                const Divider(height: 24),
                _pnlRow('Net Profit / Loss', '₹${(r['netProfit'] as double).toStringAsFixed(0)}',
                    ((r['netProfit'] as double) >= 0) ? Colors.green.shade800 : Colors.red.shade800,
                    bold: true),
                _pnlRow('Cost per Liter', '₹${(r['costPerLiter'] as double).toStringAsFixed(2)} / L', Colors.blueGrey),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: _exportCsv,
                  icon: const Icon(Icons.table_chart),
                  label: const Text('Export All Records to CSV'),
                ),
                const DeveloperFootnoteBanner(),
              ],
            ),
    );
  }

  Widget _pnlRow(String label, String amount, Color color, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 15, fontWeight: bold ? FontWeight.bold : FontWeight.normal),
            ),
          ),
          Text(
            amount,
            style: TextStyle(
              fontSize: 16,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
