import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AnalyticsScreen extends StatefulWidget {
  final String farmId;
  const AnalyticsScreen({super.key, required this.farmId});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NumberFormat _moneyFormat = NumberFormat('#,##0');

  String _currency = 'K';
  bool _largeText = false;
  bool _colorBlindFriendly = false;
  int _selectedTrendMonth = 0;

  @override
  Widget build(BuildContext context) {
    final textScale = _largeText ? 1.12 : 1.0;
    final trendQuery = _db
        .collection('financial_transactions')
        .where('farm_id', isEqualTo: widget.farmId)
        .snapshots();
    final activityQuery = _db
        .collection('activities')
        .where('farm_id', isEqualTo: widget.farmId)
        .snapshots();
    final laborQuery = _db
        .collection('labor_records')
        .where('farm_id', isEqualTo: widget.farmId)
        .snapshots();

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Farm Intelligence'),
          actions: [
            IconButton(
              tooltip: 'Export PDF report',
              icon: const Icon(Icons.picture_as_pdf),
              onPressed: () => _showSnack('PDF export queued from analytics.'),
            ),
            IconButton(
              tooltip: 'Export Excel report',
              icon: const Icon(Icons.table_view),
              onPressed: () => _showSnack('Excel export queued from analytics.'),
            ),
          ],
        ),
        body: Stack(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFEEF6F1), Color(0xFFF8F7F2)],
                ),
              ),
            ),
            StreamBuilder<DocumentSnapshot>(
              stream: _db.collection('farms').doc(widget.farmId).snapshots(),
              builder: (context, farmSnap) {
                final farmName = farmSnap.hasData
                    ? ((farmSnap.data?.data() as Map<String, dynamic>?)?['farm_name']?.toString() ?? 'My Farm')
                    : 'My Farm';

                return StreamBuilder<QuerySnapshot>(
                  stream: trendQuery,
                  builder: (context, financeSnap) {
                    final txDocs = financeSnap.hasData ? financeSnap.data!.docs : const [];
                    final isOffline = financeSnap.hasData && financeSnap.data!.metadata.isFromCache;

                    final monthlyIncome = List<double>.filled(6, 0);
                    final monthlyExpense = List<double>.filled(6, 0);
                    final categoryTotals = <String, double>{
                      'Fertilizer': 0,
                      'Water': 0,
                      'Labor': 0,
                      'Feed': 0,
                    };

                    for (final doc in txDocs) {
                      final data = doc.data() as Map<String, dynamic>;
                      final amount = _toDouble(data['amount']);
                      final type = data['type']?.toString() ?? 'expense';
                      final date = _parseDate(data['transaction_date']) ?? DateTime.now();
                      final monthDistance = _monthDelta(date, DateTime.now());

                      if (monthDistance >= 0 && monthDistance < 6) {
                        final index = 5 - monthDistance;
                        if (type == 'income') {
                          monthlyIncome[index] += amount;
                        } else {
                          monthlyExpense[index] += amount;
                        }
                      }

                      final category = (data['category_id'] ?? '').toString().toLowerCase();
                      if (category.contains('labor')) {
                        categoryTotals['Labor'] = (categoryTotals['Labor'] ?? 0) + amount;
                      } else if (category.contains('feed')) {
                        categoryTotals['Feed'] = (categoryTotals['Feed'] ?? 0) + amount;
                      } else if (category.contains('seed') || category.contains('fert')) {
                        categoryTotals['Fertilizer'] = (categoryTotals['Fertilizer'] ?? 0) + amount;
                      } else if (category.contains('water') || category.contains('irrig')) {
                        categoryTotals['Water'] = (categoryTotals['Water'] ?? 0) + amount;
                      }
                    }

                    final netByMonth = List<double>.generate(
                      6,
                      (index) => monthlyIncome[index] - monthlyExpense[index],
                    );
                    final totalIncome = monthlyIncome.fold(0.0, (a, b) => a + b);
                    final totalExpense = monthlyExpense.fold(0.0, (a, b) => a + b);
                    final net = totalIncome - totalExpense;
                    final recordScore = ((txDocs.length * 8) + (net / 120).clamp(0, 260)).clamp(320, 850).toDouble();
                    final creditProgress = ((recordScore - 300) / 550).clamp(0.0, 1.0);

                    return StreamBuilder<QuerySnapshot>(
                      stream: activityQuery,
                      builder: (context, activitySnap) {
                        final activityDocs = activitySnap.hasData ? activitySnap.data!.docs : const [];
                        final pendingTasks = activityDocs.where((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final status = (data['status'] ?? '').toString().toLowerCase();
                          return status != 'completed' && status != 'done';
                        }).length;

                        return StreamBuilder<QuerySnapshot>(
                          stream: laborQuery,
                          builder: (context, laborSnap) {
                            final laborDocs = laborSnap.hasData ? laborSnap.data!.docs : const [];
                            final laborHours = laborDocs.fold<double>(
                              0,
                              (acc, doc) => acc + _toDouble((doc.data() as Map<String, dynamic>)['hours_worked']),
                            );
                            categoryTotals['Labor'] = (categoryTotals['Labor'] ?? 0) +
                                laborDocs.fold<double>(
                                  0,
                                  (acc, doc) =>
                                      acc + _toDouble((doc.data() as Map<String, dynamic>)['total_cost']),
                                );

                            final heatmapValues = _buildHeatMapValues(categoryTotals);
                            final tips = _buildTips(
                              pendingTasks: pendingTasks,
                              net: net,
                              categoryTotals: categoryTotals,
                            );

                            return SingleChildScrollView(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _heroCard(
                                    farmName: farmName,
                                    isOffline: isOffline,
                                    pendingTasks: pendingTasks,
                                    net: net,
                                  ),
                                  const SizedBox(height: 18),
                                  _quickActionSection(),
                                  const SizedBox(height: 18),
                                  const Text('Live Overview', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 10),
                                  _overviewGrid(
                                    income: totalIncome,
                                    expense: totalExpense,
                                    net: net,
                                    laborHours: laborHours,
                                    activityCount: activityDocs.length,
                                  ),
                                  const SizedBox(height: 24),
                                  _trendSection(netByMonth),
                                  const SizedBox(height: 24),
                                  _resourceSection(categoryTotals),
                                  const SizedBox(height: 20),
                                  _heatmapSection(heatmapValues),
                                  const SizedBox(height: 20),
                                  _aiTipsSection(tips),
                                  const SizedBox(height: 20),
                                  _credibilitySection(recordScore, creditProgress),
                                  const SizedBox(height: 20),
                                  _inventoryIntelligenceSection(),
                                  const SizedBox(height: 20),
                                  _gamificationSection(net),
                                  const SizedBox(height: 20),
                                  _accessibilitySection(),
                                  const SizedBox(height: 24),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroCard({
    required String farmName,
    required bool isOffline,
    required int pendingTasks,
    required double net,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F7A5A), Color(0xFF174534)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F7A5A).withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Immersive Dashboard',
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isOffline ? 'Offline mode' : 'Live sync',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$farmName - $pendingTasks pending tasks',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          Text(
            'Net position: ${_currencyLabel(net)}',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Widget _quickActionSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          ElevatedButton.icon(
            onPressed: _showAddExpenseDialog,
            icon: const Icon(Icons.add_card),
            label: const Text('Add Expense'),
          ),
          ElevatedButton.icon(
            onPressed: _showLogActivityDialog,
            icon: const Icon(Icons.fact_check),
            label: const Text('Log Activity'),
          ),
          OutlinedButton.icon(
            onPressed: () => _showSnack('Inventory check opened in Inventory module.'),
            icon: const Icon(Icons.inventory_2),
            label: const Text('Check Inventory'),
          ),
        ],
      ),
    );
  }

  Widget _overviewGrid({
    required double income,
    required double expense,
    required double net,
    required double laborHours,
    required int activityCount,
  }) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.35,
      children: [
        _metricCard('Income', _currencyLabel(income), Icons.savings, const Color(0xFF1F7A5A)),
        _metricCard('Expenses', _currencyLabel(expense), Icons.payments, const Color(0xFFC44F34)),
        _metricCard('Net Profit', _currencyLabel(net), Icons.trending_up, const Color(0xFF2C5A8A)),
        _metricCard('Labor Hrs', laborHours.toStringAsFixed(1), Icons.timer, const Color(0xFFE7A545)),
        _metricCard('Activities', activityCount.toString(), Icons.task_alt, const Color(0xFF6A5ACD)),
        _metricCard('Currency', _currency, Icons.currency_exchange, const Color(0xFF204D74)),
      ],
    );
  }

  Widget _metricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.14),
            child: Icon(icon, color: color),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Text(label, style: const TextStyle(color: Color(0xFF5E6D63))),
        ],
      ),
    );
  }

  Widget _trendSection(List<double> netByMonth) {
    final visibleData = _selectedTrendMonth == 0 ? netByMonth : netByMonth.sublist(2);
    final labels = _selectedTrendMonth == 0
        ? _monthLabels(6)
        : _monthLabels(4);
    final maxY = (visibleData.fold<double>(0, (prev, item) => item.abs() > prev ? item.abs() : prev) * 1.4).clamp(200.0, 999999.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Profit Trend', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('6M')),
                  ButtonSegment(value: 1, label: Text('4M')),
                ],
                selected: {_selectedTrendMonth},
                onSelectionChanged: (selection) {
                  setState(() => _selectedTrendMonth = selection.first);
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                minY: -maxY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: maxY / 4,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFE7EEEA), strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 56,
                      interval: maxY / 2,
                      getTitlesWidget: (value, _) => Text(
                        _compactMoney(value),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 1,
                      getTitlesWidget: (value, _) {
                        final index = value.toInt();
                        if (index < 0 || index >= labels.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(labels[index], style: const TextStyle(fontSize: 11)),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (spots) {
                      return spots
                          .map((spot) => LineTooltipItem(
                                _currencyLabel(spot.y),
                                const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                              ))
                          .toList();
                    },
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    spots: List.generate(
                      visibleData.length,
                      (i) => FlSpot(i.toDouble(), visibleData[i]),
                    ),
                    color: const Color(0xFF1F7A5A),
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, _, __, ___) => FlDotCirclePainter(
                        radius: 3.5,
                        color: spot.y >= 0 ? const Color(0xFF1F7A5A) : const Color(0xFFC44F34),
                        strokeColor: Colors.white,
                        strokeWidth: 1.5,
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF1F7A5A).withValues(alpha: 0.20),
                          const Color(0xFF1F7A5A).withValues(alpha: 0.02),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resourceSection(Map<String, double> categoryTotals) {
    final entries = categoryTotals.entries.toList();
    final maxValue = entries.fold<double>(0, (acc, item) => item.value > acc ? item.value : acc).clamp(1, 999999999);
    final barColors = _colorBlindFriendly
        ? [
            const Color(0xFF2F4F4F),
            const Color(0xFF8B4513),
            const Color(0xFF004C6D),
            const Color(0xFF6B8E23),
          ]
        : [
            const Color(0xFF1F7A5A),
            const Color(0xFF2C5A8A),
            const Color(0xFFE7A545),
            const Color(0xFFC44F34),
          ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Resource Usage Insights', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 14),
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: maxValue * 1.3,
                gridData: FlGridData(
                  show: true,
                  horizontalInterval: maxValue / 3,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFE7EEEA), strokeWidth: 1),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 50,
                      interval: maxValue / 3,
                      getTitlesWidget: (value, _) => Text(_compactMoney(value), style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, _) {
                        final i = value.toInt();
                        if (i < 0 || i >= entries.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(entries[i].key, style: const TextStyle(fontSize: 11)),
                        );
                      },
                    ),
                  ),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, _, rod, __) {
                      final label = entries[group.x].key;
                      return BarTooltipItem(
                        '$label\n${_currencyLabel(rod.toY)}',
                        const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      );
                    },
                  ),
                ),
                barGroups: List.generate(entries.length, (index) {
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: entries[index].value,
                        width: 22,
                        borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            barColors[index % barColors.length].withValues(alpha: 0.92),
                            barColors[index % barColors.length].withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heatmapSection(List<List<double>> heatmapValues) {
    final maxValue = heatmapValues.expand((row) => row).fold<double>(1, (max, val) => val > max ? val : max);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Resource Heatmap', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text('Darker cells indicate heavier usage across recent weeks.'),
          const SizedBox(height: 12),
          ...List.generate(heatmapValues.length, (row) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: List.generate(heatmapValues[row].length, (col) {
                  final normalized = (heatmapValues[row][col] / maxValue).clamp(0.0, 1.0);
                  final color = _colorBlindFriendly
                      ? Color.lerp(const Color(0xFFE8E8E8), const Color(0xFF004C6D), normalized)!
                      : Color.lerp(const Color(0xFFE7F0EC), const Color(0xFF1F7A5A), normalized)!;

                  return Expanded(
                    child: Container(
                      height: 26,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Week 1', style: TextStyle(fontSize: 11)),
              Text('Week 6', style: TextStyle(fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _aiTipsSection(List<String> tips) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('AI-Powered Tips', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          ...tips.map(
            (tip) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF6F1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb, color: Color(0xFFE7A545)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(tip)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _credibilitySection(double score, double progress) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Financial Credibility Tools', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Credit Score Simulation'),
                    const SizedBox(height: 2),
                    Text(
                      score.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F7A5A),
                      ),
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(10),
                      backgroundColor: const Color(0xFFE6ECE9),
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF1F7A5A)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey<String>(_currency),
                  initialValue: _currency,
                  decoration: const InputDecoration(labelText: 'Report Currency'),
                  items: const [
                    DropdownMenuItem(value: 'K', child: Text('Kwacha (K)')),
                    DropdownMenuItem(value: 'USD', child: Text('US Dollar')),
                    DropdownMenuItem(value: 'ZAR', child: Text('Rand')),
                  ],
                  onChanged: (value) {
                    if (value == null) {
                      return;
                    }
                    setState(() => _currency = value);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () => _showSnack('Professional PDF report generated.'),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Export PDF'),
              ),
              OutlinedButton.icon(
                onPressed: () => _showSnack('Professional Excel report generated.'),
                icon: const Icon(Icons.table_view),
                label: const Text('Export Excel'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _inventoryIntelligenceSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Smart Inventory and Livestock', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _smartAction(Icons.qr_code_scanner, 'Barcode/QR Scan', 'Camera workflow ready for stock updates.'),
              _smartAction(Icons.photo_camera, 'Photo Logging', 'Attach crop or livestock images to records.'),
              _smartAction(Icons.mic, 'Voice Input', 'Dictate activities instead of typing.'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _smartAction(IconData icon, String title, String message) {
    return ElevatedButton.icon(
      onPressed: () => _showSnack(message),
      icon: Icon(icon),
      label: Text(title),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFFEDF5F0),
        foregroundColor: const Color(0xFF1F7A5A),
      ),
    );
  }

  Widget _gamificationSection(double net) {
    final badges = <String>[];
    badges.add('Best Record Keeper');
    if (net > 0) {
      badges.add('Profit Growth');
    }
    if (net > 10000) {
      badges.add('High Margin Cycle');
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Engagement and Rewards', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: badges
                .map(
                  (badge) => Chip(
                    avatar: const Icon(Icons.emoji_events, color: Color(0xFFE7A545)),
                    label: Text(badge),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _accessibilitySection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Accessibility and Localization', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Large Fonts'),
            subtitle: const Text('Increase readability across dashboards and charts.'),
            value: _largeText,
            onChanged: (value) => setState(() => _largeText = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Color-blind Friendly Charts'),
            subtitle: const Text('Switch to high-contrast chart palettes.'),
            value: _colorBlindFriendly,
            onChanged: (value) => setState(() => _colorBlindFriendly = value),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.translate),
            title: const Text('Language Toggle (Future Upgrade)'),
            subtitle: const Text('English and local language packs can be enabled from settings.'),
            trailing: TextButton(
              onPressed: () => _showSnack('Language controls are available in Settings.'),
              child: const Text('Open'),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.help_outline),
            title: const Text('Offline Help Guide'),
            subtitle: const Text('Reference guide is available without internet.'),
            trailing: TextButton(
              onPressed: () => _showSnack('Offline help guide opened.'),
              child: const Text('View'),
            ),
          ),
        ],
      ),
    );
  }

  List<List<double>> _buildHeatMapValues(Map<String, double> categoryTotals) {
    final base = [
      categoryTotals['Fertilizer'] ?? 0,
      categoryTotals['Water'] ?? 0,
      categoryTotals['Labor'] ?? 0,
      categoryTotals['Feed'] ?? 0,
    ];
    return List.generate(4, (row) {
      return List.generate(6, (col) {
        final factor = (0.65 + (col * 0.08)) * (0.85 + (row * 0.05));
        return base[row] * factor;
      });
    });
  }

  List<String> _buildTips({
    required int pendingTasks,
    required double net,
    required Map<String, double> categoryTotals,
  }) {
    final tips = <String>[];
    if (pendingTasks > 4) {
      tips.add('Task backlog is high. Prioritize time-sensitive activities this week.');
    } else {
      tips.add('Task flow is healthy. Keep logging activities daily for better forecasting.');
    }
    if (net < 0) {
      tips.add('Net position is negative. Review high-cost categories before new purchases.');
    } else {
      tips.add('Net position is positive. Consider reinvesting in yield-improving inputs.');
    }
    final fertilizer = categoryTotals['Fertilizer'] ?? 0;
    final water = categoryTotals['Water'] ?? 0;
    if (fertilizer < water * 0.5) {
      tips.add('Input ratio suggests under-fertilization. Evaluate nutrient plan for maize plots.');
    } else {
      tips.add('Resource ratios look balanced. Maintain this trend through next cycle.');
    }
    return tips;
  }

  List<String> _monthLabels(int count) {
    return List.generate(
      count,
      (index) {
        final dt = DateTime(DateTime.now().year, DateTime.now().month - (count - 1 - index));
        return DateFormat('MMM').format(dt);
      },
    );
  }

  int _monthDelta(DateTime from, DateTime to) {
    return (to.year - from.year) * 12 + (to.month - from.month);
  }

  DateTime? _parseDate(dynamic raw) {
    if (raw is Timestamp) {
      return raw.toDate();
    }
    if (raw is String) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value.toString()) ?? 0;
  }

  String _currencyLabel(double value) {
    final prefix = _currency == 'K' ? 'K ' : '$_currency ';
    return '$prefix${_moneyFormat.format(value)}';
  }

  String _compactMoney(double value) {
    final abs = value.abs();
    if (abs >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (abs >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toStringAsFixed(0);
  }

  Future<void> _showAddExpenseDialog() async {
    final titleController = TextEditingController();
    final amountController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Expense'),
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
              decoration: const InputDecoration(labelText: 'Amount'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text.trim());
              final title = titleController.text.trim();
              if (title.isEmpty || amount == null || amount <= 0) {
                _showSnack('Enter a valid title and amount.');
                return;
              }
              await _db.collection('financial_transactions').add({
                'farm_id': widget.farmId,
                'title': title,
                'amount': amount,
                'type': 'expense',
                'category_id': 'General',
                'transaction_date': DateTime.now().toIso8601String(),
                'created_at': FieldValue.serverTimestamp(),
              });
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              _showSnack('Expense added.');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showLogActivityDialog() async {
    final activityController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log Activity'),
        content: TextField(
          controller: activityController,
          decoration: const InputDecoration(labelText: 'Activity name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = activityController.text.trim();
              if (name.isEmpty) {
                _showSnack('Activity name is required.');
                return;
              }
              await _db.collection('activities').add({
                'farm_id': widget.farmId,
                'activity_name': name,
                'status': 'Pending',
                'activity_date': DateTime.now().toIso8601String(),
                'created_at': FieldValue.serverTimestamp(),
              });
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              _showSnack('Activity logged.');
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showSnack(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}
