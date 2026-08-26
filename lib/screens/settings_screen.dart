import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF7),
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Section
          Card(
            elevation: 2,
            shadowColor: Colors.green.withValues(alpha: 0.2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                child: const Icon(Icons.person, color: Colors.white),
              ),
              title: const Text('দোকান ম্যানেজার', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('admin@nazah.app'),
            ),
          ),
          const SizedBox(height: 24),

          // Preferences Section
          const Text('সাধারণ সেটিংস', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 10),
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.teal.shade100, shape: BoxShape.circle),
                    child: const Icon(Icons.store, color: Colors.teal),
                  ),
                  title: const Text('দোকানের তথ্য'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () {
                    // TODO: Open Store Info Screen
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.blue.shade100, shape: BoxShape.circle),
                    child: const Icon(Icons.language, color: Colors.blue),
                  ),
                  title: const Text('ভাষা (Language)'),
                  subtitle: const Text('বাংলা'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  onTap: () {
                    // TODO: Language toggle
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.purple.shade100, shape: BoxShape.circle),
                    child: const Icon(Icons.dark_mode, color: Colors.purple),
                  ),
                  title: const Text('ডার্ক মোড'),
                  trailing: Switch(
                    value: false,
                    onChanged: (val) {},
                    activeThumbColor: Theme.of(context).colorScheme.primary, // Updated for Flutter 3.x
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
          // Logout Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              AuthService().signOut();
            },
            icon: const Icon(Icons.logout),
            label: const Text('লগআউট করুন', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
