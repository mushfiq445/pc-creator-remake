import os

files = [
    '/app/lib/main.dart',
    '/app/lib/screens/app_shell.dart',
    '/app/lib/screens/dashboard_screen.dart',
    '/app/lib/screens/more_options_screen.dart',
    '/app/lib/screens/quick_entry_screen.dart',
    '/app/lib/screens/reports_screen.dart'
]

for file in files:
    with open(file, 'r') as f:
        content = f.read()
    content = content.replace('.withOpacity(', '.withValues(alpha: ')
    with open(file, 'w') as f:
        f.write(content)
