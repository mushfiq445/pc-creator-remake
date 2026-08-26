import sys

with open('/app/lib/screens/more_options_screen.dart', 'r') as f:
    content = f.read()

content = content.replace("import '../services/auth_service.dart';", "import '../services/auth_service.dart';\nimport 'staff_management_screen.dart';\nimport 'import_data_screen.dart';\nimport 'notebook_screen.dart';")
content = content.replace("_buildOptionTile(context, 'স্টাফ ম্যানেজ করুন', Icons.manage_accounts_outlined, Colors.blue),", "_buildOptionTile(context, 'স্টাফ ম্যানেজ করুন', Icons.manage_accounts_outlined, Colors.blue, const StaffManagementScreen()),")
content = content.replace("_buildOptionTile(context, 'ডেটা ইম্পোর্ট করুন', Icons.file_upload_outlined, Colors.orange),", "_buildOptionTile(context, 'ডেটা ইম্পোর্ট করুন', Icons.file_upload_outlined, Colors.orange, const ImportDataScreen()),")
content = content.replace("_buildOptionTile(context, 'বিল গ্যালারি ও নোটবুক', Icons.photo_library_outlined, Colors.purple),", "_buildOptionTile(context, 'বিল গ্যালারি ও নোটবুক', Icons.photo_library_outlined, Colors.purple, const NotebookScreen()),")
content = content.replace("Widget _buildOptionTile(BuildContext context, String title, IconData icon, Color color) {", "Widget _buildOptionTile(BuildContext context, String title, IconData icon, Color color, [Widget? screen]) {")
content = content.replace("""      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$title - শীঘ্রই আসছে')),
        );
      },""", """      onTap: () {
        if (screen != null) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => screen),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$title - শীঘ্রই আসছে')),
          );
        }
      },""")

with open('/app/lib/screens/more_options_screen.dart', 'w') as f:
    f.write(content)
