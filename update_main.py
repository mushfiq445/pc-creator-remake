import sys

with open('/app/lib/main.dart', 'r') as f:
    content = f.read()

# Update Theme Data
new_theme = """      theme: ThemeData(
        fontFamily: 'NotoSansBengali',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF50C878),
          primary: const Color(0xFF50C878),
          surface: const Color(0xFFFFFFFF),
          background: const Color(0xFFF5F5F5),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF50C878),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFFFFFFFF),
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE2E8F0),
        ),
      ),"""

import re
content = re.sub(r'      theme: ThemeData\(.*?\),', new_theme, content, flags=re.DOTALL)
content = content.replace('.withValues(alpha: 0.1)', '.withOpacity(0.1)')

with open('/app/lib/main.dart', 'w') as f:
    f.write(content)
