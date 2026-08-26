import sys

with open('/app/lib/screens/import_data_screen.dart', 'r') as f:
    content = f.read()

# Replace file_picker logic
content = content.replace('''      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result != null) {
        setState(() {
          _selectedFile = File(result.files.single.path!);''', '''      List<PlatformFile> result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result.isNotEmpty && result.first.path != null) {
        setState(() {
          _selectedFile = File(result.first.path!);''')

# Replace csv logic
content = content.replace("const CsvToListConverter().convert(content);", "Csv().decode(content);")

with open('/app/lib/screens/import_data_screen.dart', 'w') as f:
    f.write(content)
