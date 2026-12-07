import 'dart:io';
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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B4332)),
        useMaterial3: true,
        cardTheme: CardTheme(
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
      padding: const EdgeInsets.only(top: 16, bottom: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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

    final animal = record['animal'] as Map<String, dynamic>;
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
                      Text('${animal['tag_id']} —${animal['name']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('${animal['breed']} | ${animal['status']} \vert{} Lactation #${animal['lactation_no']}'),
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
              ...ai.map((a) => Text('• AI: ${a['ai_date']} | PD: ${a['pd_result']} \vert{} Calving:${a['expected_calving_280d']}')),
            const SizedBox(height: 12),
            const Text('Recent Treatments', style: TextStyle(fontWeight: FontWeight.bold)),
            if (meds.isEmpty)
              const Text('No treatments logged.')
            else
              ...meds.map((t) => Text('• ${t['date']}:${t['diagnosis']} — ${t['medicine_name']} (Safe milk:${t['safe_milk_date']})')),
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
    final files = <XFile>[];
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
            icon: const Icon(Icons.notifications_active),
            tooltip: 'Test Local Push Alerts',
            onPressed: () => FarmNotificationService.instance.showInstantTestNotification(),
          ),
          IconButton(icon: const Icon(Icons.download), tooltip: 'Export CSV', onPressed: _exportAllCSV),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended
