import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/farm_service.dart';

/// Guided setup with a visible progress bar. Completes Firestore `onboarding_completed`.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onComplete});

  final VoidCallback onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  final _nameController = TextEditingController();
  final _farmNameController = TextEditingController();
  final _locationController = TextEditingController();
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncProgress());
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _farmNameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  double get _progress => (_page + 1) / 3;

  Future<void> _syncProgress() async {
    await AuthService.updateSetupProgress((100 * (_page + 1) / 3).round());
  }

  Future<void> _finish() async {
    await AuthService.completeOnboarding();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.emoji_events, color: Color(0xFFE7A545)),
            SizedBox(width: 8),
            Text('Farm Ready!'),
          ],
        ),
        content: const Text(
          'You earned the Farm Ready badge. Your guided setup is complete — add crops, livestock, and expenses anytime from the dashboard.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Go to dashboard'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome to Agricore'),
        backgroundColor: const Color(0xFF1F7A5A),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Setup progress',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 10,
                    backgroundColor: const Color(0xFFE6ECE9),
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF1F7A5A)),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${(_progress * 100).round()}% complete',
                  style: const TextStyle(color: Color(0xFF68786E)),
                ),
              ],
            ),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              onPageChanged: (i) {
                setState(() => _page = i);
                _syncProgress();
              },
              children: [
                _buildStepIntro(),
                _buildStepProfile(),
                _buildStepFarm(),
              ],
            ),
          ),
          _buildNav(),
        ],
      ),
    );
  }

  Widget _buildStepIntro() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Empowering Your Farm, One Record at a Time.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF142019),
                ),
          ),
          const SizedBox(height: 16),
          const Text(
            'In a few quick steps you will add your name, create your farm, and be ready to log crops and money.',
            style: TextStyle(fontSize: 16, height: 1.4),
          ),
          const SizedBox(height: 24),
          const _TutorialCallout(
            icon: Icons.eco,
            title: 'Add your first crop',
            subtitle: 'From Inventory → Crops after setup.',
          ),
          const SizedBox(height: 12),
          const _TutorialCallout(
            icon: Icons.receipt_long,
            title: 'Log your first expense',
            subtitle: 'Use Quick Expense on the Farm tab.',
          ),
        ],
      ),
    );
  }

  Widget _buildStepProfile() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your profile',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'How should we greet you on the dashboard?',
            style: TextStyle(color: Color(0xFF68786E)),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Display name',
              hintText: "e.g. James' Farm",
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Open Profile from the dashboard anytime to add a photo.'),
                ),
              );
            },
            icon: const Icon(Icons.photo_camera_outlined),
            label: const Text('Farm logo / photo (optional, in Profile)'),
          ),
        ],
      ),
    );
  }

  Widget _buildStepFarm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Farm details',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Create your primary farm. You can add more later.',
            style: TextStyle(color: Color(0xFF68786E)),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _farmNameController,
            decoration: const InputDecoration(
              labelText: 'Farm name',
              prefixIcon: Icon(Icons.landscape_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _locationController,
            decoration: const InputDecoration(
              labelText: 'Location / area',
              prefixIcon: Icon(Icons.place_outlined),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNav() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Row(
          children: [
            if (_page > 0)
              TextButton(
                onPressed: () {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOut,
                  );
                },
                child: const Text('Back'),
              )
            else
              const SizedBox(width: 64),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  backgroundColor: const Color(0xFF1F7A5A),
                ),
                onPressed: _busy ? null : _onPrimary,
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_page < 2 ? 'Continue' : 'Finish setup'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _busy = false;

  Future<void> _onPrimary() async {
    if (_page == 0) {
      await _syncProgress();
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
      return;
    }
    if (_page == 1) {
      final name = _nameController.text.trim();
      setState(() => _busy = true);
      try {
        await AuthService.updateSetupProgress(66);
        final uid = AuthService.currentUser?.uid;
        if (uid != null && name.isNotEmpty) {
          await FirebaseFirestore.instance.collection('users').doc(uid).set(
            {'full_name': name},
            SetOptions(merge: true),
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      await _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
      return;
    }

    final farm = _farmNameController.text.trim();
    final loc = _locationController.text.trim();
    if (farm.isEmpty || loc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter farm name and location')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      final res = await FarmService.createFarm(
        farmName: farm,
        location: loc,
      );
      if (res['success'] != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(res['message']?.toString() ?? 'Could not create farm')),
          );
        }
        return;
      }
      await _finish();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _TutorialCallout extends StatelessWidget {
  const _TutorialCallout({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFDDE4E0)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFF1F7A5A).withValues(alpha: 0.12),
            child: Icon(icon, color: const Color(0xFF1F7A5A)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(subtitle, style: const TextStyle(color: Color(0xFF68786E), fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
