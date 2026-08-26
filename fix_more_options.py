content = """import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';

class MoreOptionsScreen extends StatelessWidget {
  const MoreOptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('আরো অপশন'),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        children: [
          _buildSectionHeader('অ্যাডভান্সড ফিচার'),
          _buildOptionTile(context, 'স্টাফ ম্যানেজ করুন', Icons.manage_accounts_outlined, Colors.blue),
          _buildOptionTile(context, 'ডেটা ইম্পোর্ট করুন', Icons.file_upload_outlined, Colors.orange),
          _buildOptionTile(context, 'বিল গ্যালারি ও নোটবুক', Icons.photo_library_outlined, Colors.purple),
          _buildOptionTile(context, 'শুভেচ্ছা ও ব্যবসা কার্ড', Icons.card_giftcard_outlined, Colors.pink),

          const SizedBox(height: 16),
          _buildSectionHeader('সেটিংস ও নিরাপত্তা'),
          _buildOptionTile(context, 'অ্যাপ লক ও সেটিংস', Icons.security_outlined, Colors.teal),
          _buildOptionTile(context, 'প্রিন্টার সেটিংস', Icons.print_outlined, Colors.grey.shade700),
          _buildOptionTile(context, 'ক্লাউড সিঙ্ক ও সাবস্ক্রিপশন', Icons.cloud_sync_outlined, const Color(0xFF50C878)),

          const SizedBox(height: 24),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('লগ আউট', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
            onTap: () async {
              await AuthService().signOut();
            },
          ),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'v1.0.0',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildOptionTile(BuildContext context, String title, IconData icon, Color color) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 24),
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$title - শীঘ্রই আসছে')),
        );
      },
    );
  }
}
"""

with open('/app/lib/screens/more_options_screen.dart', 'w') as f:
    f.write(content)
