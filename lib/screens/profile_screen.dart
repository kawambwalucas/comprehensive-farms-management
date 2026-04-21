import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl; 
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import 'edit_profile_screen.dart';
import 'change_password_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? userInfo;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    
    try {
      final data = await ProfileService.getProfileData();
      if (mounted) {
        setState(() {
          userInfo = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userName = userInfo?['full_name'] ?? userInfo?['name'] ?? 'User';
    final email = userInfo?['email'] ?? AuthService.currentUser?.email ?? 'No email';
    final phone = userInfo?['phone'] ?? 'No phone';
    final initials = userName.split(' ').where((n) => n.isNotEmpty).map((n) => n[0]).take(2).join().toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'), 
        backgroundColor: Colors.green, 
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _loadUserProfile)]
      ),
      body: _isLoading 
          ? const Center(child: CircularProgressIndicator()) 
          : RefreshIndicator(
              onRefresh: _loadUserProfile,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      color: Colors.green,
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 50, 
                            backgroundColor: Colors.white, 
                            child: Text(initials.isEmpty ? 'U' : initials, 
                            style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.green))
                          ),
                          const SizedBox(height: 16),
                          Text(userName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 8),
                          Text(email, style: const TextStyle(fontSize: 16, color: Colors.white70)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildProfileSection(email, phone, userInfo?['created_at']),
                    const SizedBox(height: 20),
                    _buildActionSection(),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildProfileSection(String email, String phone, dynamic memberSince) {
    String dateStr = 'Joined Recently';
    if (memberSince != null) {
      try {
        if (memberSince is DateTime) {
          dateStr = intl.DateFormat('MMMM yyyy').format(memberSince);
        } else if (memberSince is String) {
          dateStr = intl.DateFormat('MMMM yyyy').format(DateTime.parse(memberSince));
        }
      } catch (_) {}
    }
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          ListTile(leading: const Icon(Icons.email, color: Colors.green), title: const Text('Email Address'), subtitle: Text(email)),
          const Divider(),
          ListTile(leading: const Icon(Icons.phone, color: Colors.blue), title: const Text('Phone Number'), subtitle: Text(phone)),
          const Divider(),
          ListTile(leading: const Icon(Icons.calendar_today, color: Colors.orange), title: const Text('Member Since'), subtitle: Text(dateStr)),
        ],
      ),
    );
  }

  Widget _buildActionSection() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.edit, color: Colors.purple),
            title: const Text('Edit Profile'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (context) => const EditProfileScreen()));
              _loadUserProfile();
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.lock, color: Colors.red),
            title: const Text('Change Password'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () { Navigator.push(context, MaterialPageRoute(builder: (context) => const ChangePasswordScreen())); },
          ),
        ],
      ),
    );
  }
}
