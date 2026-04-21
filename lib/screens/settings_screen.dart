import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import '../l10n/app_localizations.dart';
import '../services/auth_service.dart';
import '../providers/theme_provider.dart';
import '../providers/language_provider.dart';
import '../services/backup_restore_service.dart';
import '../services/biometric_service.dart';
import '../services/session_lock_prefs.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _sessionLockEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
    _loadSessionLock();
  }

  Future<void> _loadSessionLock() async {
    final v = await SessionLockPrefs.isSessionLockEnabled();
    if (mounted) setState(() => _sessionLockEnabled = v);
  }

  Future<void> _loadNotificationPreference() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    });
  }

  Future<void> _saveNotificationPreference(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final languageProvider = Provider.of<LanguageProvider>(context);
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Account Settings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(l10n.profile),
            subtitle: Text(l10n.editProfile),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.pushNamed(context, '/profile');
            },
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'App Settings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.notifications, color: Colors.orange),
            title: Text(l10n.notifications),
            subtitle: const Text('Manage notification preferences'),
            trailing: Switch(
              value: _notificationsEnabled,
              onChanged: (value) async {
                setState(() {
                  _notificationsEnabled = value;
                });
                final messenger = ScaffoldMessenger.of(context);
                await _saveNotificationPreference(value);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      value
                          ? 'Notifications enabled'
                          : 'Notifications disabled',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),
          ),
          ListTile(
            leading: Icon(
              themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode,
              color: Colors.blue,
            ),
            title: Text(l10n.darkMode),
            subtitle: Text('${l10n.current}: ${themeProvider.themeModeString}'),
            trailing: Switch(
              value: themeProvider.isDarkMode,
              onChanged: (value) async {
                final messenger = ScaffoldMessenger.of(context);
                await themeProvider.setThemeMode(value);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      value
                          ? 'Switched to Dark Mode'
                          : 'Switched to Light Mode',
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.language, color: Colors.purple),
            title: Text(l10n.language),
            subtitle: Text(languageProvider.currentLanguageName),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showLanguageDialog(context, languageProvider, l10n),
          ),
          ListTile(
            leading: const Icon(Icons.fingerprint, color: Color(0xFF1F7A5A)),
            title: const Text('Biometric app lock'),
            subtitle: const Text('Require fingerprint or face to open the dashboard'),
            trailing: Switch(
              value: _sessionLockEnabled,
              onChanged: (value) async {
                final messenger = ScaffoldMessenger.of(context);
                if (value) {
                  final ok = await BiometricService.isAvailable();
                  if (!ok) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Biometrics are not available on this device.')),
                    );
                    return;
                  }
                }
                await SessionLockPrefs.setSessionLock(value);
                if (!mounted) return;
                setState(() => _sessionLockEnabled = value);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      value ? 'App lock enabled' : 'App lock disabled',
                    ),
                  ),
                );
              },
            ),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Data Management',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.backup, color: Colors.blue),
            title: Text(l10n.backupData),
            subtitle: const Text('Export your farm data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _backupData(context, l10n),
          ),
          ListTile(
            leading: const Icon(Icons.restore, color: Colors.orange),
            title: Text(l10n.restoreData),
            subtitle: const Text('Import farm data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _restoreData(context, l10n),
          ),
          const Divider(),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'About',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          const ListTile(
            leading: Icon(Icons.info, color: Colors.green),
            title: Text('App Version'),
            subtitle: Text('1.0.0'),
          ),
          ListTile(
            leading: const Icon(Icons.help, color: Colors.blue),
            title: Text(l10n.helpSupport),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Support: support@agrimanager.zm'),
                ),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip, color: Colors.purple),
            title: Text(l10n.privacyPolicy),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: () async {
                await AuthService.logout();
                if (context.mounted) {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              },
              icon: const Icon(Icons.logout),
              label: Text(l10n.logout),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(
    BuildContext context,
    LanguageProvider languageProvider,
    AppLocalizations l10n,
  ) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(l10n.selectLanguage),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: languageProvider.availableLanguages.map((lang) {
              final isSelected =
                  languageProvider.currentLanguage == lang['code'];
              return ListTile(
                title: Text(lang['name']!),
                trailing: isSelected
                    ? const Icon(Icons.check, color: Colors.green)
                    : null,
                onTap: () async {
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  await languageProvider.setLanguage(lang['code']!);
                  if (!mounted) return;
                  navigator.pop();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Language changed to ${lang['name']}'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
          ],
        );
      },
    );
  }

  void _backupData(BuildContext context, AppLocalizations l10n) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await BackupRestoreService.backupData();
      messenger.showSnackBar(SnackBar(content: Text(l10n.backupSuccess)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${l10n.backupFailed}: $e')),
      );
    }
  }

  void _restoreData(BuildContext context, AppLocalizations l10n) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      final file = result.files.first;
      final filePath = file.path;
      if (filePath == null) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.restoreFailed)));
        return;
      }

      final content = await File(filePath).readAsString();
      await BackupRestoreService.restoreData(content);

      messenger.showSnackBar(SnackBar(content: Text(l10n.restoreSuccess)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('${l10n.restoreFailed}: $e')),
      );
    }
  }
}
