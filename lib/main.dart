import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'db/dairy_database.dart';
import 'services/batch_qr_pdf_service.dart';
import 'services/notification_service.dart';
import 'widgets/qr_scanner_widgets.dart';

const String kDeveloperName = 'Mohammad Abid Akhoon';
const String kConcernedVet = 'Dr. Mohammad Abid Akhoon';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(const FriendsModernDairyApp());
}

class FriendsModernDairyApp extends StatelessWidget {
  const FriendsModernDairyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Friends Modern Dairy Farming',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14532D),
          primary: const Color(0xFF14532D),
          secondary: const Color(0xFFD97706),
          surface: const Color(0xFFF6FAF7),
        ),
        fontFamily: 'Roboto',
        cardTheme: CardTheme(
          elevation: 4,
          shadowColor: const Color(0xFF14532D).withOpacity(0.14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.green.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.green.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFF14532D), width: 1.8),
          ),
        ),
      ),
      home: const MainNavigationShell(),
    );
  }
}

/// Reusable Fancy Gradient Pill Button
class FancyGradientButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final List<Color> colors;
  final bool compact;

  const FancyGradientButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.colors = const [Color(0xFF15803D), Color(0xFF0F3D22)],
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: colors.first.withOpacity(0.35),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 20,
              vertical: compact ? 10 : 13,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: compact ? 18 : 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: compact ? 13 : 14.5,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable Textured Pasture Screen Background
class FarmScreenBackground extends StatelessWidget {
  final Widget child;
  final List<Color> gradientColors;

  const FarmScreenBackground({
    super.key,
    required this.child,
    this.gradientColors = const [
      Color(0xFFE6F4EA),
      Color(0xFFF6FAF7),
      Color(0xFFFFFBEB),
    ],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -45,
            right: -35,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF16A34A).withOpacity(0.08),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: -50,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFD97706).withOpacity(0.07),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _selectedIndex = 0;

  void _showDeveloperInfo() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Row(
          children: [
            Icon(Icons.verified_rounded, color: Color(0xFF15803D), size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Friends Modern Dairy',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Smart Offline Dairy Herd, Milk, Feed & Veterinary Management System — Srinagar, Kashmir.',
              style: TextStyle(fontSize: 13.5, height: 1.4),
            ),
            Divider(height: 22),
            Text(
              'Developer:',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            Text(
              kDeveloperName,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF14532D),
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Concerned Doctor / Vet:',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            Text(
              kConcernedVet,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFFB45309),
              ),
            ),
          ],
        ),
        actions: [
          FancyGradientButton(
            label: 'Close',
            icon: Icons.check_circle_outline,
            compact: true,
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardTab(onNavigate: (i) => setState(() => _selectedIndex = i)),
      const HerdTab(),
      const MilkTab(),
      const FeedTab(),
      const HealthTab(),
      const FinanceTab(),
    ];

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(68),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0F3D22), Color(0xFF166534), Color(0xFF15803D)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.agriculture_rounded, color: Colors.amberAccent, size: 26),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Friends Modern Dairy',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                            letterSpacing: 0.2,
                          ),
                        ),
                        Text(
                          'Dev: $kDeveloperName',
                          style: TextStyle(
                            color: Color(0xFFDCFCE7),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Developer & Vet Info',
                    icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
                    onPressed: _showDeveloperInfo,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        height: 68,
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDCFCE7),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded, color: Color(0xFF14532D)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets_rounded, color: Color(0xFF14532D)),
            label: 'Herd',
          ),
          NavigationDestination(
            icon: Icon(Icons.water_drop_outlined),
            selectedIcon: Icon(Icons.water_drop_rounded, color: Color(0xFF0284C7)),
            label: 'Milk',
          ),
          NavigationDestination(
            icon: Icon(Icons.grass_outlined),
            selectedIcon: Icon(Icons.grass_rounded, color: Color(0xFFB45309)),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services_rounded, color: Color(0xFFDC2626)),
            label: 'Vet/Med',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet_rounded, color: Color(0xFF14532D)),
            label: 'P&L',
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 1. DASHBOARD TAB
// ============================================================================
class DashboardTab extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const DashboardTab({super.key, required this.onNavigate});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  int _totalAnimals = 0;
  double _todayMilk = 0;
  double _todayFeedKg = 0;
  double _netProfit = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final db = DairyDatabase.instance;
    final animals = await db.getAnimals();
    final milk = await db.getMilkLogs();
    final feeds = await db.getFeedLogs();
    final txns = await db.getTransactions();

    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    double milkSum = 0;
    for (final m in milk) {
      if (m['date'] == todayStr) milkSum += (m['liters'] as num).toDouble();
    }

    double feedSum = 0;
    for (final f in feeds) {
      if (f['date'] == todayStr) feedSum += (f['quantity_kg'] as num).toDouble();
    }

    double income = 0;
    double expense = 0;
    for (final t in txns) {
      final amt = (t['amount'] as num).toDouble();
      if (t['type'] == 'Income') {
        income += amt;
      } else {
        expense += amt;
      }
    }

    if (mounted) {
      setState(() {
        _totalAnimals = animals.length;
        _todayMilk = milkSum;
        _todayFeedKg = feedSum;
        _netProfit = income - expense;
      });
    }
  }

  Future<void> _scanQuickLookup() async {
    final tag = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const QrTagScannerPage(title: 'Scan Cow / Calf QR Tag')),
    );
    if (tag == null || !mounted) return;
    final animal = await DairyDatabase.instance.getAnimalByTag(tag);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(animal != null ? '${animal['name']} (${animal['tag_id']})' : 'Tag: $tag'),
        content: animal != null
            ? Text(
                'Breed: ${animal['breed']}\nCategory: ${animal['category']}\nStatus: ${animal['status']}\nNotes: ${animal['notes'] ?? '-'}',
              )
            : const Text('No animal registered with this QR tag yet. Add it in the Herd tab.'),
        actions: [
          FancyGradientButton(
            label: 'OK',
            icon: Icons.check,
            compact: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FarmScreenBackground(
      child: RefreshIndicator(
        onRefresh: _loadStats,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Hero Banner Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF14532D), Color(0xFF166534), Color(0xFF047857)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF14532D).withOpacity(0.32),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.grass_rounded, color: Colors.amberAccent, size: 34),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Friends Modern Dairy Farming',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Srinagar, J&K • Smart Herd & Nutrition',
                              style: TextStyle(color: Color(0xFFBBF7D0), fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.22),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.medical_information_rounded, color: Colors.amberAccent, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Concerned Doctor / Vet: $kConcernedVet',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // KPI Metric Cards Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.48,
              children: [
                _metricCard('Total Herd', '$_totalAnimals Head', Icons.pets_rounded, const [Color(0xFF15803D), Color(0xFF14532D)]),
                _metricCard("Today's Milk", '${_todayMilk.toStringAsFixed(1)} L', Icons.water_drop_rounded, const [Color(0xFF0284C7), Color(0xFF0369A1)]),
                _metricCard("Today's Feed", '${_todayFeedKg.toStringAsFixed(1)} kg', Icons.grass_rounded, const [Color(0xFFD97706), Color(0xFFB45309)]),
                _metricCard('Net P&L', '₹${_netProfit.toStringAsFixed(0)}', Icons.account_balance_wallet_rounded, const [Color(0xFF7C3AED), Color(0xFF5B21B6)]),
              ],
            ),
            const SizedBox(height: 18),

            // Fancy Quick Action Buttons
            const Text(
              'Quick Farm Actions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF14532D)),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FancyGradientButton(
                  label: 'Scan Ear-Tag QR',
                  icon: Icons.qr_code_scanner_rounded,
                  colors: const [Color(0xFF15803D), Color(0xFF065F46)],
                  onPressed: _scanQuickLookup,
                ),
                FancyGradientButton(
                  label: 'Log Feeding',
                  icon: Icons.grass_rounded,
                  colors: const [Color(0xFFD97706), Color(0xFF9A3412)],
                  onPressed: () => widget.onNavigate(3),
                ),
                FancyGradientButton(
                  label: 'Vet & Medication',
                  icon: Icons.medical_services_rounded,
                  colors: const [Color(0xFFDC2626), Color(0xFF991B1B)],
                  onPressed: () => widget.onNavigate(4),
                ),
                FancyGradientButton(
                  label: 'Record Milk',
                  icon: Icons.water_drop_rounded,
                  colors: const [Color(0xFF0284C7), Color(0xFF1E40AF)],
                  onPressed: () => widget.onNavigate(2),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Developer Signature Footer Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.shade200),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.code_rounded, color: Color(0xFF15803D), size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Developed by $kDeveloperName',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: Color(0xFF14532D),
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

  Widget _metricCard(String title, String value, IconData icon, List<Color> colors) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: colors.first.withOpacity(0.28), blurRadius: 8, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12.5, fontWeight: FontWeight.w600)),
              Icon(icon, color: Colors.white, size: 22),
            ],
          ),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 2. HERD TAB
// ============================================================================
class HerdTab extends StatefulWidget {
  const HerdTab({super.key});

  @override
  State<HerdTab> createState() => _HerdTabState();
}

class _HerdTabState extends State<HerdTab> {
  List> _animals = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final list = await DairyDatabase.instance.getAnimals();
    if (mounted) setState(() => _animals = list);
  }

  void _showAddAnimalDialog() {
    final tagCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String breed = 'Holstein Friesian (HF)';
    String category = 'Milking Cow';
    String status = 'Healthy / Active';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Register Cattle / Calf', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(controller: tagCtrl, decoration: const InputDecoration(labelText: 'Ear Tag ID (e.g. FMD-01)')),
                const SizedBox(height: 10),
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Animal Name')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: breed,
                  decoration: const InputDecoration(labelText: 'Breed'),
                  items: ['Holstein Friesian (HF)', 'HF Crossbreed', 'Jersey Cross', 'Local Kashmiri']
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  onChanged: (v) => setModalState(() => breed = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: ['Milking Cow', 'Dry / Pregnant Cow', 'Heifer', 'Female Calf', 'Male Calf']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setModalState(() => category = v!),
                ),
                const SizedBox(height: 10),
                TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes / Lactation Stage')),
                const SizedBox(height: 16),
                FancyGradientButton(
                  label: 'Save Animal Profile',
                  icon: Icons.check_circle_rounded,
                  onPressed: () async {
                    if (tagCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) return;
                    await DairyDatabase.instance.insertAnimal({
                      'tag_id': tagCtrl.text.trim(),
                      'name': nameCtrl.text.trim(),
                      'breed': breed,
                      'category': category,
                      'dob': DateFormat('yyyy-MM-dd').format(DateTime.now()),
                      'status': status,
                      'notes': notesCtrl.text.trim(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                    _refresh();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FarmScreenBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
              child: Row(
                children: [
                  Expanded(
                    child: FancyGradientButton(
                      label: 'Add Animal',
                      icon: Icons.add_circle_outline_rounded,
                      compact: true,
                      onPressed: _showAddAnimalDialog,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FancyGradientButton(
                      label: 'Print QR Sheet',
                      icon: Icons.picture_as_pdf_rounded,
                      compact: true,
                      colors: const [Color(0xFF0284C7), Color(0xFF1E3A8A)],
                      onPressed: () async {
                        if (_animals.isEmpty) return;
                        await BatchQrPdfService.generateAndShareBatchPdf(_animals);
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _animals.isEmpty
                  ? const Center(child: Text('No animals registered yet. Tap "Add Animal" above.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(14),
                      itemCount: _animals.length,
                      itemBuilder: (ctx, i) {
                        final a = _animals[i];
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFFDCFCE7),
                              child: const Icon(Icons.pets_rounded, color: Color(0xFF14532D)),
                            ),
                            title: Text('${a['name']} • ${a['tag_id']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${a['breed']} | ${a['category']}'),
                            trailing: IconButton(
                              icon: const Icon(Icons.qr_code_2_rounded, color: Color(0xFF15803D), size: 28),
                              onPressed: () => showDialog(
                                context: context,
                                builder: (_) => AnimalQrTagDialog(tagId: a['tag_id'], animalName: a['name']),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// 3. MILK PRODUCTION TAB
// ============================================================================
class MilkTab extends StatefulWidget {
  const MilkTab({super.key});

  @override
  State<MilkTab> createState() => _MilkTabState();
}

class _MilkTabState extends State<MilkTab> {
  List> _logs = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final list = await DairyDatabase.instance.getMilkLogs();
    if (mounted) setState(() => _logs = list);
  }

  void _showAddMilkDialog() {
    final tagCtrl = TextEditingController(text: 'HERD-BULK');
    final litersCtrl = TextEditingController();
    final fatCtrl = TextEditingController(text: '4.2');
    final rateCtrl = TextEditingController(text: '60');
    String shift = 'Morning';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Log Daily Milk Yield', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: shift,
                decoration: const InputDecoration(labelText: 'Milking Shift'),
                items: ['Morning', 'Evening'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) => setModalState(() => shift = v!),
              ),
              const SizedBox(height: 10),
              TextField(controller: tagCtrl, decoration: const InputDecoration(labelText: 'Cow Tag ID or HERD-BULK')),
              const SizedBox(height: 10),
              TextField(
                controller: litersCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Milk Yield (Liters)'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: fatCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Fat %'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: rateCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Rate (₹/L)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FancyGradientButton(
                label: 'Save Milk Entry',
                icon: Icons.water_drop_rounded,
                colors: const [Color(0xFF0284C7), Color(0xFF1E40AF)],
                onPressed: () async {
                  final liters = double.tryParse(litersCtrl.text.trim()) ?? 0;
                  if (liters <= 0) return;
                  final rate = double.tryParse(rateCtrl.text.trim()) ?? 60;
                  final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                  await DairyDatabase.instance.insertMilkLog({
                    'date': today,
                    'shift': shift,
                    'tag_id': tagCtrl.text.trim(),
                    'liters': liters,
                    'fat_percent': double.tryParse(fatCtrl.text.trim()) ?? 4.0,
                    'rate_per_liter': rate,
                  });
                  await DairyDatabase.instance.insertTransaction({
                    'date': today,
                    'type': 'Income',
                    'category': 'Milk Sale',
                    'description': '$shift Milk (${liters.toStringAsFixed(1)} L @ ₹$rate)',
                    'amount': liters * rate,
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  _refresh();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FarmScreenBackground(
      gradientColors: const [Color(0xFFE0F2FE), Color(0xFFF8FAFC), Color(0xFFE6F4EA)],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Align(
              alignment: Alignment.centerRight,
              child: FancyGradientButton(
                label: 'Record Milk Yield',
                icon: Icons.add_rounded,
                compact: true,
                colors: const [Color(0xFF0284C7), Color(0xFF1E40AF)],
                onPressed: _showAddMilkDialog,
              ),
            ),
          ),
          Expanded(
            child: _logs.isEmpty
                ? const Center(child: Text('No milk logs yet. Tap "Record Milk Yield".'))
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _logs.length,
                    itemBuilder: (ctx, i) {
                      final m = _logs[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFE0F2FE),
                            child: Icon(Icons.water_drop_rounded, color: Color(0xFF0284C7)),
                          ),
                          title: Text('${m['liters']} Liters • ${m['shift']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('Date: ${m['date']} | Tag: ${m['tag_id']} | Fat: ${m['fat_percent']}%'),
                          trailing: Text(
                            '₹${((m['liters'] as num) * (m['rate_per_liter'] as num)).toStringAsFixed(0)}',
                            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF15803D), fontSize: 15),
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

// ============================================================================
// 4. FEEDING RECORDS TAB (Brand Name, Grade, Type, Package Size, Qty & Cost)
// ============================================================================
class FeedTab extends StatefulWidget {
  const FeedTab({super.key});

  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  List> _feedLogs = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final list = await DairyDatabase.instance.getFeedLogs();
    if (mounted) setState(() => _feedLogs = list);
  }

  void _showAddFeedDialog() {
    final brandCtrl = TextEditingController();
    final gradeCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String feedType = 'Concentrate Pellets';
    String packageSize = '50 kg Bag';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.grass_rounded, color: Color(0xFFB45309)),
                    SizedBox(width: 8),
                    Text('Add Feeding Record', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: brandCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Feed Brand Name (e.g. Fortigrain, Godrej, Homemade Mix)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: gradeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Grade / Formula (e.g. Type-I High Yield, Calf Starter)',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: feedType,
                  decoration: const InputDecoration(labelText: 'Feed Type'),
                  items: [
                    'Concentrate Pellets',
                    'Compound Mash',
                    'Mineral Mixture & Herbal Supplement',
                    'Homemade Concentrate Mix',
                    'Green Fodder / Silage',
                    'Dry Hay / Straw',
                  ].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setModalState(() => feedType = v!),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: packageSize,
                  decoration: const InputDecoration(labelText: 'Package Size'),
                  items: [
                    '50 kg Bag',
                    '40 kg Bag',
                    '25 kg Bag',
                    '10 kg Pack',
                    '5 kg Pack',
                    '1 kg Pack',
                    'Bulk Quintal (100 kg)',
                  ].map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                  onChanged: (v) => setModalState(() => packageSize = v!),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Quantity Fed (kg)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Cost (₹)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Ration Notes / Group (e.g. Milking HF Cows)'),
                ),
                const SizedBox(height: 16),
                FancyGradientButton(
                  label: 'Save Feeding Record',
                  icon: Icons.check_circle_rounded,
                  colors: const [Color(0xFFD97706), Color(0xFF9A3412)],
                  onPressed: () async {
                    if (brandCtrl.text.trim().isEmpty) return;
                    final qty = double.tryParse(qtyCtrl.text.trim()) ?? 0;
                    final cost = double.tryParse(costCtrl.text.trim()) ?? 0;
                    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                    await DairyDatabase.instance.insertFeedLog({
                      'date': today,
                      'brand_name': brandCtrl.text.trim(),
                      'feed_grade': gradeCtrl.text.trim().isEmpty ? 'Standard' : gradeCtrl.text.trim(),
                      'feed_type': feedType,
                      'package_size': packageSize,
                      'quantity_kg': qty,
                      'cost_inr': cost,
                      'notes': notesCtrl.text.trim(),
                    });
                    if (cost > 0) {
                      await DairyDatabase.instance.insertTransaction({
                        'date': today,
                        'type': 'Expense',
                        'category': 'Cattle Feed',
                        'description': '${brandCtrl.text.trim()} ($packageSize) - ${qty}kg',
                        'amount': cost,
                      });
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    _refresh();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FarmScreenBackground(
      gradientColors: const [Color(0xFFFEF3C7), Color(0xFFFFFBEB), Color(0xFFF6FAF7)],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Cattle Feeding Logs',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                ),
                FancyGradientButton(
                  label: 'Add Feed Log',
                  icon: Icons.add_rounded,
                  compact: true,
                  colors: const [Color(0xFFD97706), Color(0xFF9A3412)],
                  onPressed: _showAddFeedDialog,
                ),
              ],
            ),
          ),
          Expanded(
            child: _feedLogs.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No feeding records yet.\nTap "Add Feed Log" to record Brand Name, Grade, Feed Type & Package Size.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _feedLogs.length,
                    itemBuilder: (ctx, i) {
                      final f = _feedLogs[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.grass_rounded, color: Color(0xFFB45309)),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          f['brand_name'] ?? '',
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                                        ),
                                        Text(
                                          'Grade: ${f['feed_grade']} • ${f['date']}',
                                          style: const TextStyle(fontSize: 12, color: Colors.black54),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '₹${(f['cost_inr'] as num).toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: Color(0xFFB45309),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 16),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _chip('Type: ${f['feed_type']}', const Color(0xFFDCFCE7), const Color(0xFF14532D)),
                                  _chip('Pack: ${f['package_size']}', const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
                                  _chip('Fed: ${f['quantity_kg']} kg', const Color(0xFFFEF3C7), const Color(0xFF92400E)),
                                ],
                              ),
                              if ((f['notes'] ?? '').toString().isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text('Notes: ${f['notes']}', style: const TextStyle(fontSize: 12.5, color: Colors.black87)),
                              ],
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

  Widget _chip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w700)),
    );
  }
}

// ============================================================================
// 5. HEALTH & MEDICATION TAB (Concerned Doctor / Vet: Dr. Mohammad Abid Akhoon)
// ============================================================================
class HealthTab extends StatefulWidget {
  const HealthTab({super.key});

  @override
  State<HealthTab> createState() => _HealthTabState();
}

class _HealthTabState extends State<HealthTab> {
  List> _healthLogs = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final list = await DairyDatabase.instance.getHealthLogs();
    if (mounted) setState(() => _healthLogs = list);
  }

  void _showAddHealthDialog() {
    final tagCtrl = TextEditingController();
    final medCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final vetCtrl = TextEditingController(text: kConcernedVet);
    final notesCtrl = TextEditingController();
    String recType = 'Herbal / Organic Supplement';
    DateTime nextDue = DateTime.now().add(const Duration(days: 30));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Add Medication / Veterinary Record', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                TextField(
                  controller: vetCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Concerned Doctor / Vet',
                    prefixIcon: Icon(Icons.medical_information_rounded, color: Color(0xFF15803D)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(controller: tagCtrl, decoration: const InputDecoration(labelText: 'Animal Ear Tag ID')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: recType,
                  decoration: const InputDecoration(labelText: 'Treatment Category'),
                  items: [
                    'Herbal / Organic Supplement',
                    'Vaccination (FMD / HS / BQ)',
                    'Deworming',
                    'Clinical Treatment',
                    'AI / Breeding Check',
                  ].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setModalState(() => recType = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: medCtrl,
                  decoration: const InputDecoration(labelText: 'Medicine / Herbal Supplement Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: doseCtrl,
                  decoration: const InputDecoration(labelText: 'Dosage & Route (e.g. 50 ml PO BID)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Clinical Observations / Notes'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today_rounded),
                  label: Text('Follow-Up / Booster Date: ${DateFormat('yyyy-MM-dd').format(nextDue)}'),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: nextDue,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 730)),
                    );
                    if (picked != null) setModalState(() => nextDue = picked);
                  },
                ),
                const SizedBox(height: 14),
                FancyGradientButton(
                  label: 'Save Medication & Set Reminder',
                  icon: Icons.verified_user_rounded,
                  colors: const [Color(0xFFDC2626), Color(0xFF991B1B)],
                  onPressed: () async {
                    if (tagCtrl.text.trim().isEmpty || medCtrl.text.trim().isEmpty) return;
                    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
                    final dueStr = DateFormat('yyyy-MM-dd').format(nextDue);
                    final vetName = vetCtrl.text.trim().isEmpty ? kConcernedVet : vetCtrl.text.trim();

                    await DairyDatabase.instance.insertHealthLog({
                      'date': today,
                      'tag_id': tagCtrl.text.trim(),
                      'record_type': recType,
                      'medicine_name': medCtrl.text.trim(),
                      'dosage': doseCtrl.text.trim(),
                      'vet_name': vetName,
                      'next_due_date': dueStr,
                      'notes': notesCtrl.text.trim(),
                    });

                    await NotificationService.instance.scheduleReminder(
                      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
                      title: 'Vet Follow-Up: ${tagCtrl.text.trim()}',
                      body: '$recType (${medCtrl.text.trim()}) • Concerned Vet: $vetName',
                      scheduledDate: nextDue,
                    );

                    if (ctx.mounted) Navigator.pop(ctx);
                    _refresh();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FarmScreenBackground(
      gradientColors: const [Color(0xFFFEE2E2), Color(0xFFFFFBFB), Color(0xFFF6FAF7)],
      child: Column(
        children: [
          // Prominent Concerned Doctor / Vet Banner Card
          Container(
            margin: const EdgeInsets.fromLTRB(14, 14, 14, 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF14532D), Color(0xFF166534)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF14532D).withOpacity(0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.medical_services_rounded, color: Colors.amberAccent, size: 26),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CONCERNED DOCTOR / VET',
                        style: TextStyle(
                          color: Color(0xFFBBF7D0),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        kConcernedVet,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                FancyGradientButton(
                  label: '+ Add Med',
                  icon: Icons.add_rounded,
                  compact: true,
                  colors: const [Color(0xFFDC2626), Color(0xFF991B1B)],
                  onPressed: _showAddHealthDialog,
                ),
              ],
            ),
          ),
          Expanded(
            child: _healthLogs.isEmpty
                ? const Center(child: Text('No medication records yet. Tap "+ Add Med" above.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _healthLogs.length,
                    itemBuilder: (ctx, i) {
                      final h = _healthLogs[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.vaccines_rounded, color: Color(0xFFDC2626)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${h['medicine_name']} • Tag: ${h['tag_id']}',
                                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                                    ),
                                  ),
                                  Text(h['date'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('Type: ${h['record_type']} | Dosage: ${h['dosage']}'),
                              const SizedBox(height: 4),
                              Text(
                                'Concerned Doctor / Vet: ${h['vet_name'] ?? kConcernedVet}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF14532D),
                                  fontSize: 13,
                                ),
                              ),
                              if ((h['next_due_date'] ?? '').toString().isNotEmpty)
                                Text(
                                  'Next Due / Follow-up: ${h['next_due_date']}',
                                  style: const TextStyle(color: Color(0xFFB45309), fontWeight: FontWeight.w600, fontSize: 12.5),
                                ),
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
}

// ============================================================================
// 6. P&L FINANCE TAB
// ============================================================================
class FinanceTab extends StatefulWidget {
  const FinanceTab({super.key});

  @override
  State<FinanceTab> createState() => _FinanceTabState();
}

class _FinanceTabState extends State<FinanceTab> {
  List> _txns = [];

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final list = await DairyDatabase.instance.getTransactions();
    if (mounted) setState(() => _txns = list);
  }

  void _showAddTxnDialog() {
    final descCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    String type = 'Expense';
    String category = 'Veterinary & Medicine';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Add Income / Expense Entry', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(labelText: 'Transaction Type'),
                items: ['Income', 'Expense'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setModalState(() => type = v!),
              ),
              const SizedBox(height: 10),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 10),
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
              ),
              const SizedBox(height: 16),
              FancyGradientButton(
                label: 'Save Entry',
                icon: Icons.account_balance_wallet_rounded,
                onPressed: () async {
                  final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                  if (amt <= 0 || descCtrl.text.trim().isEmpty) return;
                  await DairyDatabase.instance.insertTransaction({
                    'date': DateFormat('yyyy-MM-dd').format(DateTime.now()),
                    'type': type,
                    'category': category,
                    'description': descCtrl.text.trim(),
                    'amount': amt,
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  _refresh();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FarmScreenBackground(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Align(
              alignment: Alignment.centerRight,
              child: FancyGradientButton(
                label: 'Add Entry',
                icon: Icons.add_rounded,
                compact: true,
                onPressed: _showAddTxnDialog,
              ),
            ),
          ),
          Expanded(
            child: _txns.isEmpty
                ? const Center(child: Text('No transactions recorded yet.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(14),
                    itemCount: _txns.length,
                    itemBuilder: (ctx, i) {
                      final t = _txns[i];
                      final isIncome = t['type'] == 'Income';
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isIncome ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                            child: Icon(
                              isIncome ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                              color: isIncome ? const Color(0xFF15803D) : const Color(0xFFDC2626),
                            ),
                          ),
                          title: Text(t['description'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${t['date']} • ${t['category']}'),
                          trailing: Text(
                            '${isIncome ? '+' : '-'}₹${(t['amount'] as num).toStringAsFixed(0)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: isIncome ? const Color(0xFF15803D) : const Color(0xFFDC2626),
                            ),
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
