import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'registration.dart';
import 'password_reset_page.dart';

import 'package:arrava_mobile/admin/admin_shell.dart';
import 'package:arrava_mobile/core/network/api_client.dart';
import 'package:arrava_mobile/core/storage/secure_storage.dart';
import 'package:arrava_mobile/screens/dashboard_screen.dart';
import 'package:arrava_mobile/parent/parent_dashboard_screen.dart';
import 'package:arrava_mobile/services/auth_service.dart';
import 'package:arrava_mobile/shared/widgets/arrava_logo.dart';

/* =====================================================================
   1. PENGATURAN (Gambar, Warna, dan Parameter Efek)
   ===================================================================== */

class FloatCfg {
  final int dur; // ms per naik-turun (4200, 3000)
  final double ax; // jarak geser kiri-kanan % (5, 4)
  final double ay; // jarak geser naik-turun % (12, 10)
  final double ph; // fase awal (0, 0.5)
  final double o; // opacity dasar (0.55, 1.0)
  final double heightFactor; // tinggi lapisan (1.0, 1.2)

  const FloatCfg({
    required this.dur,
    required this.ax,
    required this.ay,
    required this.ph,
    required this.o,
    required this.heightFactor,
  });
}

class LoginEffectCfg {
  static const int durationMs = 1400; // lama transisi (ms)
  static const double bgBack = 1.15; // jarak latar belakang belakang naik (persis web)
  static const double bgFront = 1.30; // jarak latar depan naik (persis web)
  static const double drop = 1.1; // jarak partikel turun

  // Gambar aset sesuai petunjuk
  static const imgBg = 'assets/backgorund1.png'; // gambar 1 = latar belakang
  static const imgFloat = 'assets/backgorund3.png'; // gambar 2 = partikel mengambang

  // Dua lapisan partikel
  static const floats = [
    FloatCfg(dur: 4200, ax: 5, ay: 12, ph: 0.0, o: 0.55, heightFactor: 1.0),
    FloatCfg(dur: 3000, ax: 4, ay: 10, ph: 0.5, o: 1.0, heightFactor: 1.2),
  ];

  // Warna
  static const ink = Color(0xFF0B2A6B);
  static const sub = Color(0xFF3A5AA8);
  static const accent = Color(0xFF1F6BFF);
  static const stage = Color(0xFFE8EEFB);
  static const cardBg = Color(0xFFF4F7FF);
  static const oceanBg = Color(0xFF0E59E0); // Warna dasar ekstensi di bawah gelombang piksel agar saat transisi naik tidak ada celah putih
}

/* =====================================================================
   2. FUNGSI BANTU MATEMATIKA
   ===================================================================== */

/// Easing sinus untuk gerak mengambang: ease(t)
double _ease(double t) => -(math.cos(math.pi * t) - 1) / 2;

/// Bolak-balik 0 -> 1 -> 0 seiring waktu
double _pingpong(double ms, double d, double ph) {
  final p = ((ms / d) + ph) % 2;
  return p < 1 ? p : 2 - p;
}

/// Easing cubic untuk transisi login: pelan -> cepat -> pelan
double _cubicInOut(double t) {
  return t < 0.5
      ? 4 * t * t * t
      : 1.0 - math.pow(-2 * t + 2, 3) / 2.0;
}

/// Batasi nilai ke rentang 0..1
double _clamp(double v) => v.clamp(0.0, 1.0);

/* =====================================================================
   3. HALAMAN LOGIN DENGAN ADAPTASI EFEK TWEEN FLOAT + TRANSISI NAIK
   ===================================================================== */

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final Ticker _ticker;
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);

  double _s = 0.0; // progres transisi (0..1)
  double _target = 0.0; // tujuan: 0 = login, 1 = sudah masuk
  double _ms = 0.0; // waktu berjalan (ms)
  double _lastTime = 0.0;

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  String _errorMessage = '';
  String _loggedInUserName = '';

  @override
  void initState() {
    super.initState();

    // Ticker untuk loop animasi (+-60fps)
    _ticker = createTicker((elapsed) {
      final now = elapsed.inMicroseconds / 1000.0;
      final dt = _lastTime == 0.0 ? 16.0 : (now - _lastTime);
      _lastTime = now;
      _ms = now;

      // Gerakkan _s menuju _target seiring waktu sesuai durationMs
      if (_s < _target) {
        _s = math.min(_target, _s + dt / LoginEffectCfg.durationMs);
      } else if (_s > _target) {
        _s = math.max(_target, _s - dt / LoginEffectCfg.durationMs);
      }

      _frame.value++;
    })..start();

    _loadRememberedEmail();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadRememberedEmail() async {
    final rememberMe = await SecureStorage.read('remember_me');
    if (rememberMe == 'true') {
      final savedEmail = await SecureStorage.read('saved_email');
      final savedPassword = await SecureStorage.read('saved_password');
      if (mounted) {
        setState(() {
          if (savedEmail != null && savedEmail.isNotEmpty) {
            _emailController.text = savedEmail;
          }
          if (savedPassword != null && savedPassword.isNotEmpty) {
            _passwordController.text = savedPassword;
          }
          _rememberMe = true;
        });
      }
    }
  }

  Future<void> _handleLogin() async {
    if (_isLoading) return;
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      var result = await AuthService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      if (result['otp_required'] == true) {
        setState(() => _isLoading = false);
        final retrySeconds = result['retry_after'] is num
            ? (result['retry_after'] as num).toInt()
            : 60;
        final verifiedResult = await Navigator.of(context)
            .push<Map<String, dynamic>>(
          MaterialPageRoute(
            builder: (_) => LoginOtpScreen(
              loginId: result['login_id']?.toString() ?? '',
              email:
                  result['email']?.toString() ?? _emailController.text.trim(),
              retryAfter: Duration(seconds: retrySeconds.clamp(0, 86400)),
            ),
          ),
        );
        if (!mounted || verifiedResult == null) return;
        result = verifiedResult;
      }

      final user = result['user'];
      final role =
          (user['kode_tipe_pengguna'] ?? user['id_tipeuser'])?.toString() ?? '';
      final userName =
          (user['nama_pengguna'] ?? user['nama'])?.toString() ?? 'Pengguna';

      if (_rememberMe) {
        await SecureStorage.write('saved_email', _emailController.text.trim());
        await SecureStorage.write('saved_password', _passwordController.text);
        await SecureStorage.write('remember_me', 'true');
      } else {
        await SecureStorage.delete('saved_email');
        await SecureStorage.delete('saved_password');
        await SecureStorage.delete('remember_me');
      }

      setState(() {
        _loggedInUserName = userName;
        _target = 1.0; // <-- PEMICU TRANSISI NAIK!
      });

      // Tunggu hingga transisi selesai penuh
      await Future.delayed(
        const Duration(milliseconds: LoginEffectCfg.durationMs + 200),
      );

      if (!mounted) return;

      Widget destinationPage;
      if (role == 'PERAN-ADMIN' || role == '1') {
        destinationPage = const AdminShell();
      } else if (role == 'PERAN-GURU' || role == '2') {
        destinationPage = const AdminShell(isTeacher: true);
      } else if (role == 'PERAN-SISWA' || role == '3') {
        destinationPage = const DashboardScreen();
      } else if (role == 'PERAN-ORTU' || role == '4') {
        destinationPage = const ParentDashboardScreen();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Role pengguna tidak dikenali.')),
        );
        setState(() => _target = 0.0);
        return;
      }

      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, _, _) => destinationPage,
          transitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (_, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _target = 0.0;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _openPasswordReset() async {
    FocusScope.of(context).unfocus();
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => PasswordResetPage(
          initialEmail: _emailController.text.trim(),
        ),
      ),
    );
    if (!mounted || email == null) return;
    final savedEmail = await SecureStorage.read('saved_email');
    if (savedEmail?.toLowerCase() == email.toLowerCase()) {
      await SecureStorage.delete('saved_password');
    }
    if (!mounted) return;
    setState(() {
      _emailController.text = email;
      _passwordController.clear();
      _errorMessage = '';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kata sandi berhasil diubah. Silakan masuk kembali.')),
    );
  }

  /// Gambar piksel tajam tanpa blur
  Widget _pixelImage(
    String path, {
    BoxFit fit = BoxFit.cover,
    Alignment alignment = Alignment.center,
  }) {
    return Image.asset(
      path,
      fit: fit,
      alignment: alignment,
      filterQuality: FilterQuality.none,
      width: double.infinity,
      height: double.infinity,
    );
  }

  /// Membangun lapisan latar belakang dengan ekstensi warna dasar #0E59E0 di bawahnya
  /// agar saat transisi naik (translateY negatif) tidak ada celah kosong di bawah (persis .bg::after di web)
  Widget _buildBgLayer({
    required double w,
    required double h,
    required double translateY,
    double opacity = 1.0,
    bool mirror = false,
  }) {
    return Positioned(
      left: 0,
      top: 0,
      width: w,
      height: h,
      child: Transform.translate(
        offset: Offset(0, translateY),
        child: Opacity(
          opacity: opacity,
          child: Transform(
            alignment: Alignment.center,
            transform: mirror
                ? (Matrix4.identity()..scaleByDouble(-1.2, 1.2, 1.0, 1.0))
                : Matrix4.identity(),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: _pixelImage(
                    LoginEffectCfg.imgBg,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
                // Ekstensi warna dasar di bawah gelombang piksel (persis CSS .bg::after)
                Positioned(
                  top: h - 2,
                  left: -w * 0.3,
                  right: -w * 0.3,
                  height: 1500,
                  child: Container(
                    color: LoginEffectCfg.oceanBg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LoginEffectCfg.stage,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double w = constraints.maxWidth;
              final double h = constraints.maxHeight;

              return ClipRect(
                child: AnimatedBuilder(
                  animation: _frame,
                  builder: (context, _) {
                    final double p = _cubicInOut(_s);

                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        // ===============================================
                        // 1. LAPISAN EFEK (Di belakang konten)
                        // ===============================================

                        // (a) Latar Belakang Lapisan 1 (naik pelan, persis web bgBack)
                        _buildBgLayer(
                          w: w,
                          h: h,
                          translateY: -p * h * LoginEffectCfg.bgBack,
                          opacity: 1.0,
                          mirror: false,
                        ),

                        // (b) Latar Belakang Lapisan 2 (naik cepat, cermin, transparan, persis web bgFront)
                        _buildBgLayer(
                          w: w,
                          h: h,
                          translateY: -p * h * LoginEffectCfg.bgFront,
                          opacity: 0.55,
                          mirror: true,
                        ),

                        // (c) Dua Lapisan Partikel Mengambang (turun + memudar)
                        ..._buildFloats(w, h, p),

                        // ===============================================
                        // 2. LAYAR LOGIN (Terangkat ke atas & memudar saat transisi)
                        // ===============================================
                        Positioned.fill(
                          child: Transform.translate(
                            offset: Offset(0, -p * h * 0.8),
                            child: Opacity(
                              opacity: _clamp(1.0 - p * 1.6),
                              child: IgnorePointer(
                                ignoring: _s > 0.05,
                                child: _buildLoginForm(context, w, h),
                              ),
                            ),
                          ),
                        ),

                        // ===============================================
                        // 3. HALAMAN SETELAH LOGIN (Naik dari bawah menutupi layar)
                        // ===============================================
                        ..._buildHomeTransitionSheet(w, h, p),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  /// Membangun partikel mengambang
  List<Widget> _buildFloats(double w, double h, double p) {
    final double fade = _clamp(1.0 - p * 1.4);

    return LoginEffectCfg.floats.map((l) {
      final double layerW = w * 1.12;
      final double layerH = h * l.heightFactor;

      final double ex =
          _ease(_pingpong(_ms, l.dur * 1.3, l.ph)) * 2.0 - 1.0;
      final double ey =
          _ease(_pingpong(_ms, l.dur.toDouble(), 0)) * 2.0 - 1.0;

      final double floatX = ex * l.ax / 100.0 * layerW;
      final double floatY = -ey * l.ay / 100.0 * layerH;
      final double dropY = p * h * LoginEffectCfg.drop;

      return Positioned(
        left: w * (-0.06),
        width: layerW,
        height: layerH,
        bottom: h * (-0.14),
        child: Transform.translate(
          offset: Offset(floatX, floatY + dropY),
          child: Opacity(
            opacity: (l.o * fade).clamp(0.0, 1.0),
            child: _pixelImage(
              LoginEffectCfg.imgFloat,
              fit: BoxFit.fill,
              alignment: Alignment.bottomCenter,
            ),
          ),
        ),
      );
    }).toList();
  }

  /// Membangun Form Login Asli Arrava
  Widget _buildLoginForm(BuildContext context, double w, double h) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),

          // Logo & Header
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFDCEFFF), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF007FBE).withValues(alpha: 0.15),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const ArravaLogo(
                size: 44,
              ),
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'Arrava Mobile',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: LoginEffectCfg.ink,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),

          const Text(
            'Silakan login untuk melanjutkan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: LoginEffectCfg.sub,
            ),
          ),

          const SizedBox(height: 28),

          // Card Login Form
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFC9D7F5), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0A2878).withValues(alpha: 0.12),
                  blurRadius: 28,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Label Username
                  const Text(
                    'Username atau Email',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: LoginEffectCfg.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _emailController,
                    validator: (val) =>
                        (val == null || val.trim().isEmpty)
                            ? 'Username atau email wajib diisi'
                            : null,
                    decoration: InputDecoration(
                      hintText: 'admin / username',
                      hintStyle: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.alternate_email,
                        size: 20,
                        color: LoginEffectCfg.sub,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFFC9D7F5),
                          width: 1.5,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFFC9D7F5),
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: LoginEffectCfg.accent,
                          width: 2.0,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Label Password
                  const Text(
                    'Kata Sandi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: LoginEffectCfg.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    validator: (val) =>
                        (val == null || val.trim().isEmpty)
                            ? 'Kata sandi wajib diisi'
                            : null,
                    decoration: InputDecoration(
                      hintText: '••••••••',
                      hintStyle: TextStyle(
                        color: Colors.grey[400],
                        fontSize: 14,
                      ),
                      prefixIcon: const Icon(
                        Icons.lock_outline,
                        size: 20,
                        color: LoginEffectCfg.sub,
                      ),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                          color: Colors.grey[500],
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFFC9D7F5),
                          width: 1.5,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: Color(0xFFC9D7F5),
                          width: 1.5,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(
                          color: LoginEffectCfg.accent,
                          width: 2.0,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Ingat Saya & Lupa Password
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: _rememberMe,
                                onChanged: (val) {
                                  setState(() => _rememberMe = val ?? false);
                                },
                                activeColor: LoginEffectCfg.accent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Flexible(
                              child: Text(
                                'Ingat saya',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: LoginEffectCfg.sub,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _isLoading ? null : _openPasswordReset,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Lupa kata sandi?',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: LoginEffectCfg.accent,
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (_errorMessage.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _errorMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFC0262D),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  // Tombol Masuk
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: LoginEffectCfg.accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 50),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Masuk',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                  TextButton(
                    onPressed: _isLoading
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RegistrationScreen(),
                            ),
                          ),
                    child: const Text('Daftar sebagai siswa'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  /// Membangun Halaman Setelah Login (Home Panel yang naik dari bawah menutupi layar)
  /// Dilengkapi ekstensi cardBg di bawahnya agar tidak ada celah saat bergerak naik (persis .home-panel::after di web)
  List<Widget> _buildHomeTransitionSheet(double w, double h, double p) {
    if (_s <= 0.001) return const [];

    final double q = _clamp((p - 0.2) / 0.8);
    final double sheetTop = (1.0 - q) * h;

    return [
      Positioned(
      left: 0,
      right: 0,
      top: sheetTop,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Container utama panel home
          Container(
            width: w,
            height: h,
            padding: EdgeInsets.fromLTRB(
              24,
              20,
              24,
              24 + MediaQuery.of(context).padding.bottom,
            ),
            decoration: const BoxDecoration(
              color: LoginEffectCfg.cardBg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x330A2878),
                  blurRadius: 30,
                  offset: Offset(0, -10),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Grab handle di atas
                Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB9C8EE),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),

                const Spacer(),

                // Success Icon (lingkaran hijau lembut persis web .success-icon-wrap)
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFA7F3D0),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.15),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_rounded,
                      color: Color(0xFF10B981),
                      size: 36,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Salam Nama User (persis web: Halo, [Nama]!)
                Text(
                  _loggedInUserName.isNotEmpty
                      ? 'Halo, $_loggedInUserName!'
                      : 'Halo!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: LoginEffectCfg.ink,
                  ),
                ),
                const SizedBox(height: 8),

                // Subtitle (persis web: Login berhasil. Mengalihkan ke dashboard...)
                const Text(
                  'Login berhasil. Mengalihkan ke dashboard...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: LoginEffectCfg.sub,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 24),

                // Badge status persiapan dashboard (persis web .success-badge)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFD6E0F7),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0A1E5A).withValues(alpha: 0.06),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            LoginEffectCfg.accent,
                          ),
                        ),
                      ),
                      SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          'Menyiapkan dashboard...',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: LoginEffectCfg.sub,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const Spacer(),

                // Progress indicator transisi halus di bagian bawah
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: q,
                    backgroundColor: const Color(0xFFD6E0F7),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      LoginEffectCfg.accent,
                    ),
                    minHeight: 6,
                  ),
                ),

                const SizedBox(height: 12),
              ],
            ),
          ),

          // Ekstensi warna cardBg di bawah panel (persis .home-panel::after di web)
          Positioned(
            top: h - 2,
            left: 0,
            right: 0,
            height: 1000,
            child: Container(
              color: LoginEffectCfg.cardBg,
            ),
          ),
        ],
      ),
    ),
  ];
}
}

/* =====================================================================
   4. HALAMAN VERIFIKASI OTP LOGIN (6 DIGIT)
   ===================================================================== */

class LoginOtpScreen extends StatefulWidget {
  const LoginOtpScreen({
    super.key,
    required this.loginId,
    required this.email,
    required this.retryAfter,
  });

  final String loginId;
  final String email;
  final Duration retryAfter;

  @override
  State<LoginOtpScreen> createState() => _LoginOtpScreenState();
}

class _LoginOtpScreenState extends State<LoginOtpScreen> {
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _stopwatch = Stopwatch()..start();
  Duration _resendAt = Duration.zero;
  Timer? _timer;
  bool _busy = false;
  bool _expired = false;
  String? _statusMessage;
  bool _hasError = false;

  int get _secondsLeft =>
      ((_resendAt - _stopwatch.elapsed).inMicroseconds /
              Duration.microsecondsPerSecond)
          .ceil()
          .clamp(0, 86400);

  @override
  void initState() {
    super.initState();
    _startCooldown(widget.retryAfter);
  }

  void _startCooldown(Duration delay) {
    _timer?.cancel();
    _resendAt = _stopwatch.elapsed + delay;
    if (delay <= Duration.zero) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft == 0) timer.cancel();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool resend}) async {
    if (_busy || _expired) return;
    if (resend ? _secondsLeft > 0 : !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _busy = true;
      _statusMessage = null;
      _hasError = false;
    });

    try {
      if (resend) {
        final response = await AuthService.resendLoginOtp(
          loginId: widget.loginId,
        );
        if (!mounted) return;
        final retrySeconds = response['retry_after'] is num
            ? (response['retry_after'] as num).toInt()
            : 60;
        _startCooldown(Duration(seconds: retrySeconds.clamp(0, 86400)));
        _formKey.currentState?.reset();
        _codeController.clear();
        setState(() {
          _statusMessage = 'Kode baru sudah dikirim.';
          _hasError = false;
        });
      } else {
        final result = await AuthService.verifyLoginOtp(
          loginId: widget.loginId,
          code: _codeController.text.trim(),
        );
        if (!mounted) return;
        Navigator.of(context).pop(result);
      }
    } catch (error) {
      if (!mounted) return;
      if (error is ApiResponseException) {
        _expired = error.statusCode == 410 || error.statusCode == 403;
        if (resend && error.retryAfter != null) {
          _startCooldown(Duration(seconds: error.retryAfter!.clamp(0, 86400)));
        }
      }
      setState(() {
        _statusMessage = error
            .toString()
            .replaceFirst('ApiResponseException: ', '')
            .replaceFirst('Exception: ', '');
        _hasError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wait = _secondsLeft;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Verifikasi Login',
          style: TextStyle(
            color: LoginEffectCfg.ink,
            fontWeight: FontWeight.w800,
          ),
        ),
        iconTheme: const IconThemeData(color: LoginEffectCfg.ink),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFD6E0F7)),
                  boxShadow: [
                    BoxShadow(
                      color: LoginEffectCfg.ink.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.mark_email_read_outlined,
                        size: 52,
                        color: LoginEffectCfg.accent,
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Masukkan Kode OTP',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: LoginEffectCfg.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Kami telah mengirimkan kode verifikasi 6 digit ke ${widget.email}.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: LoginEffectCfg.sub,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_statusMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _hasError
                                ? const Color(0xFFFEF2F2)
                                : const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _hasError
                                  ? const Color(0xFFFECACA)
                                  : const Color(0xFFA7F3D0),
                            ),
                          ),
                          child: Text(
                            _statusMessage!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _hasError
                                  ? const Color(0xFFB91C1C)
                                  : const Color(0xFF047857),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 6,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(6),
                        ],
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                          color: LoginEffectCfg.ink,
                        ),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: '000000',
                          hintStyle: TextStyle(
                            color: LoginEffectCfg.sub.withValues(alpha: 0.35),
                            letterSpacing: 8,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFF),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFD6E0F7),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: Color(0xFFD6E0F7),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: LoginEffectCfg.accent,
                              width: 1.8,
                            ),
                          ),
                        ),
                        validator: (value) {
                          final v = value?.trim() ?? '';
                          if (v.isEmpty) return 'Masukkan kode OTP.';
                          if (v.length != 6) {
                            return 'Kode OTP harus terdiri dari 6 digit.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton(
                        onPressed:
                            (_busy || _expired) ? null : () => _submit(resend: false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: LoginEffectCfg.accent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Verifikasi & Masuk',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: (_busy || _expired || wait > 0)
                            ? null
                            : () => _submit(resend: true),
                        child: Text(
                          wait > 0
                              ? 'Kirim ulang kode dalam ${wait}d'
                              : 'Kirim ulang kode',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => Navigator.of(context).pop(null),
                        child: const Text(
                          'Kembali ke halaman login',
                          style: TextStyle(color: LoginEffectCfg.sub),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
