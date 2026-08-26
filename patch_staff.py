import sys

with open('/app/lib/screens/staff_management_screen.dart', 'r') as f:
    content = f.read()

content = content.replace("value: _selectedRole,", "initialValue: _selectedRole,")

with open('/app/lib/screens/staff_management_screen.dart', 'w') as f:
    f.write(content)
