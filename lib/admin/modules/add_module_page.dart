import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'models/module_model.dart';
import 'providers/module_provider.dart';

class AddModulePage extends StatefulWidget {
  final ModuleModel? moduleToEdit;
  final ModuleProvider? moduleProvider;

  const AddModulePage({super.key, this.moduleToEdit, this.moduleProvider})
    : assert(moduleToEdit == null || moduleProvider != null);

  @override
  State<AddModulePage> createState() => _AddModulePageState();
}

class _AddModulePageState extends State<AddModulePage> {
  static const Color surface = Color(0xFFF8F9FF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color surfaceLow = Color(0xFFEFF4FF);
  static const Color surfaceHigh = Color(0xFFDCE9FF);
  static const Color primary = Color(0xFF004AC6);
  static const Color primaryContainer = Color(0xFF2563EB);
  static const Color primaryFixed = Color(0xFFDBE1FF);
  static const Color text = Color(0xFF0B1C30);
  static const Color textSecondary = Color(0xFF434655);
  static const Color outline = Color(0xFF737686);
  static const Color secondaryContainer = Color(0xFFDAE2FD);
  static const Color tertiary = Color(0xFF006242);
  static const Color error = Color(0xFFBA1A1A);

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _urlController = TextEditingController();

  String _moduleType = 'Video Belajar';
  String _level = 'SD';
  String? _materialFile;
  String? _coverFile;
  PlatformFile? _selectedPdfFile;
  Uint8List? _selectedPdfBytes;
  bool _isSaving = false;

  final List<String> _moduleTypes = ['Video Belajar', 'PDF / Dokumen'];

  final List<String> _levels = ['SD', 'SMP', 'SMA/K'];

  bool get _isEditing => widget.moduleToEdit != null;

  bool get _isVideoModule {
    final module = widget.moduleToEdit;
    if (module == null) return _moduleType == _moduleTypes.first;

    switch (module.idTipeModul?.toUpperCase()) {
      case 'MDL-VIDEO':
      case '1':
        return true;
      case 'MDL-PDF':
      case '2':
        return false;
    }

    final material = module.fileMateri?.toLowerCase() ?? '';
    final typeInfo = '${module.namaTipe ?? ''} ${module.tipeFile ?? ''}'
        .toLowerCase();
    if (module.isPdf ||
        typeInfo.contains('pdf') ||
        typeInfo.contains('dokumen') ||
        typeInfo.contains('document') ||
        typeInfo.contains('ppt') ||
        material.endsWith('.pdf') ||
        material.endsWith('.ppt') ||
        material.endsWith('.pptx')) {
      return false;
    }
    if (module.isVideo ||
        module.youtubeId != null ||
        typeInfo.contains('video') ||
        typeInfo.contains('stream')) {
      return true;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    final module = widget.moduleToEdit;
    if (module == null) return;

    _titleController.text = module.judulModul;
    _urlController.text = _initialVideoUrl(module);
    _moduleType = _isVideoModule ? _moduleTypes.first : _moduleTypes.last;
    _level = _levelLabel(module);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  String _levelLabel(ModuleModel module) {
    final value = '${module.namaJenjang ?? ''} ${module.idJenjang ?? ''}'
        .toLowerCase();
    if (value.contains('smp') ||
        value.contains('jnj-smp') ||
        value.endsWith(' 2')) {
      return 'SMP';
    }
    if (value.contains('sma') ||
        value.contains('smk') ||
        value.contains('jnj-sma') ||
        value.endsWith(' 3')) {
      return 'SMA/K';
    }
    return 'SD';
  }

  String _initialVideoUrl(ModuleModel module) {
    final candidates = [
      module.youtubeId != null ? module.videoPlayUrl : null,
      module.fileUrl,
      module.fileMateri,
    ];
    for (final candidate in candidates) {
      final value = candidate?.trim();
      if (value == null || value.isEmpty) continue;
      final uri = Uri.tryParse(value);
      if (uri != null &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          uri.host.isNotEmpty &&
          !_isStoredFilePath(uri.path)) {
        return value;
      }
    }
    return '';
  }

  bool _isStoredFilePath(String path) {
    final normalizedPath = path.toLowerCase();
    return normalizedPath.contains('/storage/') ||
        normalizedPath.endsWith('.mp4') ||
        normalizedPath.endsWith('.pdf') ||
        normalizedPath.endsWith('.ppt') ||
        normalizedPath.endsWith('.pptx');
  }

  String _fileDisplayName(String? value) {
    if (value == null || value.trim().isEmpty) return 'Belum ada file PDF';
    final uri = Uri.tryParse(value.trim());
    final path = uri != null && uri.pathSegments.isNotEmpty
        ? uri.pathSegments.last
        : value.trim().split(RegExp(r'[/\\]')).last;
    return Uri.decodeComponent(path);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: surface,
      bottomNavigationBar: _buildBottomActions(),

      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: Column(
                  children: [
                    _buildIntroCard(),
                    const SizedBox(height: 16),
                    _buildTitleCard(),
                    const SizedBox(height: 16),
                    _buildTypeCard(),
                    const SizedBox(height: 16),
                    _buildLevelCard(),
                    const SizedBox(height: 16),
                    if (!_isEditing) ...[
                      _buildUploadCard(),
                      const SizedBox(height: 16),
                      _buildDividerText(),
                      const SizedBox(height: 16),
                      _buildUrlCard(),
                    ] else ...[
                      _buildEditMaterialCard(),
                    ],
                    if (!_isEditing) ...[
                      const SizedBox(height: 16),
                      _buildCoverCard(),
                    ],
                    const SizedBox(height: 16),
                    _buildAnnouncementCard(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: surface.withValues(alpha: .94),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B1C30).withValues(alpha: .04),
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              color: text,
              tooltip: 'Kembali',
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isEditing ? 'Edit Modul' : 'Tambah Modul',
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: text,
                    ),
                  ),
                  Text(
                    _isEditing
                        ? 'Perbarui informasi modul'
                        : 'Draft Otomatis Tersimpan',
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                color: primary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B1C30).withValues(alpha: .04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildIntroCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _isEditing ? 'Perbarui Informasi Modul' : 'Informasi Modul Baru',
            style: const TextStyle(
              fontSize: 18,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isEditing
                ? 'Ubah informasi modul pembelajaran, lalu simpan perubahan.'
                : 'Formulir ini digunakan oleh admin untuk menambahkan modul baru ke sistem pembelajaran sekolah dan madrasah.',
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitleCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Judul Modul Pembelajaran *',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: text,
                  ),
                ),
              ),
              Text(
                '${_titleController.text.length}/100',
                style: const TextStyle(fontSize: 11, color: textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            maxLength: 100,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Masukkan judul modul pembelajaran...',
              hintStyle: const TextStyle(fontSize: 14, color: outline),
              prefixIcon: const Icon(
                Icons.menu_book_outlined,
                color: primary,
                size: 20,
              ),
              filled: true,
              fillColor: surfaceLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primary, width: 1.5),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 14, color: textSecondary),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Gunakan judul yang ringkas, deskriptif, dan memuat bab kompetensi.',
                  style: TextStyle(fontSize: 11, color: textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTypeCard() {
    if (_isEditing) {
      final type = _isVideoModule ? _moduleTypes.first : _moduleTypes.last;
      final isVideo = _isVideoModule;
      return _card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Jenis Modul',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: text,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 70,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    isVideo
                        ? Icons.smart_display_outlined
                        : Icons.description_outlined,
                    size: 20,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          type,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isVideo ? 'MP4, Stream' : 'E-book & Catatan',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.white.withValues(alpha: .8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.lock_outline, size: 18, color: Colors.white),
                ],
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Jenis modul mengikuti data yang sudah tersimpan dan tidak dapat diubah saat mengedit.',
              style: TextStyle(fontSize: 11, color: textSecondary),
            ),
          ],
        ),
      );
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Jenis Modul *',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: _moduleTypes.map((type) {
              final selected = _moduleType == type;
              final isVideo = type == 'Video Belajar';

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: type == _moduleTypes.first ? 4 : 0,
                    left: type == _moduleTypes.last ? 4 : 0,
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _moduleType = type),
                    child: Container(
                      height: 70,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: selected ? primary : surfaceLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isVideo
                                ? Icons.smart_display_outlined
                                : Icons.description_outlined,
                            size: 20,
                            color: selected ? Colors.white : textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  type,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: selected ? Colors.white : text,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isVideo ? 'MP4, Stream' : 'E-book & Catatan',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: selected
                                        ? Colors.white.withValues(alpha: .8)
                                        : textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Jenjang Pendidikan *',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: text,
                  ),
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.school_outlined, size: 14, color: tertiary),
                  const SizedBox(width: 3),
                  const Text(
                    'Terpilih: ',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tertiary,
                    ),
                  ),
                  Text(
                    _level,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tertiary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: _levels.map((level) {
              final selected = _level == level;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: level != _levels.last ? 4 : 0,
                    left: level != _levels.first ? 4 : 0,
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => _level = level),
                    child: Container(
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected ? primary : surfaceLow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        level,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : text,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Upload Berkas Materi (PDF / PPT)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Opsional jika modul berbasis video/tautan eksternal.',
            style: TextStyle(fontSize: 11, color: textSecondary),
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _showMaterialPicker(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surfaceLow,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: primaryFixed,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.cloud_upload_outlined,
                      color: primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _materialFile ?? 'Pilih berkas atau seret ke sini',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Format: .pdf, .ppt, .pptx (Maksimal 50MB)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: textSecondary),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _showMaterialPicker,
                    icon: const Icon(Icons.folder_open_outlined, size: 18),
                    label: const Text('Jelajahi File'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: card,
                      foregroundColor: primary,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  if (_materialFile != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: surfaceHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.task_alt, color: tertiary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _materialFile!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: text,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              setState(() => _materialFile = null);
                            },
                            icon: const Icon(
                              Icons.close,
                              size: 16,
                              color: error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditMaterialCard() {
    final module = widget.moduleToEdit!;
    final isVideo = _isVideoModule;
    final existingPdf = _fileDisplayName(module.fileMateri ?? module.fileUrl);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isVideo ? 'Tautan Video' : 'Berkas PDF',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: surfaceLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: isVideo
                ? TextField(
                    controller: _urlController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      hintText: 'https://www.youtube.com/watch?v=...',
                      prefixIcon: Icon(Icons.link, color: primary),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  )
                : Row(
                    children: [
                      const Icon(Icons.picture_as_pdf_outlined, color: primary),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedPdfFile?.name ?? existingPdf,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _isSaving ? null : _pickPdf,
                        child: Text(
                          _selectedPdfFile == null ? 'Pilih PDF' : 'Ganti',
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, size: 14, color: textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  isVideo
                      ? 'Tautan baru akan menggantikan tautan video sebelumnya setelah disimpan.'
                      : 'PDF baru akan menggantikan berkas sebelumnya setelah disimpan.',
                  style: const TextStyle(fontSize: 11, color: textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickPdf() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
      );
      if (files.isEmpty) return;
      if (files.length > 1) {
        _showMessage('Pilih satu berkas PDF saja.');
        return;
      }
      final file = files.single;

      if (file.extension?.toLowerCase() != 'pdf') {
        _showMessage('Pilih berkas dengan format PDF.');
        return;
      }
      final fileSize = await file.length();
      if (fileSize == null) {
        _showMessage('Ukuran berkas PDF tidak dapat dibaca.');
        return;
      }
      if (fileSize > 50 * 1024 * 1024) {
        _showMessage('Ukuran PDF maksimal 50 MB.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedPdfFile = file;
        _selectedPdfBytes = bytes;
      });
    } catch (error) {
      _showMessage('Gagal memilih PDF: $error');
    }
  }

  void _showMaterialPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Pilih Berkas Materi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(
                    Icons.picture_as_pdf_outlined,
                    color: error,
                  ),
                  title: const Text('dokumen_materi.pdf'),
                  onTap: () {
                    setState(() => _materialFile = 'dokumen_materi.pdf');
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.slideshow_outlined, color: primary),
                  title: const Text('presentasi_materi.pptx'),
                  onTap: () {
                    setState(() => _materialFile = 'presentasi_materi.pptx');
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDividerText() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              color: surfaceHigh,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text(
            'Atau masukkan tautan video / materi daring',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Container(
            height: 2,
            decoration: BoxDecoration(
              color: surfaceHigh,
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUrlCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Expanded(
                child: Text(
                  'Tautan Video / Materi Luar',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: text,
                  ),
                ),
              ),
              Text(
                'Streaming / Cloud',
                style: TextStyle(fontSize: 11, color: textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              hintText: 'https://www.youtube.com/watch?v=...',
              hintStyle: const TextStyle(fontSize: 14, color: outline),
              prefixIcon: const Icon(
                Icons.link,
                color: textSecondary,
                size: 20,
              ),
              filled: true,
              fillColor: surfaceLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: primary, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Mendukung YouTube, Vimeo, Google Drive, atau LMS internal.',
            style: TextStyle(fontSize: 11, color: textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildCoverCard() {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gambar Sampul / Thumbnail (Opsional)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: text,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Rasio rekomendasi 16:9 untuk card pembelajaran siswa.',
            style: TextStyle(fontSize: 11, color: textSecondary),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: surfaceLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 80,
                  height: 56,
                  decoration: BoxDecoration(
                    color: surfaceHigh,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.image_outlined,
                    size: 24,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() => _coverFile = 'sampul_modul.jpg');
                        },
                        icon: const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 16,
                        ),
                        label: const Text('Pilih Sampul'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _coverFile ?? 'Belum ada file dipilih',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: textSecondary,
                        ),
                      ),
                    ],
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
  // BOTTOM ACTIONS
  // ============================================================

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: surface,
        border: const Border(top: BorderSide(color: surfaceHigh, width: 1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B1C30).withValues(alpha: .08),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: SizedBox(
                height: 42,
                child: OutlinedButton(
                  onPressed: _isSaving ? null : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: surfaceLow,
                    foregroundColor: text,
                    side: BorderSide.none,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: const Text(
                    'Batal',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 8),

            Expanded(
              flex: 3,
              child: SizedBox(
                height: 42,
                child: ElevatedButton.icon(
                  onPressed: _isSaving
                      ? null
                      : _isEditing
                      ? _saveModuleChanges
                      : _publishModule,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(
                          _isEditing
                              ? Icons.save_outlined
                              : Icons.publish_outlined,
                          size: 17,
                        ),
                  label: Text(
                    _isSaving
                        ? 'Menyimpan...'
                        : _isEditing
                        ? 'Simpan Perubahan'
                        : 'Terbitkan Modul',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryContainer,
                    foregroundColor: Colors.white,
                    elevation: 1,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _publishModule() {
    _showMessage('Modul siap diterbitkan.');
  }

  Future<void> _saveModuleChanges() async {
    final module = widget.moduleToEdit!;
    final provider = widget.moduleProvider!;
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showMessage('Judul modul wajib diisi.');
      return;
    }

    setState(() => _isSaving = true);
    final originalLevel = _levelLabel(module);
    final jenjangCode = _level == originalLevel
        ? module.idJenjang
        : switch (_level) {
            'SD' => 'JNJ-SD',
            'SMP' => 'JNJ-SMP',
            _ => 'JNJ-SMA',
          };
    final enteredUrl = _urlController.text.trim();
    final selectedPdf = _selectedPdfFile;
    final data = <String, dynamic>{
      'judul_modul': title,
      'kode_tipe_modul':
          module.idTipeModul ?? (_isVideoModule ? 'MDL-VIDEO' : 'MDL-PDF'),
      'kode_jenjang': jenjangCode,
      'kode_tingkat_kelas': module.idTingkatKelas,
      'kode_mapel': module.idMapel,
      'berkas_materi': selectedPdf != null
          ? null
          : _isVideoModule && enteredUrl.isNotEmpty
          ? enteredUrl
          : module.fileMateri,
      'file_url': _isVideoModule
          ? (enteredUrl.isEmpty ? null : enteredUrl)
          : selectedPdf != null
          ? null
          : module.fileUrl,
      'tipe_berkas': module.tipeFile,
      'foto_modul': module.fotoModul,
      'status_modul': module.progressModul,
      'poin_modul': module.poinModul,
      'kkm_kuis': module.kkmQuiz,
    };
    final saved = selectedPdf == null
        ? await provider.updateModule(module.idModul, data)
        : await provider.updateModuleWithPdf(
            module.idModul,
            data,
            pdfBytes: _selectedPdfBytes!,
            filename: selectedPdf.name,
          );

    if (!mounted) return;
    setState(() => _isSaving = false);
    if (!saved) {
      _showMessage(provider.error ?? 'Gagal menyimpan perubahan modul.');
      return;
    }

    _showMessage('Perubahan modul berhasil disimpan.');
    Navigator.pop(context, true);
  }

  Widget _buildAnnouncementCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: secondaryContainer,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B1C30).withValues(alpha: .03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lightbulb_outline,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pengumuman Distribusi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: text,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Modul yang diterbitkan akan langsung dapat diakses oleh guru dan siswa pada jenjang yang dipilih secara otomatis tanpa persetujuan tambahan.',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.45,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
