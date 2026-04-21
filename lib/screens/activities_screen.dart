import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/activity_service.dart';
import '../services/auth_service.dart';

class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  static const String _cacheKey = 'activities_cache_v1';
  static const String _queueKey = 'activities_offline_queue_v1';

  List<Map<String, dynamic>> _activities = [];
  List<Map<String, dynamic>> _offlineQueue = [];
  bool _isLoading = true;
  String? _farmId;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _loadCachedActivities();
    await _loadOfflineQueue();
    await _fetchActivities();
  }

  Future<void> _loadCachedActivities() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) return;
    final decoded = jsonDecode(raw);
    if (decoded is! List) return;
    if (!mounted) return;
    setState(() {
      _activities = List<Map<String, dynamic>>.from(decoded);
    });
  }

  Future<void> _saveCachedActivities() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(_activities));
  }

  Future<void> _loadOfflineQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_queueKey);
    if (raw == null || raw.isEmpty) return;
    final decoded = jsonDecode(raw);
    if (decoded is! List) return;
    _offlineQueue = List<Map<String, dynamic>>.from(decoded);
  }

  Future<void> _saveOfflineQueue() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_queueKey, jsonEncode(_offlineQueue));
  }

  Future<void> _fetchActivities() async {
    setState(() => _isLoading = true);
    try {
      final userInfo = await AuthService.getUserInfo();
      _farmId = userInfo?['farm_id']?.toString() ?? '1';

      await _syncOfflineQueue();

      final result = await ActivityService.getActivitiesByFarm(_farmId!);
      if (!mounted) return;

      setState(() {
        if (result['success'] == true) {
          final raw = result['data'] as List;
          _activities = List<Map<String, dynamic>>.from(raw);
          _activities.sort((a, b) =>
              DateTime.parse(a['activity_date'].toString()).compareTo(
                DateTime.parse(b['activity_date'].toString()),
              ));
        }
        _isLoading = false;
      });
      await _saveCachedActivities();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Offline mode: showing cached planner data'),
        ),
      );
    }
  }

  Future<void> _syncOfflineQueue() async {
    if (_offlineQueue.isEmpty || _farmId == null) {
      return;
    }
    final remaining = <Map<String, dynamic>>[];
    for (final item in _offlineQueue) {
      final result = await ActivityService.createActivity(
        farmId: _farmId!,
        activityName: item['activity_name']?.toString() ?? 'Task',
        activityDate: item['activity_date']?.toString() ??
            DateTime.now().toIso8601String(),
        activityType: 'General',
        description: item['description']?.toString() ?? '',
        status: item['status']?.toString() ?? 'Planned',
        priority: item['priority']?.toString() ?? 'Medium',
      );
      if (result['success'] != true) {
        remaining.add(item);
      }
    }
    _offlineQueue = remaining;
    await _saveOfflineQueue();
  }

  List<Map<String, dynamic>> get _timelineActivities {
    final start = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final end = start.add(const Duration(days: 1));

    final list = _activities.where((a) {
      final dt = DateTime.tryParse('${a['activity_date'] ?? ''}');
      if (dt == null) return false;
      return !dt.isBefore(start) && dt.isBefore(end);
    }).toList();

    list.sort((a, b) =>
        DateTime.parse(a['activity_date'].toString()).compareTo(
          DateTime.parse(b['activity_date'].toString()),
        ));
    return list;
  }

  int get _overdueCount => _activities.where((a) {
        final dt = DateTime.tryParse('${a['activity_date'] ?? ''}');
        final status = (a['status'] ?? '').toString().toLowerCase();
        return dt != null && dt.isBefore(DateTime.now()) && status != 'completed';
      }).length;

  String get _seasonalPrompt {
    final month = DateTime.now().month;
    if (month >= 11 || month <= 1) {
      return 'Seasonal prompt: Rainy season planting window active.';
    }
    if (month >= 4 && month <= 7) {
      return 'Seasonal prompt: Harvest and post-harvest planning window.';
    }
    return 'Seasonal prompt: Review soil prep and input stock levels.';
  }

  @override
  Widget build(BuildContext context) {
    final timeline = _timelineActivities;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Interactive Activity Planner'),
        backgroundColor: Colors.orange[800],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchActivities,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildPlannerInsights(),
                  const SizedBox(height: 12),
                  _buildDateStrip(),
                  const SizedBox(height: 12),
                  const Text(
                    'Task Sequence (drag to reorder)',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (timeline.isEmpty)
                    const Card(
                      child: ListTile(
                        title: Text('No tasks for selected date'),
                        subtitle: Text('Use + to add planting/harvesting/labor tasks'),
                      ),
                    )
                  else
                    ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: timeline.length,
                      onReorder: (oldIndex, newIndex) async {
                        final selectedIds = timeline
                            .map((e) => e['id']?.toString() ?? '')
                            .where((id) => id.isNotEmpty)
                            .toList();

                        if (newIndex > oldIndex) newIndex -= 1;
                        final movedId = selectedIds.removeAt(oldIndex);
                        selectedIds.insert(newIndex, movedId);

                        final movedActivity = _activities.firstWhere(
                          (a) => a['id']?.toString() == movedId,
                        );
                        _activities.removeWhere((a) => a['id']?.toString() == movedId);

                        final anchorId = selectedIds[newIndex];
                        final anchorIndex = _activities.indexWhere(
                          (a) => a['id']?.toString() == anchorId,
                        );
                        if (anchorIndex >= 0) {
                          _activities.insert(anchorIndex, movedActivity);
                        } else {
                          _activities.add(movedActivity);
                        }

                        if (mounted) {
                          setState(() {});
                        }
                        await _saveCachedActivities();
                      },
                      itemBuilder: (context, index) {
                        final activity = timeline[index];
                        return _buildTimelineCard(activity, Key(
                          (activity['id'] ?? activity['activity_name'] ?? index)
                              .toString(),
                        ));
                      },
                    ),
                  const SizedBox(height: 10),
                  const Text(
                    'All Tasks',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ..._activities.map((a) => _buildActivityCard(a)),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddActivityDialog(context),
        backgroundColor: Colors.orange[800],
        icon: const Icon(Icons.add_task),
        label: const Text('Add Task'),
      ),
    );
  }

  Widget _buildPlannerInsights() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _insightChip(
                    title: 'Overdue',
                    value: '$_overdueCount',
                    color: _overdueCount > 0 ? Colors.red : Colors.green,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _insightChip(
                    title: 'Offline Queue',
                    value: '${_offlineQueue.length}',
                    color: _offlineQueue.isNotEmpty ? Colors.orange : Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _seasonalPrompt,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (_overdueCount > 0)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Smart reminder: You have overdue activity tasks.',
                  style: TextStyle(color: Colors.red),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _insightChip({
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateStrip() {
    final base = DateTime.now();
    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 14,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final date = DateTime(base.year, base.month, base.day)
              .add(Duration(days: index - 3));
          final selected = date.year == _selectedDate.year &&
              date.month == _selectedDate.month &&
              date.day == _selectedDate.day;
          return InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => setState(() => _selectedDate = date),
            child: Container(
              width: 62,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: selected ? Colors.orange.shade700 : Colors.grey.shade100,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('EEE').format(date),
                    style: TextStyle(
                      color: selected ? Colors.white70 : Colors.grey.shade700,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    DateFormat('d').format(date),
                    style: TextStyle(
                      color: selected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimelineCard(Map<String, dynamic> activity, Key key) {
    final date = DateTime.tryParse('${activity['activity_date'] ?? ''}') ?? DateTime.now();
    final completed = (activity['status'] ?? '').toString().toLowerCase() == 'completed';

    return Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          completed ? Icons.check_circle : Icons.timeline,
          color: completed ? Colors.green : Colors.orange,
        ),
        title: Text(activity['activity_name']?.toString() ?? 'Task'),
        subtitle: Text(DateFormat('HH:mm - MMM dd').format(date)),
        trailing: const Icon(Icons.drag_handle),
      ),
    );
  }

  Widget _buildActivityCard(Map<String, dynamic> activity) {
    final dateString = activity['activity_date']?.toString() ?? DateTime.now().toIso8601String();
    final date = DateTime.parse(dateString);
    final isOverdue =
        date.isBefore(DateTime.now()) && activity['status'] != 'Completed';
    final color = isOverdue
        ? Colors.red
        : (activity['status'] == 'Completed' ? Colors.green : Colors.orange);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.3), width: 1),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(
            activity['status'] == 'Completed'
                ? Icons.check_circle
                : Icons.pending_actions,
            color: color,
          ),
        ),
        title: Text(
          activity['activity_name'] ?? 'Untitled Activity',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            decoration: activity['status'] == 'Completed'
                ? TextDecoration.lineThrough
                : null,
          ),
        ),
        subtitle: Text(
          'Due: ${DateFormat('MMM dd, yyyy').format(date)}',
          style: TextStyle(color: isOverdue ? Colors.red : Colors.grey[600]),
        ),
        trailing: _buildStatusChip(activity['status'] ?? 'Planned', color),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (activity['description'] != null &&
                    activity['description'].toString().isNotEmpty)
                  Text('Description: ${activity['description']}',
                      style: const TextStyle(fontSize: 14)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (activity['status'] != 'Completed')
                      ElevatedButton.icon(
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Mark Done'),
                        onPressed: () => _updateStatus(
                            activity['id'].toString(), 'Completed'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green),
                      ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () =>
                          _confirmDelete(activity['id'].toString()),
                    ),
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status,
        style:
            TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showAddActivityDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('New Activity Reminder'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: nameController,
                  decoration:
                      const InputDecoration(labelText: 'Activity Name')),
              TextField(
                  controller: descController,
                  decoration: const InputDecoration(labelText: 'Description')),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Due Date'),
                subtitle: Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    setDialogState(() => selectedDate = picked);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty || _farmId == null) {
                  return;
                }
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(this.context);

                final result = await ActivityService.createActivity(
                  farmId: _farmId!,
                  activityName: nameController.text.trim(),
                  activityDate: selectedDate.toIso8601String(),
                  activityType: 'General',
                  description: descController.text.trim(),
                  status: 'Planned',
                  priority: 'Medium',
                );

                if (!mounted) return;

                if (result['success'] == true) {
                  navigator.pop();
                  await _fetchActivities();
                  return;
                }

                _offlineQueue.add({
                  'activity_name': nameController.text.trim(),
                  'activity_date': selectedDate.toIso8601String(),
                  'description': descController.text.trim(),
                  'status': 'Planned',
                  'priority': 'Medium',
                });
                await _saveOfflineQueue();
                
                _activities.add({
                  'id': 'offline_${DateTime.now().millisecondsSinceEpoch}',
                  'activity_name': nameController.text.trim(),
                  'activity_date': selectedDate.toIso8601String(),
                  'description': descController.text.trim(),
                  'status': 'Planned',
                });
                await _saveCachedActivities();

                navigator.pop();
                setState(() {});
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Saved offline. Will sync when connection returns.'),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateStatus(String id, String status) async {
    await ActivityService.updateActivity(activityId: id, status: status);
    _fetchActivities();
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Activity?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context), child: const Text('No')),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              await ActivityService.deleteActivity(id);
              if (!mounted) return;
              navigator.pop();
              _fetchActivities();
            },
            child: const Text('Yes', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
