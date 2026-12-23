import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../providers/auth_provider.dart';

AppBar _bar(String title) => AppBar(
  title: Text(title),
  backgroundColor: AppColors.primary,
  foregroundColor: Colors.white,
);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _bar('Settings'),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _heading('Account'),
          _tile(
            context,
            Icons.person_outline,
            'Profile Information',
            'View your account details',
            const ProfileInformationScreen(),
          ),
          _heading('Preferences'),
          _tile(
            context,
            Icons.notifications_outlined,
            'Notifications',
            'Manage your notification preferences',
            const NotificationSettingsScreen(),
          ),
          _heading('Information'),
          _tile(
            context,
            Icons.info_outline,
            'About HubSpace',
            'Learn more about the application',
            const AboutHubSpaceScreen(),
          ),
          const SizedBox(height: 28),
          Card(
            color: AppColors.surface,
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Log Out', style: TextStyle(color: Colors.red)),
              subtitle: const Text('Sign out of your account'),
              onTap: () => _confirmLogout(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    ),
  );

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    Widget page,
  ) {
    return Card(
      color: AppColors.surface,
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () =>
            Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<AuthProvider>().logout();
      if (!context.mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to log out. Please try again.')),
      );
    }
  }
}

class ProfileInformationScreen extends StatelessWidget {
  const ProfileInformationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _bar('Profile Information'),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(radius: 42, child: Icon(Icons.person, size: 44)),
          const SizedBox(height: 24),
          _detail('Full Name', user?.name ?? 'Not available'),
          _detail('Email Address', user?.email ?? 'Not available'),
          _detail(
            'Matric Number',
            user?.matricNo.isNotEmpty == true
                ? user!.matricNo
                : 'Not available',
          ),
          _detail('Account Role', user?.role.label ?? 'Not available'),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) => Card(
    color: AppColors.surface,
    child: ListTile(title: Text(label), subtitle: Text(value)),
  );
}

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool announcements = true;
  bool emailAlerts = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _bar('Notifications'),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SwitchListTile(
            value: announcements,
            onChanged: (value) => setState(() => announcements = value),
            title: const Text('Announcements'),
          ),
          SwitchListTile(
            value: emailAlerts,
            onChanged: (value) => setState(() => emailAlerts = value),
            title: const Text('Email Alerts'),
          ),
          const Text(
            'These preferences are not saved yet and reset when you leave.',
          ),
        ],
      ),
    );
  }
}

class AboutHubSpaceScreen extends StatelessWidget {
  const AboutHubSpaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _bar('About HubSpace'),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: Text(
            'FCSIT HubSpace helps FCSIT students access hub information, '
            'check space availability and stay updated with student services.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
