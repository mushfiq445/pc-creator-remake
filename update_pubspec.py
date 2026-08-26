import sys

with open('/app/pubspec.yaml', 'r') as f:
    lines = f.readlines()

new_lines = []
for line in lines:
    if line.startswith('  path_provider:'):
        new_lines.append(line)
        new_lines.append('  sqflite: ^2.3.2\n')
        new_lines.append('  path: ^1.9.0\n')
    else:
        new_lines.append(line)

out = "".join(new_lines)
if 'fonts:' not in out:
    out += """
  fonts:
    - family: NotoSansBengali
      fonts:
        - asset: assets/fonts/NotoSansBengali-Regular.ttf
        - asset: assets/fonts/NotoSansBengali-Bold.ttf
          weight: 700
"""

with open('/app/pubspec.yaml', 'w') as f:
    f.write(out)
