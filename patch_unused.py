import sys

with open('/app/lib/screens/import_data_screen.dart', 'r') as f:
    content = f.read()

content = content.replace("import 'dart:convert';\n", "")
content = content.replace("final input = _selectedFile!.openRead();\n      ", "")

with open('/app/lib/screens/import_data_screen.dart', 'w') as f:
    f.write(content)
