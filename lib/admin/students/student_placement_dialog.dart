import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../services/student_service.dart';

class StudentPlacementDialog extends StatefulWidget {
  final Map<String, dynamic> student;
  final String studentId;

  const StudentPlacementDialog({
    super.key,
    required this.student,
    required this.studentId,
  });

  @override
  State<StudentPlacementDialog> createState() => _StudentPlacementDialogState();
}

class _StudentPlacementDialogState extends State<StudentPlacementDialog> {
  StudentAcademicOptions? _options;
  String? _jenjangCode;
  String? _levelCode;
  String? _error;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final options = await StudentService.fetchAcademicOptions();
      if (!mounted) return;
      final currentJenjang = widget.student['kode_jenjang']?.toString();
      final currentJenjangName = widget.student['jenjang']?.toString();
      final jenjangMatches = options.jenjang.where((option) {
        return option.code == currentJenjang ||
            option.name.toLowerCase() == currentJenjangName?.toLowerCase();
      });
      final jenjang = jenjangMatches.isEmpty ? null : jenjangMatches.first;
      final currentLevel = widget.student['kode_tingkat_kelas']?.toString();
      final currentLevelName =
          (widget.student['tingkat_kelas'] ?? widget.student['kelas'])
              ?.toString();
      final levelMatches = options.levels.where((option) {
        return options.levelJenjangCodes[option.code] == jenjang?.code &&
            (option.code == currentLevel ||
                option.name.toLowerCase() == currentLevelName?.toLowerCase());
      });
      final level = levelMatches.isEmpty ? null : levelMatches.first;
      setState(() {
        _options = options;
        _jenjangCode = jenjang?.code;
        _levelCode = level?.code;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    final jenjangCode = _jenjangCode;
    final levelCode = _levelCode;
    final options = _options;
    if (jenjangCode == null ||
        levelCode == null ||
        options == null ||
        options.levelJenjangCodes[levelCode] != jenjangCode) {
      setState(() => _error = 'Pilih jenjang dan kelas terlebih dahulu.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final message = await StudentService.updateAcademicPlacement(
        studentId: widget.studentId,
        jenjangCode: jenjangCode,
        levelCode: levelCode,
      );
      if (mounted) Navigator.of(context).pop(message);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final levels =
        options?.levels
            .where(
              (option) =>
                  options.levelJenjangCodes[option.code] == _jenjangCode,
            )
            .toList() ??
        const <StudentAcademicOption>[];
    final selectedJenjang =
        options?.jenjang.any((option) => option.code == _jenjangCode) == true
        ? _jenjangCode
        : null;
    final selectedLevel = levels.any((option) => option.code == _levelCode)
        ? _levelCode
        : null;

    return AlertDialog(
      title: const Text('Ubah jenjang dan kelas'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: _isLoading
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            : _error != null && options == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_error!),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: _isSaving ? null : _loadOptions,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Coba lagi'),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    key: ValueKey(_jenjangCode),
                    initialValue: selectedJenjang,
                    decoration: const InputDecoration(labelText: 'Jenjang'),
                    items: [
                      for (final option
                          in options?.jenjang ??
                              const <StudentAcademicOption>[])
                        DropdownMenuItem(
                          value: option.code,
                          child: Text(option.name),
                        ),
                    ],
                    onChanged: _isSaving
                        ? null
                        : (value) => setState(() {
                            if (value != _jenjangCode) _levelCode = null;
                            _jenjangCode = value;
                          }),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    key: ValueKey('${_jenjangCode ?? ''}:${_levelCode ?? ''}'),
                    initialValue: selectedLevel,
                    decoration: const InputDecoration(labelText: 'Kelas'),
                    hint: Text(
                      _jenjangCode == null
                          ? 'Pilih jenjang terlebih dahulu'
                          : levels.isEmpty
                          ? 'Tidak ada kelas tersedia'
                          : 'Pilih kelas',
                    ),
                    items: [
                      for (final option in levels)
                        DropdownMenuItem(
                          value: option.code,
                          child: Text(option.name),
                        ),
                    ],
                    onChanged: _isSaving || _jenjangCode == null
                        ? null
                        : (value) => setState(() => _levelCode = value),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _error!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    ),
                  ],
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _isLoading || _isSaving || options == null ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
