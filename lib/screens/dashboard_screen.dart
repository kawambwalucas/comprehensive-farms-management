import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../services/auth_service.dart';
import '../services/farm_service.dart';
import 'activities_screen.dart';
import 'analytics_screen.dart';
import 'crop_list_screen.dart';
import 'farms_list_screen.dart';
import 'financial_screen.dart';
import 'livestock_list_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final String? _uid = AuthService.currentUser?.uid;

  String? _farmId;
  bool _isLoading = true;
  int _selectedTab = 0;
  String _greetingName = 'Farmer';
  String? _farmDisplayName;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _loadUserContext();
  }

  Future<void> _loadUserContext() async {
    final userInfo = await AuthService.getUserInfo();
    final authUser = AuthService.currentUser;
    if (!mounted) {
      return;
    }

    var name = userInfo?['full_name']?.toString() ?? authUser?.displayName ?? '';
    if (name.isEmpty) {
      name = 'Farmer';
    }

    final fid = userInfo?['farm_id']?.toString();
    String? farmLabel;
    if (fid != null) {
      final farm = await FarmService.getFarmById(fid);
      farmLabel = farm?['farm_name']?.toString();
    }

    setState(() {
      _farmId = fid;
      _greetingName = name;
      _farmDisplayName = farmLabel;
      _photoUrl = userInfo?['photo_url']?.toString() ?? authUser?.photoURL;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_uid == null) {
      return const Scaffold(body: Center(child: Text('Please log in')));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_tabTitle),
        actions: [
          PopupMenuButton<String>(
            onSelected: _onContextAction,
            itemBuilder: (_) => _contextMenuItems,
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await AuthService.logout();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFFEDF5F0), Color(0xFFF8F7F2)],
                    ),
                  ),
                ),
                IndexedStack(
                  index: _selectedTab,
                  children: [
                    _buildFarmTab(),
                    _buildInventoryTab(),
                    _buildFinanceTab(),
                    _buildReportsTab(),
                    _buildSettingsTab(),
                  ],
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.agriculture), label: 'Farm'),
          NavigationDestination(icon: Icon(Icons.inventory_2), label: 'Inventory'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Finance'),
          NavigationDestination(icon: Icon(Icons.assessment), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  String get _tabTitle {
    switch (_selectedTab) {
      case 0:
        return 'Farm Dashboard';
      case 1:
        return 'Inventory Center';
      case 2:
        return 'Finance Hub';
      case 3:
        return 'Reports and Insights';
      case 4:
        return 'Settings';
      default:
        return 'Farm Dashboard';
    }
  }

  List<PopupMenuEntry<String>> get _contextMenuItems {
    switch (_selectedTab) {
      case 0:
        return const [
          PopupMenuItem(value: 'add_expense', child: Text('Add Expense')),
          PopupMenuItem(value: 'log_activity', child: Text('Log Activity')),
          PopupMenuItem(value: 'check_inventory', child: Text('Check Inventory')),
        ];
      case 1:
        return const [
          PopupMenuItem(value: 'open_crops', child: Text('Manage Crops')),
          PopupMenuItem(value: 'open_livestock', child: Text('Manage Livestock')),
          PopupMenuItem(value: 'open_farms', child: Text('Manage Farms')),
        ];
      case 2:
        return const [
          PopupMenuItem(value: 'open_finance', child: Text('Add Income or Expense')),
          PopupMenuItem(value: 'export_finance', child: Text('Generate Report')),
        ];
      case 3:
        return const [
          PopupMenuItem(value: 'open_analytics', child: Text('Open Full Analytics')),
          PopupMenuItem(value: 'export_pdf', child: Text('Export PDF')),
          PopupMenuItem(value: 'export_excel', child: Text('Export Excel')),
        ];
      default:
        return const [
          PopupMenuItem(value: 'open_settings', child: Text('Open Settings Screen')),
          PopupMenuItem(value: 'open_profile', child: Text('Profile Customization')),
        ];
    }
  }

  void _onContextAction(String action) {
    switch (action) {
      case 'add_expense':
        _showAddExpenseDialog();
        break;
      case 'log_activity':
        _showLogActivityDialog();
        break;
      case 'check_inventory':
      case 'open_crops':
        _navigateTo(context, 'crops');
        break;
      case 'open_livestock':
        _navigateTo(context, 'livestock');
        break;
      case 'open_farms':
        _navigateTo(context, 'farms');
        break;
      case 'open_finance':
        _navigateTo(context, 'financial');
        break;
      case 'open_analytics':
        _navigateTo(context, 'analytics');
        break;
      case 'open_settings':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        );
        break;
      case 'open_profile':
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ProfileScreen()),
        );
        break;
      case 'export_finance':
      case 'export_pdf':
      case 'export_excel':
        _showSnack('Report export is available in analytics workflows.');
        break;
    }
  }

  Widget? _buildFloatingActionButton() {
    if (_selectedTab == 0) {
      return FloatingActionButton.extended(
        onPressed: _showAddExpenseDialog,
        icon: const Icon(Icons.add),
        label: const Text('Quick Expense'),
      );
    }
    if (_selectedTab == 2) {
      return FloatingActionButton.extended(
        onPressed: () => _navigateTo(context, 'financial'),
        icon: const Icon(Icons.account_balance_wallet),
        label: const Text('Finance Ledger'),
      );
    }
    return null;
  }

  Widget _buildFarmTab() {
    return RefreshIndicator(
      onRefresh: _loadUserContext,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeHeader(),
            const SizedBox(height: 14),
            _buildQuickGlanceRow(),
            const SizedBox(height: 18),
            _buildQuickActions(),
            const SizedBox(height: 18),
            const Text('Smart Alerts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildSmartAlerts(),
            const SizedBox(height: 22),
            const Text('Live Farm Stats', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            _buildStatGrid(),
            const SizedBox(height: 22),
            const Text('Financial Overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildFinancialSummary(),
            const SizedBox(height: 22),
            const Text('Upcoming Activities', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _buildRecentActivities(),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _navigateTo(context, 'analytics'),
                icon: const Icon(Icons.bar_chart),
                label: const Text('Open Full Analytics'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFF1F7A5A),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInventoryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Inventory and Livestock',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text('Track stock and livestock from one module with fast actions.'),
          const SizedBox(height: 18),
          _buildProductionStatRow(),
          const SizedBox(height: 16),
          _actionTile(
            title: 'Open Crop Inventory',
            subtitle: 'Seeds, planted crop counts, and growth logs',
            icon: Icons.grass,
            color: const Color(0xFF1F7A5A),
            onTap: () => _navigateTo(context, 'crops'),
          ),
          _actionTile(
            title: 'Open Livestock Records',
            subtitle: 'Animal counts, growth, and production records',
            icon: Icons.pets,
            color: const Color(0xFF2C5A8A),
            onTap: () => _navigateTo(context, 'livestock'),
          ),
          _actionTile(
            title: 'Manage Farm Setup',
            subtitle: 'Add or remove farms and switch operations',
            icon: Icons.landscape,
            color: const Color(0xFFE7A545),
            onTap: () => _navigateTo(context, 'farms'),
          ),
        ],
      ),
    );
  }

  Widget _buildFinanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Finance Dashboard', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Monitor income, expenses, and bank-ready records in real time.'),
          const SizedBox(height: 16),
          _buildFinancialSummary(),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Multi-Currency Support', style: TextStyle(fontWeight: FontWeight.w700)),
                SizedBox(height: 8),
                Text('Base currency is ready for K, USD, and ZAR conversion in reports.'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _navigateTo(context, 'financial'),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open Finance Workspace'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Reports and Credit Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Generate professional records for partners, banks, and audits.'),
          const SizedBox(height: 16),
          _buildCreditScorePreview(),
          const SizedBox(height: 14),
          _actionTile(
            title: 'Open Analytics',
            subtitle: 'Interactive trends, resource heatmaps, and recommendations',
            icon: Icons.insights,
            color: const Color(0xFF1F7A5A),
            onTap: () => _navigateTo(context, 'analytics'),
          ),
          _actionTile(
            title: 'Generate PDF Report',
            subtitle: 'Styled report output ready for review',
            icon: Icons.picture_as_pdf,
            color: const Color(0xFFB94E31),
            onTap: () => _showSnack('PDF export initiated from analytics workflows.'),
          ),
          _actionTile(
            title: 'Generate Excel Report',
            subtitle: 'Spreadsheet output for financial verification',
            icon: Icons.table_view,
            color: const Color(0xFF2C5A8A),
            onTap: () => _showSnack('Excel export initiated from analytics workflows.'),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('App Essentials', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Theme mode, profile branding, security, and backups are centralized here.'),
          const SizedBox(height: 16),
          _actionTile(
            title: 'Theme and Accessibility',
            subtitle: 'Dark mode, language, and notification controls',
            icon: Icons.dark_mode,
            color: const Color(0xFF2C5A8A),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          _actionTile(
            title: 'Profile Customization',
            subtitle: 'Farmer image, identity, and farm branding',
            icon: Icons.account_circle,
            color: const Color(0xFF1F7A5A),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          _actionTile(
            title: 'Security and Auth',
            subtitle: 'Firebase auth and biometric unlock integration point',
            icon: Icons.lock,
            color: const Color(0xFFB94E31),
            onTap: () => _showSnack('Biometric unlock hooks can be connected in auth settings.'),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeHeader() {
    final farmLine = _farmDisplayName != null && _farmDisplayName!.isNotEmpty
        ? "Welcome back, ${_farmDisplayName!}!"
        : "Welcome back, $_greetingName!";
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F7A5A), Color(0xFF133D2D)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F7A5A).withValues(alpha: 0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: Colors.white24,
            backgroundImage: (_photoUrl != null && _photoUrl!.isNotEmpty) ? NetworkImage(_photoUrl!) : null,
            child: (_photoUrl == null || _photoUrl!.isEmpty)
                ? const Icon(Icons.agriculture, size: 36, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  farmLine,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Empowering Your Farm, One Record at a Time.',
                  style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.3),
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormat('EEEE, MMMM d').format(DateTime.now()),
                  style: const TextStyle(color: Colors.white60, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickGlanceRow() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 400;
        if (narrow) {
          return Column(
            children: [
              _glanceCardPendingTasks(),
              const SizedBox(height: 10),
              _glanceCardLivestock(),
              const SizedBox(height: 10),
              _glanceCardBalance(),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _glanceCardPendingTasks()),
            const SizedBox(width: 10),
            Expanded(child: _glanceCardLivestock()),
            const SizedBox(width: 10),
            Expanded(child: _glanceCardBalance()),
          ],
        );
      },
    );
  }

  Widget _glanceCardPendingTasks() {
    Query q = _db.collection('activities');
    if (_farmId != null) {
      q = q.where('farm_id', isEqualTo: _farmId);
    } else {
      q = q.where('user_id', isEqualTo: _uid);
    }

    return _miniStatCard(
      label: 'Tasks pending',
      color: const Color(0xFF1F7A5A),
      stream: q.snapshots(),
      mapCount: (docs) {
        var c = 0;
        for (final d in docs) {
          final m = d.data() as Map<String, dynamic>;
          if ((m['status']?.toString() ?? '') == 'Pending') c++;
        }
        return c;
      },
    );
  }

  Widget _glanceCardLivestock() {
    Query q = _db.collection('livestock');
    if (_farmId != null) {
      q = q.where('farm_id', isEqualTo: _farmId);
    } else {
      q = q.where('user_id', isEqualTo: _uid);
    }
    return _miniStatCard(
      label: 'Livestock',
      color: const Color(0xFF8B5A2B),
      stream: q.snapshots(),
      mapCount: (docs) => docs.length,
    );
  }

  Widget _glanceCardBalance() {
    Query query = _db.collection('financial_transactions');
    if (_farmId != null) {
      query = query.where('farm_id', isEqualTo: _farmId);
    } else {
      query = query.where('user_id', isEqualTo: _uid);
    }
    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        double income = 0;
        double expense = 0;
        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final amount = _toDouble(data['amount']);
            if (data['type'] == 'income') {
              income += amount;
            } else {
              expense += amount;
            }
          }
        }
        final bal = income - expense;
        return _glanceShell(
          label: 'Balance',
          value: 'K${bal.toStringAsFixed(0)}',
          color: const Color(0xFFE7A545),
        );
      },
    );
  }

  Widget _miniStatCard({
    required String label,
    required Color color,
    required Stream<QuerySnapshot> stream,
    required int Function(List<QueryDocumentSnapshot>) mapCount,
  }) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        final n = snapshot.hasData ? mapCount(snapshot.data!.docs) : 0;
        return _glanceShell(
          label: label,
          value: '$n',
          color: color,
        );
      },
    );
  }

  Widget _glanceShell({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF4A594F))),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ActionChip(
          avatar: const Icon(Icons.add_card, size: 18),
          label: const Text('Add Expense'),
          onPressed: _showAddExpenseDialog,
        ),
        ActionChip(
          avatar: const Icon(Icons.fact_check, size: 18),
          label: const Text('Log Activity'),
          onPressed: _showLogActivityDialog,
        ),
        ActionChip(
          avatar: const Icon(Icons.inventory_2, size: 18),
          label: const Text('Check Inventory'),
          onPressed: () => _navigateTo(context, 'crops'),
        ),
      ],
    );
  }

  Widget _buildSmartAlerts() {
    if (_farmId == null) {
      return _alertCard(
        icon: Icons.warning_amber,
        color: const Color(0xFFC44F34),
        title: 'No active farm selected',
        detail: 'Create or select a farm to activate live alerts and analytics.',
      );
    }

    final activities = _db.collection('activities').where('farm_id', isEqualTo: _farmId);
    final transactions = _db.collection('financial_transactions').where('farm_id', isEqualTo: _farmId);

    return StreamBuilder<QuerySnapshot>(
      stream: activities.snapshots(),
      builder: (context, activitiesSnap) {
        return StreamBuilder<QuerySnapshot>(
          stream: transactions.snapshots(),
          builder: (context, txSnap) {
            final activityCount = activitiesSnap.hasData ? activitiesSnap.data!.docs.length : 0;

            double income = 0;
            double expense = 0;
            if (txSnap.hasData) {
              for (final doc in txSnap.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                final amount = _toDouble(data['amount']);
                if (data['type'] == 'income') {
                  income += amount;
                } else {
                  expense += amount;
                }
              }
            }

            if (activityCount == 0) {
              return _alertCard(
                icon: Icons.event_busy,
                color: const Color(0xFF2C5A8A),
                title: 'No upcoming tasks logged',
                detail: 'Add this week activities to stay on schedule.',
              );
            }
            if (expense > income && income > 0) {
              return _alertCard(
                icon: Icons.priority_high,
                color: const Color(0xFFC44F34),
                title: 'Expense pressure detected',
                detail: 'Expenses are above income. Review feed, labor, and supply costs.',
              );
            }
            return _alertCard(
              icon: Icons.verified,
              color: const Color(0xFF1F7A5A),
              title: 'Operations look stable',
              detail: 'Tasks and finance records are updated for your current farm.',
            );
          },
        );
      },
    );
  }

  Widget _alertCard({
    required IconData icon,
    required Color color,
    required String title,
    required String detail,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(detail, style: const TextStyle(color: Color(0xFF4A594F))),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatGrid() {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildStreamStatCard('farms', Icons.landscape, 'Farms', Colors.green, 'farms'),
        _buildStreamStatCard('crops', Icons.agriculture, 'Crops', Colors.orange, 'crops'),
        _buildStreamStatCard('livestock', Icons.pets, 'Livestock', Colors.blue, 'livestock'),
        _buildStreamStatCard('activities', Icons.task_alt, 'Tasks', Colors.purple, 'activities'),
      ],
    );
  }

  Widget _buildProductionStatRow() {
    return Row(
      children: [
        Expanded(
          child: _buildStreamStatCard(
            'crops',
            Icons.grass,
            'Crops',
            const Color(0xFF1F7A5A),
            'crops',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStreamStatCard(
            'livestock',
            Icons.pets,
            'Livestock',
            const Color(0xFF2C5A8A),
            'livestock',
          ),
        ),
      ],
    );
  }

  Widget _buildStreamStatCard(
    String collection,
    IconData icon,
    String label,
    Color color,
    String target,
  ) {
    Query query = _db.collection(collection);
    if (collection == 'farms') {
      query = query.where('user_id', isEqualTo: _uid);
    } else if (_farmId != null) {
      query = query.where('farm_id', isEqualTo: _farmId);
    } else {
      query = query.where('user_id', isEqualTo: _uid);
    }

    return InkWell(
      onTap: () => _navigateTo(context, target),
      borderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        color: Colors.white,
        child: StreamBuilder<QuerySnapshot>(
          stream: query.snapshots(),
          builder: (context, snapshot) {
            final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: color.withValues(alpha: 0.14),
                    child: Icon(icon, size: 24, color: color),
                  ),
                  const SizedBox(height: 8),
                  Text(count.toString(), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  Text(label, style: const TextStyle(color: Color(0xFF68786E))),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFinancialSummary() {
    Query query = _db.collection('financial_transactions');
    if (_farmId != null) {
      query = query.where('farm_id', isEqualTo: _farmId);
    } else {
      query = query.where('user_id', isEqualTo: _uid);
    }

    return InkWell(
      onTap: () => _navigateTo(context, 'financial'),
      borderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: StreamBuilder<QuerySnapshot>(
          stream: query.snapshots(),
          builder: (context, snapshot) {
            double income = 0;
            double expense = 0;
            if (snapshot.hasData) {
              for (final doc in snapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                final amount = _toDouble(data['amount']);
                if (data['type'] == 'income') {
                  income += amount;
                } else {
                  expense += amount;
                }
              }
            }

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildFinanceCol('Income', income, Colors.green),
                  _divider(),
                  _buildFinanceCol('Expense', expense, Colors.red),
                  _divider(),
                  _buildFinanceCol('Balance', income - expense, Colors.blue),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _divider() {
    return Container(width: 1, height: 44, color: const Color(0xFFDDE4E0));
  }

  Widget _buildFinanceCol(String label, double amount, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(
          'K${amount.toStringAsFixed(0)}',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }

  Widget _buildRecentActivities() {
    Query query = _db.collection('activities');
    if (_farmId != null) {
      query = query.where('farm_id', isEqualTo: _farmId);
    } else {
      query = query.where('user_id', isEqualTo: _uid);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.orderBy('activity_date', descending: true).limit(3).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: Text('No upcoming tasks')),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final activity = snapshot.data!.docs[index].data() as Map<String, dynamic>;
            final status = activity['status']?.toString() ?? 'Pending';
            final date = _formatDate(activity['activity_date']);

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 0,
              child: ListTile(
                leading: const Icon(Icons.calendar_today, color: Colors.orange),
                title: Text(activity['activity_name']?.toString() ?? 'Task'),
                subtitle: Text(date),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C5A8A).withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2C5A8A)),
                  ),
                ),
                onTap: () => _navigateTo(context, 'activities'),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCreditScorePreview() {
    final txQuery = _farmId == null
        ? _db.collection('financial_transactions').where('user_id', isEqualTo: _uid)
        : _db.collection('financial_transactions').where('farm_id', isEqualTo: _farmId);

    return StreamBuilder<QuerySnapshot>(
      stream: txQuery.snapshots(),
      builder: (context, snapshot) {
        final txCount = snapshot.hasData ? snapshot.data!.docs.length : 0;

        double income = 0;
        double expense = 0;
        if (snapshot.hasData) {
          for (final doc in snapshot.data!.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final amount = _toDouble(data['amount']);
            if (data['type'] == 'income') {
              income += amount;
            } else {
              expense += amount;
            }
          }
        }

        final score = ((txCount * 8) + ((income - expense) / 100).clamp(0, 250)).clamp(320, 850).toDouble();
        final progress = ((score - 300) / 550).clamp(0.0, 1.0);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Credit Score Simulation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                score.toStringAsFixed(0),
                style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: Color(0xFF1F7A5A)),
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                borderRadius: BorderRadius.circular(10),
                backgroundColor: const Color(0xFFE6ECE9),
                valueColor: const AlwaysStoppedAnimation(Color(0xFF1F7A5A)),
              ),
              const SizedBox(height: 8),
              const Text('Higher score reflects consistent records and stronger net performance.'),
            ],
          ),
        );
      },
    );
  }

  Widget _actionTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  void _navigateTo(BuildContext context, String target) {
    if (_farmId == null && target != 'farms') {
      _showSnack('Please create or select a farm first.');
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const FarmsListScreen()),
      ).then((_) => _loadUserContext());
      return;
    }

    late final Widget screen;
    switch (target) {
      case 'farms':
        screen = const FarmsListScreen();
        break;
      case 'crops':
        screen = CropListScreen(farmId: _farmId!);
        break;
      case 'livestock':
        screen = LivestockListScreen(farmId: _farmId!);
        break;
      case 'activities':
        screen = const ActivitiesScreen();
        break;
      case 'financial':
        screen = FinancialScreen(farmId: _farmId!);
        break;
      case 'analytics':
        screen = AnalyticsScreen(farmId: _farmId!);
        break;
      default:
        return;
    }

    Navigator.push(context, MaterialPageRoute(builder: (_) => screen)).then((_) => _loadUserContext());
  }

  Future<void> _showAddExpenseDialog() async {
    if (_farmId == null || _uid == null) {
      _showSnack('Create or select a farm first.');
      return;
    }

    final titleController = TextEditingController();
    final amountController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Quick Add Expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountController,
                decoration: const InputDecoration(labelText: 'Amount (K)'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final navigator = Navigator.of(dialogContext);
                final amount = double.tryParse(amountController.text.trim());
                final title = titleController.text.trim();
                if (title.isEmpty || amount == null || amount <= 0) {
                  _showSnack('Enter a valid title and amount.');
                  return;
                }

                await _db.collection('financial_transactions').add({
                  'farm_id': _farmId,
                  'user_id': _uid,
                  'title': title,
                  'amount': amount,
                  'type': 'expense',
                  'category_id': 'General',
                  'transaction_date': DateTime.now().toIso8601String(),
                  'created_at': FieldValue.serverTimestamp(),
                });

                if (!dialogContext.mounted) {
                  return;
                }
                navigator.pop();
                _showSnack('Expense added.');
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showLogActivityDialog() async {
    if (_farmId == null || _uid == null) {
      _showSnack('Create or select a farm first.');
      return;
    }

    final nameController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Quick Log Activity'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Activity name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final navigator = Navigator.of(dialogContext);
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  _showSnack('Activity name is required.');
                  return;
                }

                await _db.collection('activities').add({
                  'farm_id': _farmId,
                  'user_id': _uid,
                  'activity_name': name,
                  'activity_date': DateTime.now().toIso8601String(),
                  'status': 'Pending',
                  'created_at': FieldValue.serverTimestamp(),
                });

                if (!dialogContext.mounted) {
                  return;
                }
                navigator.pop();
                _showSnack('Activity logged.');
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  String _formatDate(dynamic raw) {
    if (raw is Timestamp) {
      return DateFormat('dd MMM yyyy').format(raw.toDate());
    }
    if (raw is String) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        return DateFormat('dd MMM yyyy').format(parsed);
      }
      return raw;
    }
    return 'No date';
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value.toString()) ?? 0;
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
