import sys

with open('/app/lib/screens/quick_entry_screen.dart', 'r') as f:
    content = f.read()

# Add Category support for Expense / Other Income
replacement = """                  // Party Selection
                  if (['sale', 'purchase', 'payment_in', 'payment_out'].contains(_selectedType))
                    InkWell(
                      onTap: _selectParty,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person_outline, color: Color(0xFF50C878)),
                            const SizedBox(width: 12),
                            Text(
                              _selectedPartyId != null ? 'পার্টি নির্বাচিত' : 'পার্টি নির্বাচন করুন',
                              style: TextStyle(
                                fontSize: 16,
                                color: _selectedPartyId != null ? Colors.black87 : Colors.grey.shade600,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.chevron_right, color: Colors.grey),
                          ],
                        ),
                      ),
                    )
                  else if (['expense', 'other_income'].contains(_selectedType))
                    InkWell(
                      onTap: () {
                        // TODO: Implement Category Selection
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('ক্যাটাগরি নির্বাচন করুন (Coming soon)')),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.category_outlined, color: Color(0xFF50C878)),
                            const SizedBox(width: 12),
                            Text(
                              'ক্যাটাগরি নির্বাচন করুন',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.chevron_right, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),"""

content = content.replace("""                  // Party Selection
                  if (['sale', 'purchase', 'payment_in', 'payment_out'].contains(_selectedType))
                    InkWell(
                      onTap: _selectParty,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person_outline, color: Color(0xFF50C878)),
                            const SizedBox(width: 12),
                            Text(
                              _selectedPartyId != null ? 'পার্টি নির্বাচিত' : 'পার্টি নির্বাচন করুন',
                              style: TextStyle(
                                fontSize: 16,
                                color: _selectedPartyId != null ? Colors.black87 : Colors.grey.shade600,
                              ),
                            ),
                            const Spacer(),
                            const Icon(Icons.chevron_right, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),""", replacement)

with open('/app/lib/screens/quick_entry_screen.dart', 'w') as f:
    f.write(content)
