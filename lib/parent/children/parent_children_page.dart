import 'package:flutter/material.dart';

import 'parent_child_card.dart';
import 'parent_student_fields.dart';

class ParentChildrenPage extends StatelessWidget {
  final List<Map<String, dynamic>> children;
  const ParentChildrenPage({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Anak Saya', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 16),
        if (children.isEmpty) const ParentNoChildCard(),
        for (final student in children) ...[
          _buildStudentTile(context, student),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildStudentTile(BuildContext context, Map<String, dynamic> student) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: ParentChildAvatar(student: student),
        title: Text(student.studentDisplayName),
        subtitle: Text(
          'Jenjang ${student['jenjang'] ?? '-'} • NISN ${student['nisn'] ?? '-'}',
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _showStudentDetails(context, student),
      ),
    );
  }

  Future<void> _showStudentDetails(
    BuildContext context,
    Map<String, dynamic> student,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Informasi Anak',
                      style: Theme.of(sheetContext).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              ListTile(
                leading: ParentChildAvatar(student: student),
                title: Text(student.studentDisplayName),
              ),
              const Divider(),
              ListTile(
                title: const Text('Jenjang'),
                subtitle: Text(student['jenjang']?.toString() ?? '-'),
              ),
              ListTile(
                title: const Text('NISN'),
                subtitle: Text(student['nisn']?.toString() ?? '-'),
              ),
              if (student['total_poin'] != null)
                ListTile(
                  title: const Text('Total Poin'),
                  subtitle: Text(student['total_poin'].toString()),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
