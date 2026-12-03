import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/constants/api_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../services/dashboard_service.dart';
import '../../services/student_service.dart';
import 'student_placement_dialog.dart';
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/student_style_filter_bar.dart';

class StudentPage extends StatefulWidget {
  const StudentPage({super.key});

  @override
  State<StudentPage> createState() => _StudentPageState();
}

class _StudentPageState extends State<StudentPage> {
  static const List<String> _jenjangFilters = [
    'Semua Jenjang',
    'SD',
    'SMP',
    'SMA',
    'Umum',
  ];
  static const List<String> _statusFilters = [
    'Semua Status',
    'Aktif',
    'Nonaktif',
  ];

  String _selectedJenjang = 'Semua Jenjang';
  String _selectedStatus = 'Semua Status';

  bool _isLoading = true;
  List<Map<String, dynamic>> _students = [];
  final Set<String> _updatingStudentStatus = <String>{};
  final Set<String> _expandedStudentIds = <String>{};
  final Set<String> _loadingStudentDetails = <String>{};
  final Map<String, Map<String, dynamic>> _studentDetails = {};
  final Map<String, String> _studentDetailErrors = {};
  final Map<String, LayerLink> _studentCardLinks = {};
  final Map<String, OverlayEntry> _studentDetailsOverlays = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _selectedJenjang != 'Semua Jenjang' ||
      _selectedStatus != 'Semua Status';

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _selectedJenjang = 'Semua Jenjang';
      _selectedStatus = 'Semua Status';
    });
  }

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  @override
  void dispose() {
    for (final entry in _studentDetailsOverlays.values) {
      entry.remove();
      entry.dispose();
    }
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadStudents() async {
    try {
      final list = await DashboardService.fetchStudents();
      if (mounted) {
        setState(() {
          _students = list;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _editStudentPlacement(Map<String, dynamic> student) async {
    final id = _studentId(student);
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID siswa tidak tersedia dari server.')),
      );
      return;
    }

    final message = await showDialog<String>(
      context: context,
      builder: (_) => StudentPlacementDialog(student: student, studentId: id),
    );
    if (!mounted || message == null) return;
    await _loadStudents();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleStudentStatus(Map<String, dynamic> student) async {
    final id = _studentId(student);
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID siswa tidak tersedia dari server.')),
      );
      return;
    }
    if (_updatingStudentStatus.contains(id)) return;

    final currentStatus =
        (student['status'] ?? student['status_akun'] ?? 'Aktif')
            .toString()
            .trim();
    final nextStatus = currentStatus.toLowerCase() == 'nonaktif'
        ? 'Aktif'
        : 'Nonaktif';
    if (nextStatus == 'Nonaktif') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Nonaktifkan akun siswa?'),
          content: const Text(
            'Siswa tidak dapat menggunakan akunnya selama status nonaktif.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Nonaktifkan'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }

    setState(() => _updatingStudentStatus.add(id));
    try {
      final message = await StudentService.updateStatus(
        studentId: id,
        status: nextStatus,
      );
      if (!mounted) return;
      setState(() => student['status'] = nextStatus);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _updatingStudentStatus.remove(id));
    }
  }

  Future<void> _toggleStudentDetails(Map<String, dynamic> student) async {
    final id = _studentId(student);
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID siswa tidak tersedia dari server.')),
      );
      return;
    }

    if (_expandedStudentIds.contains(id)) {
      _closeStudentDetails(id);
      return;
    }

    setState(() => _expandedStudentIds.add(id));
    _showStudentDetailsOverlay(id);
    if (_studentDetails.containsKey(id) ||
        _loadingStudentDetails.contains(id)) {
      return;
    }
    await _loadStudentDetails(id);
  }

  void _showStudentDetailsOverlay(String id) {
    final existingEntry = _studentDetailsOverlays[id];
    if (existingEntry != null) {
      existingEntry.markNeedsBuild();
      return;
    }

    final link = _studentCardLinks.putIfAbsent(id, LayerLink.new);
    final entry = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            CompositedTransformFollower(
              link: link,
              targetAnchor: Alignment.bottomLeft,
              followerAnchor: Alignment.bottomLeft,
              showWhenUnlinked: false,
              child: _StudentDetailsPopup(
                key: ValueKey(id),
                isOpen: _expandedStudentIds.contains(id),
                onDismissed: () => _removeStudentDetailsOverlay(id),
                child: SizedBox(
                  width: MediaQuery.of(context).size.width - 40,
                  child: _buildStudentDetails(id),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    _studentDetailsOverlays[id] = entry;
    Overlay.of(context).insert(entry);
  }

  void _closeStudentDetails(String id) {
    setState(() => _expandedStudentIds.remove(id));
    _studentDetailsOverlays[id]?.markNeedsBuild();
  }

  void _removeStudentDetailsOverlay(String id) {
    final entry = _studentDetailsOverlays.remove(id);
    entry?.remove();
    entry?.dispose();
  }

  Future<void> _loadStudentDetails(String id) async {
    setState(() {
      _loadingStudentDetails.add(id);
      _studentDetailErrors.remove(id);
    });
    _studentDetailsOverlays[id]?.markNeedsBuild();
    try {
      final details = await StudentService.fetchStudentDetails(id);
      if (!mounted) return;
      setState(() => _studentDetails[id] = details);
      _studentDetailsOverlays[id]?.markNeedsBuild();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _studentDetailErrors[id] = error.toString().replaceFirst(
          'Exception: ',
          '',
        );
      });
      _studentDetailsOverlays[id]?.markNeedsBuild();
    } finally {
      if (mounted) {
        setState(() => _loadingStudentDetails.remove(id));
        _studentDetailsOverlays[id]?.markNeedsBuild();
      }
    }
  }

  String? _studentId(Map<String, dynamic> student) {
    final value =
        student['id_pengguna'] ??
        student['id_user'] ??
        student['id_siswa'] ??
        student['id'];
    final id = value?.toString().trim();
    return id == null || id.isEmpty ? null : id;
  }

  String _getInitials(String name) {
    if (name.isEmpty) return 'S';
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  String? _getStudentPhotoUrl(Map<String, dynamic> student) {
    final user = student['user'];
    final photoValues = [
      student['foto_profil'],
      student['foto_profil_url'],
      student['foto'],
      if (user is Map) ...[
        user['foto_profil'],
        user['foto_profil_url'],
        user['foto'],
      ],
    ];

    for (final value in photoValues) {
      final url = ApiConstants.resolveMediaUrl(value?.toString());
      if (url != null) return url;
    }
    return null;
  }

  List<Map<String, dynamic>> _getFilteredStudents() {
    final q = _searchQuery.toLowerCase();

    return _students.where((s) {
      final name = (s['nama_pengguna'] ?? s['nama'] ?? '')
          .toString()
          .toLowerCase();
      final nisn = (s['nisn'] ?? '').toString().toLowerCase();
      final email = (s['email'] ?? '').toString().toLowerCase();
      final kelas = (s['tingkat_kelas'] ?? s['kelas'] ?? '')
          .toString()
          .toLowerCase();

      final matchQuery =
          q.isEmpty ||
          name.contains(q) ||
          nisn.contains(q) ||
          email.contains(q) ||
          kelas.contains(q);

      final matchJenjang = matchesJenjangFilter(
        s['jenjang']?.toString(),
        _selectedJenjang,
        idJenjang: s['kode_jenjang'] ?? s['id_jenjang'],
      );

      final rawStatus = (s['status'] ?? 'Aktif').toString().trim();
      final statusLower = rawStatus.isEmpty ? 'aktif' : rawStatus.toLowerCase();
      final matchStatus =
          _selectedStatus == 'Semua Status' ||
          statusLower == _selectedStatus.toLowerCase();

      return matchQuery && matchJenjang && matchStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _getFilteredStudents();

    final content = SafeArea(
      child: Column(
        children: [
          AppHeader(title: 'Manajemen Siswa', onNotificationTap: () {}),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadStudents,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPageTitle(),

                    const SizedBox(height: 18),

                    _buildSearch(),

                    const SizedBox(height: 10),

                    _buildFilters(),

                    const SizedBox(height: 18),

                    _buildStatistics(),

                    const SizedBox(height: 22),

                    _buildListHeader(filtered.length),

                    const SizedBox(height: 10),

                    if (_isLoading && _students.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32.0),
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      )
                    else if (filtered.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.person_off_outlined,
                              size: 40,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _hasActiveFilters
                                  ? 'Tidak ada siswa yang cocok dengan filter atau kata kunci saat ini.'
                                  : 'Belum ada data siswa di database',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (_hasActiveFilters) ...[
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _resetFilters,
                                icon: const Icon(
                                  Icons.filter_alt_off_rounded,
                                  size: 16,
                                ),
                                label: const Text('Reset Filter'),
                              ),
                            ],
                          ],
                        ),
                      )
                    else
                      ...filtered.map(
                        (student) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _buildStudentCard(student),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (Scaffold.maybeOf(context) != null) return content;
    return Scaffold(backgroundColor: AppColors.background, body: content);
  }

  // ============================================================
  // PAGE TITLE
  // ============================================================

  Widget _buildPageTitle() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Daftar Siswa',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Kelola data & siswa terdaftar (${_students.length} Siswa)',
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // SEARCH
  // ============================================================

  Widget _buildSearch() {
    return StudentStyleSearchField(
      controller: _searchController,
      hintText: 'Cari nama, NISN, kelas, atau email siswa...',
      hasQuery: _searchQuery.isNotEmpty,
      onChanged: (val) => setState(() => _searchQuery = val.trim()),
      onSubmitted: (val) => setState(() => _searchQuery = val.trim()),
      onClear: () {
        _searchController.clear();
        setState(() => _searchQuery = '');
      },
    );
  }

  // ============================================================
  // FILTER
  // ============================================================

  Widget _buildFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StudentStyleFilterChipBar(
          options: _jenjangFilters,
          selectedOption: _selectedJenjang,
          onSelected: (val) => setState(() => _selectedJenjang = val),
        ),
        const SizedBox(height: 8),
        StudentStyleFilterChipBar(
          options: _statusFilters,
          selectedOption: _selectedStatus,
          onSelected: (val) => setState(() => _selectedStatus = val),
        ),
      ],
    );
  }

  // ============================================================
  // STATISTICS
  // ============================================================

  Widget _buildStatistics() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow3D,
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Total Siswa Terdaftar',
                style: GoogleFonts.nunitoSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),

              const Spacer(),

              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFB2E7FC), width: 1),
                ),
                child: const Icon(
                  Icons.groups_rounded,
                  color: AppColors.primary,
                  size: 21,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            '${_students.length}',
            style: GoogleFonts.nunitoSans(
              fontSize: 32,
              height: 1,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFDDF3FF),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFB2E7FC), width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 5),
                Text(
                  'Data terhubung dari database',
                  style: GoogleFonts.nunitoSans(
                    fontSize: 11,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LIST HEADER
  // ============================================================

  Widget _buildListHeader(int count) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Daftar Profil Siswa',
            style: GoogleFonts.nunitoSans(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        if (_hasActiveFilters) ...[
          TextButton.icon(
            onPressed: _resetFilters,
            icon: const Icon(Icons.refresh_rounded, size: 15),
            label: const Text(
              'Reset',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            style: TextButton.styleFrom(
              foregroundColor: kStudentFilterBlue,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              minimumSize: const Size(0, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 4),
        ],
        Text(
          'Menampilkan $count siswa',
          style: GoogleFonts.nunitoSans(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // STUDENT CARD
  // ============================================================

  Widget _buildStudentCard(Map<String, dynamic> student) {
    final name =
        (student['nama_pengguna'] ?? student['nama'])?.toString() ?? 'Siswa';
    final nisn = student['nisn']?.toString() ?? '-';
    final jenjang =
        student['jenjang']?.toString() ??
        student['nama_jenjang']?.toString() ??
        'Umum';
    final level =
        student['tingkat_kelas']?.toString() ??
        student['kelas']?.toString() ??
        '-';
    final status = student['status']?.toString() ?? 'Aktif';
    final totalPoin = student['total_poin'] ?? 0;
    final initials = _getInitials(name);
    final photoUrl = _getStudentPhotoUrl(student);
    final studentId = _studentId(student);
    final isActive = status.toLowerCase() != 'nonaktif';
    final isUpdatingStatus =
        studentId != null && _updatingStudentStatus.contains(studentId);

    final card = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow3D,
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStudentAvatar(initials, photoUrl),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.nunitoSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),

                          const SizedBox(width: 7),

                          _buildStatus(status),
                        ],
                      ),

                      const SizedBox(height: 3),

                      Text(
                        'NISN: $nisn • $jenjang • $level',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunitoSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDDF3FF),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFB2E7FC),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              jenjang,
                              style: GoogleFonts.nunitoSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              '⭐ $totalPoin XP',
                              style: GoogleFonts.nunitoSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(18),
                bottomRight: Radius.circular(18),
              ),
              border: Border(
                top: BorderSide(color: Color(0xFFE2F0FD), width: 1.2),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.school_outlined,
                      size: 15,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Jenjang dan kelas siswa',
                        style: GoogleFonts.nunitoSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _editStudentPlacement(student),
                      icon: const Icon(Icons.edit_outlined, size: 15),
                      label: const Text('Ubah'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(
                      isActive
                          ? Icons.check_circle_outline_rounded
                          : Icons.pause_circle_outline_rounded,
                      size: 16,
                      color: isActive
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Status akun: ${isActive ? 'Aktif' : 'Nonaktif'}',
                        style: GoogleFonts.nunitoSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: studentId == null || isUpdatingStatus
                          ? null
                          : () => _toggleStudentStatus(student),
                      icon: isUpdatingStatus
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Icon(
                              isActive
                                  ? Icons.block_outlined
                                  : Icons.check_circle_outline_rounded,
                              size: 15,
                            ),
                      label: Text(
                        isUpdatingStatus
                            ? 'Menyimpan'
                            : isActive
                            ? 'Nonaktifkan'
                            : 'Aktifkan',
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: isActive
                            ? AppColors.error
                            : AppColors.success,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => _toggleStudentDetails(student),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          studentId != null &&
                                  _expandedStudentIds.contains(studentId)
                              ? 'Tutup Info'
                              : 'Lihat Info Selengkapnya',
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          studentId != null &&
                                  _expandedStudentIds.contains(studentId)
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (studentId == null) return card;

    return CompositedTransformTarget(
      link: _studentCardLinks.putIfAbsent(studentId, LayerLink.new),
      child: card,
    );
  }

  Widget _buildStudentDetails(String studentId) {
    final details = _studentDetails[studentId];
    final parents = details?['orangtua'] is List
        ? (details!['orangtua'] as List)
              .map((parent) => parent.toString().trim())
              .where((name) => name.isNotEmpty)
              .toList()
        : <String>[];

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              offset: Offset(0, -4),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _closeStudentDetails(studentId),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                label: const Text('Tutup Info'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ),
            if (_loadingStudentDetails.contains(studentId))
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2,
                  ),
                ),
              )
            else if (details == null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _studentDetailErrors[studentId] ??
                        'Informasi siswa belum tersedia.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.error,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _loadStudentDetails(studentId),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Coba lagi'),
                  ),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detailLine('NISN', details['nisn'] ?? 'Belum diisi'),
                  _detailLine(
                    'Tingkat Kelas',
                    details['tingkat_kelas'] ?? 'Belum ditentukan',
                  ),
                  _detailLine(
                    'Orang Tua',
                    parents.isEmpty ? 'Belum terhubung' : parents.join(', '),
                  ),
                  _detailLine('Email', details['email'] ?? 'Belum ada email'),
                  _detailLine(
                    'Total Poin',
                    '★ ${details['total_poin'] ?? 0} Poin',
                    isLast: true,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _detailLine(String label, dynamic rawValue, {bool isLast = false}) {
    final value = rawValue?.toString().trim();
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textTertiary,
              ),
            ),
          ),
          const Text(': ', style: TextStyle(fontSize: 12)),
          Expanded(
            child: Text(
              value == null || value.isEmpty ? '-' : value,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentAvatar(String initials, String? photoUrl) {
    return Container(
      width: 48,
      height: 48,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [Colors.white, Color(0xFF67D7FC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFFB2E7FC),
            offset: Offset(0, 2),
            blurRadius: 0,
          ),
        ],
      ),
      padding: const EdgeInsets.all(2.5),
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFDDF3FF),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: photoUrl == null
            ? _buildStudentAvatarFallback(initials)
            : ClipOval(
                child: Image.network(
                  photoUrl,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, error, _) {
                    debugPrint(
                      '[STUDENT AVATAR ERROR] Failed loading image from: $photoUrl | Error: $error',
                    );
                    return _buildStudentAvatarFallback(initials);
                  },
                ),
              ),
      ),
    );
  }

  Widget _buildStudentAvatarFallback(String initials) {
    return Text(
      initials,
      style: GoogleFonts.nunitoSans(
        fontSize: 15,
        fontWeight: FontWeight.w900,
        color: AppColors.primary,
      ),
    );
  }

  Widget _buildStatus(String status) {
    final bool active = status.toLowerCase() == 'aktif';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFD1FAE5) : const Color(0xFFEFF1F7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? const Color(0xFFA7F3D0) : const Color(0xFFDCEFFF),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: active ? const Color(0xFF059669) : AppColors.textSecondary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Text(
            status,
            style: GoogleFonts.nunitoSans(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: active ? const Color(0xFF059669) : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentDetailsPopup extends StatefulWidget {
  const _StudentDetailsPopup({
    super.key,
    required this.isOpen,
    required this.onDismissed,
    required this.child,
  });

  final bool isOpen;
  final VoidCallback onDismissed;
  final Widget child;

  @override
  State<_StudentDetailsPopup> createState() => _StudentDetailsPopupState();
}

class _StudentDetailsPopupState extends State<_StudentDetailsPopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool _dismissalScheduled = false;
  int _animationGeneration = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 220),
    )..addStatusListener(_handleAnimationStatus);
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    if (widget.isOpen) _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _StudentDetailsPopup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isOpen == widget.isOpen) return;

    _animationGeneration++;
    if (widget.isOpen) {
      _dismissalScheduled = false;
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status != AnimationStatus.dismissed ||
        widget.isOpen ||
        _dismissalScheduled) {
      return;
    }

    _dismissalScheduled = true;
    final generation = _animationGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.isOpen && generation == _animationGeneration) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !widget.isOpen,
      child: FadeTransition(
        opacity: _progress,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(_progress),
          child: SizeTransition(
            sizeFactor: _progress,
            alignment: Alignment.bottomCenter,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
