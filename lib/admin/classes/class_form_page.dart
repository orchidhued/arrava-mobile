import 'package:flutter/material.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/app_colors.dart';
import '../../models/class_model.dart';
import '../../services/class_service.dart';
import '../../shared/utils/id_date_format.dart';
import '../../shared/widgets/app_card.dart';

/// Admin: tambah/ubah kelas berjadwal, termasuk penugasan guru (saat mengubah).
/// Berhasil menyimpan -> halaman ditutup membawa pesan dari server (String).
class ClassFormPage extends StatefulWidget {
  final ClassItem? item;

  const ClassFormPage({super.key, this.item});

  @override
  State<ClassFormPage> createState() => _ClassFormPageState();
}

class _ClassFormPageState extends State<ClassFormPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _yearController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  ClassOptions? _options;
  bool _isLoadingOptions = true;
  String? _optionsError;

  ClassItem? _item;
  String? _jenjangId;
  String? _levelId;
  String? _firstTeacherId;
  final Set<int> _days = <int>{};
  DateTime? _validFrom;
  DateTime? _validUntil;
  TimeOfDay? _lateTime;
  TimeOfDay? _attendanceClosingTime;
  bool _active = true;

  bool _isSaving = false;
  String? _error;

  String? _teacherToAdd;
  bool _isTeacherBusy = false;

  bool get _isEdit => _item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _item = item;
      _nameController.text = item.name;
      _yearController.text = item.academicYear ?? '';
      _descriptionController.text = item.description ?? '';
      _jenjangId = item.jenjangId;
      _levelId = item.levelId;
      _days.addAll(item.days);
      _validFrom = item.validFrom;
      _validUntil = item.validUntil;
      _lateTime = _parseTime(item.lateTime);
      _attendanceClosingTime = _parseTime(item.attendanceClosingTime);
      _active = item.active;
    }
    _loadOptions();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _yearController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null) return null;
    final parts = value.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _hhmm(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  Future<void> _loadOptions() async {
    setState(() {
      _isLoadingOptions = true;
      _optionsError = null;
    });
    try {
      final options = await ClassService.fetchOptions();
      if (!mounted) return;
      setState(() {
        _options = options;
        _isLoadingOptions = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _optionsError = error.toString().replaceFirst('Exception: ', '');
        _isLoadingOptions = false;
      });
    }
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = nowWib();
    final current = isFrom ? _validFrom : _validUntil;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year, now.month, now.day),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (isFrom) {
        _validFrom = picked;
      } else {
        _validUntil = picked;
      }
    });
  }

  Future<void> _pickLateTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _lateTime ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) setState(() => _lateTime = picked);
  }

  Future<void> _pickAttendanceClosingTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime:
          _attendanceClosingTime ??
          _lateTime ??
          const TimeOfDay(hour: 23, minute: 59),
    );
    if (picked != null) setState(() => _attendanceClosingTime = picked);
  }

  String? _validate() {
    if (_nameController.text.trim().isEmpty) return 'Nama kelas wajib diisi.';
    if (_jenjangId == null) {
      return 'Jenjang wajib dipilih.';
    }
    if (_levelId == null) {
      return 'Tingkat kelas wajib dipilih.';
    }
    if (!_isEdit && _firstTeacherId == null) {
      return 'Pilih minimal satu guru sebelum membuat kelas.';
    }
    final from = _validFrom;
    final until = _validUntil;
    if (from != null && until != null && until.isBefore(from)) {
      return 'Tanggal akhir berlaku tidak boleh sebelum tanggal mulai.';
    }
    return null;
  }

  Future<void> _save() async {
    final problem = _validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    final payload = ClassPayload(
      name: _nameController.text,
      jenjangId: _jenjangId!,
      levelId: _levelId!,
      teacherId: _isEdit ? null : _firstTeacherId,
      academicYear: _yearController.text,
      description: _descriptionController.text,
      days: _days.toList(),
      validFrom: _validFrom,
      validUntil: _validUntil,
      lateTime: _lateTime == null ? null : _hhmm(_lateTime!),
      attendanceClosingTime: _attendanceClosingTime == null
          ? null
          : _hhmm(_attendanceClosingTime!),
      active: _isEdit ? _active : null,
    );

    try {
      final current = _item;
      final result = current == null
          ? await ClassService.create(payload)
          : await ClassService.update(current.id, payload);
      if (!mounted) return;
      Navigator.pop(context, result.message);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _isSaving = false;
      });
    }
  }

  Future<void> _addTeacher() async {
    final current = _item;
    final teacherId = _teacherToAdd;
    if (current == null || teacherId == null) return;

    setState(() => _isTeacherBusy = true);
    try {
      final updated = await ClassService.addTeacher(current.id, teacherId);
      if (!mounted) return;
      setState(() {
        _item = updated;
        _teacherToAdd = null;
      });
    } catch (error) {
      _showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isTeacherBusy = false);
    }
  }

  Future<void> _removeTeacher(ClassTeacher teacher) async {
    final current = _item;
    if (current == null) return;

    setState(() => _isTeacherBusy = true);
    try {
      final updated = await ClassService.removeTeacher(current.id, teacher.id);
      if (!mounted) return;
      setState(() => _item = updated);
    } catch (error) {
      final message =
          error is ApiResponseException &&
              error.statusCode == 422 &&
              current.teachers.length <= 1
          ? 'Kelas harus memiliki minimal satu guru. ${error.message}'
          : error.toString().replaceFirst('Exception: ', '');
      _showMessage(message);
    } finally {
      if (mounted) setState(() => _isTeacherBusy = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  InputDecoration _decoration(String label, {String? helper}) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 3,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  Widget _dateField({
    required String label,
    required DateTime? value,
    required bool isFrom,
  }) {
    return InkWell(
      onTap: _isSaving ? null : () => _pickDate(isFrom: isFrom),
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          suffixIcon: value == null
              ? const Icon(Icons.calendar_today_outlined, size: 20)
              : IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: _isSaving
                      ? null
                      : () => setState(() {
                          if (isFrom) {
                            _validFrom = null;
                          } else {
                            _validUntil = null;
                          }
                        }),
                ),
        ),
        child: Text(
          value == null ? 'Tanpa batas' : formatDateId(value),
          style: TextStyle(
            fontSize: 14,
            color: value == null
                ? AppColors.textTertiary
                : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  List<ClassLevelOption> _availableLevels(ClassOptions options) {
    final levels = options.levels
        .where((level) => level.jenjangId == _jenjangId)
        .toList();
    final item = _item;
    if (item != null &&
        item.jenjangId == _jenjangId &&
        item.levelId != null &&
        !levels.any((level) => level.id == item.levelId)) {
      levels.add(
        ClassLevelOption(
          id: item.levelId!,
          jenjangId: item.jenjangId!,
          name: item.levelName ?? 'Tingkat ${item.levelId}',
        ),
      );
    }
    return levels;
  }

  Widget _jenjangField() {
    if (_isLoadingOptions) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }
    final options = _options;
    if (options == null) {
      return InlineErrorBox(
        message: _optionsError ?? 'Pilihan jenjang tidak dapat dimuat.',
        onRetry: _loadOptions,
      );
    }

    final selected = options.jenjang.any((j) => j.id == _jenjangId)
        ? _jenjangId
        : null;
    return InputDecorator(
      decoration: _decoration('Jenjang'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected,
          isExpanded: true,
          hint: const Text('Pilih jenjang'),
          items: [
            for (final j in options.jenjang)
              DropdownMenuItem<String>(value: j.id, child: Text(j.name)),
          ],
          onChanged: _isSaving
              ? null
              : (value) => setState(() {
                  if (value != _jenjangId) _levelId = null;
                  _jenjangId = value;
                }),
        ),
      ),
    );
  }

  Widget _levelField() {
    if (_isLoadingOptions) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }
    final options = _options;
    if (options == null) {
      return InlineErrorBox(
        message: _optionsError ?? 'Pilihan tingkat kelas tidak dapat dimuat.',
        onRetry: _loadOptions,
      );
    }
    final levels = _availableLevels(options);
    final selected = levels.any((level) => level.id == _levelId)
        ? _levelId
        : null;
    return InputDecorator(
      decoration: _decoration('Tingkat kelas (peserta mengikuti tingkat ini)'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected,
          isExpanded: true,
          hint: Text(
            _jenjangId == null
                ? 'Pilih jenjang terlebih dahulu'
                : levels.isEmpty
                ? 'Tidak ada tingkat tersedia'
                : 'Pilih tingkat kelas',
          ),
          items: [
            for (final level in levels)
              DropdownMenuItem<String>(value: level.id, child: Text(level.name)),
          ],
          onChanged: _isSaving || _jenjangId == null
              ? null
              : (value) => setState(() => _levelId = value),
        ),
      ),
    );
  }

  Widget _firstTeacherField() {
    if (_isEdit || _isLoadingOptions) return const SizedBox.shrink();
    final teachers = _options?.teachers ?? const <ClassTeacher>[];
    final selected = teachers.any((teacher) => teacher.id == _firstTeacherId)
        ? _firstTeacherId
        : null;
    return InputDecorator(
      decoration: _decoration('Guru pertama (wajib)'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selected,
          isExpanded: true,
          hint: Text(
            teachers.isEmpty ? 'Tidak ada guru tersedia' : 'Pilih guru',
          ),
          items: [
            for (final teacher in teachers)
              DropdownMenuItem<String>(
                value: teacher.id,
                child: Text(teacher.name),
              ),
          ],
          onChanged: _isSaving
              ? null
              : (value) => setState(() => _firstTeacherId = value),
        ),
      ),
    );
  }

  Widget _teachersSection() {
    final current = _item;
    final options = _options;
    if (current == null) return const SizedBox.shrink();

    final assignedIds = current.teachers.map((t) => t.id).toSet();
    final available = options == null
        ? <ClassTeacher>[]
        : options.teachers.where((t) => !assignedIds.contains(t.id)).toList();
    final selectedTeacher = available.any((t) => t.id == _teacherToAdd)
        ? _teacherToAdd
        : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: appCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Guru pengampu',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Siswa peserta mengikuti tingkat kelas yang dipilih. Guru hanya bisa presensi di kelas yang ditugaskan.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          if (current.teachers.isEmpty)
            const Text(
              'Belum ada guru yang ditugaskan.',
              style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
            )
          else
            for (final teacher in current.teachers)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(teacher.name),
                trailing: IconButton(
                  tooltip: 'Cabut penugasan',
                  icon: const Icon(
                    Icons.remove_circle_outline,
                    color: AppColors.error,
                  ),
                  onPressed: _isTeacherBusy
                      ? null
                      : () => _removeTeacher(teacher),
                ),
              ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: InputDecorator(
                  decoration: _decoration('Tugaskan guru')
                      .copyWith(isDense: true),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedTeacher,
                      isExpanded: true,
                      isDense: true,
                      hint: Text(
                        available.isEmpty
                            ? 'Tidak ada guru lain'
                            : 'Pilih guru',
                      ),
                      items: [
                        for (final t in available)
                          DropdownMenuItem<String>(
                            value: t.id,
                            child: Text(t.name),
                          ),
                      ],
                      onChanged: _isTeacherBusy
                          ? null
                          : (value) => setState(() => _teacherToAdd = value),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: (_isTeacherBusy || selectedTeacher == null)
                    ? null
                    : _addTeacher,
                child: const Text('Tugaskan'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Kelas' : 'Tambah Kelas'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          TextField(
            controller: _nameController,
            enabled: !_isSaving,
            maxLength: 150,
            textInputAction: TextInputAction.next,
            decoration: _decoration('Nama kelas'),
          ),
          const SizedBox(height: 8),
          _jenjangField(),
          const SizedBox(height: 16),
          _levelField(),
          if (!_isEdit) ...[const SizedBox(height: 16), _firstTeacherField()],
          const SizedBox(height: 16),
          TextField(
            controller: _yearController,
            enabled: !_isSaving,
            maxLength: 20,
            decoration: _decoration('Tahun ajaran (opsional)'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _descriptionController,
            enabled: !_isSaving,
            minLines: 2,
            maxLines: 4,
            decoration: _decoration('Deskripsi (opsional)'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Hari aktif',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          const Text(
            'Hari kosong berarti setiap hari. Peserta mengikuti tingkat kelas, bukan seluruh jenjang.',
            style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          if ((_options?.days ?? const <ClassDayOption>[]).isEmpty)
            const Text(
              'Pilihan hari tidak tersedia dari server.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final day in (_options?.days ?? const <ClassDayOption>[]))
                FilterChip(
                  label: Text(day.name),
                  selected: _days.contains(day.value),
                  onSelected: _isSaving
                      ? null
                      : (selected) => setState(() {
                          if (selected) {
                            _days.add(day.value);
                          } else {
                            _days.remove(day.value);
                          }
                        }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _dateField(
                  label: 'Berlaku dari',
                  value: _validFrom,
                  isFrom: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _dateField(
                  label: 'Berlaku sampai',
                  value: _validUntil,
                  isFrom: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _isSaving ? null : _pickLateTime,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Batas tepat waktu (opsional)',
                helperText:
                    'Siswa yang dipindai setelah jam ini dicatat "terlambat".',
                helperMaxLines: 2,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                suffixIcon: _lateTime == null
                    ? const Icon(Icons.access_time, size: 20)
                    : IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: _isSaving
                            ? null
                            : () => setState(() => _lateTime = null),
                      ),
              ),
              child: Text(
                _lateTime == null ? 'Tidak ada batas' : _hhmm(_lateTime!),
                style: TextStyle(
                  fontSize: 14,
                  color: _lateTime == null
                      ? AppColors.textTertiary
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _isSaving ? null : _pickAttendanceClosingTime,
            borderRadius: BorderRadius.circular(14),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Jam tutup presensi (WIB)',
                helperText: 'Batas akhir sesi presensi kelas.',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                suffixIcon: _attendanceClosingTime == null
                    ? const Icon(Icons.access_time, size: 20)
                    : IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: _isSaving
                            ? null
                            : () =>
                                  setState(() => _attendanceClosingTime = null),
                      ),
              ),
              child: Text(
                _attendanceClosingTime == null
                    ? 'Tidak ditentukan'
                    : _hhmm(_attendanceClosingTime!),
                style: TextStyle(
                  fontSize: 14,
                  color: _attendanceClosingTime == null
                      ? AppColors.textTertiary
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          if (_isEdit) ...[
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Kelas aktif'),
              subtitle: const Text(
                'Nonaktifkan untuk menghentikan sesi presensi baru.',
              ),
              value: _active,
              onChanged: _isSaving
                  ? null
                  : (value) => setState(() => _active = value),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.2),
                ),
              ),
              child: Text(
                _error!,
                style: const TextStyle(fontSize: 12, color: AppColors.error),
              ),
            ),
          ],
          const SizedBox(height: 18),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: (_isSaving || _isLoadingOptions) ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ),
          if (_isEdit) ...[const SizedBox(height: 24), _teachersSection()],
        ],
      ),
    );
  }
}
