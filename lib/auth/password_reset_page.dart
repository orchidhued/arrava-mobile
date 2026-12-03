import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/network/api_client.dart';
import '../services/password_reset_service.dart';
import '../shared/widgets/arrava_logo.dart';
import 'login.dart' show LoginEffectCfg;

enum _Step { email, otp, password }

class PasswordResetPage extends StatefulWidget {
  const PasswordResetPage({super.key, required this.initialEmail});

  final String initialEmail;

  @override
  State<PasswordResetPage> createState() => _PasswordResetPageState();
}

class _PasswordResetPageState extends State<PasswordResetPage> {
  static final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(
    text: _emailPattern.hasMatch(widget.initialEmail)
        ? widget.initialEmail
        : '',
  );
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  _Step _step = _Step.email;
  String _requestId = '';
  String _resetToken = '';
  String? _error;
  String? _notice;
  bool _busy = false;
  DateTime? _resendAt;
  DateTime? _expiresAt;
  Timer? _ticker;

  int get _wait {
    final remaining = _resendAt?.difference(DateTime.now()).inMilliseconds ?? 0;
    return remaining > 0 ? (remaining + 999) ~/ 1000 : 0;
  }

  bool get _expired => _expiresAt?.isAfter(DateTime.now()) == false;

  @override
  void dispose() {
    _ticker?.cancel();
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _clearRequest() {
    _step = _Step.email;
    _requestId = '';
    _resetToken = '';
    _code.clear();
    _password.clear();
    _confirmation.clear();
    _ticker?.cancel();
    _resendAt = null;
    _expiresAt = null;
    _notice = null;
    _error = null;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      await action();
    } on ApiResponseException catch (error) {
      if (!mounted) return;
      setState(() {
        if (error.statusCode == 410) _clearRequest();
        if (_step == _Step.otp && (error.retryAfter ?? 0) > 0) {
          _resendAt = DateTime.now().add(Duration(seconds: error.retryAfter!));
        }
        _error = switch (error.statusCode) {
          429 => 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
          >= 500 => 'Server sedang bermasalah. Coba lagi nanti.',
          _ => error.message,
        };
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal menghubungi server. Silakan coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _send({bool resend = false}) async {
    if (resend && _wait > 0) return;
    await _run(() async {
      final response = resend
          ? await PasswordResetService.resend(_requestId)
          : await PasswordResetService.send(_email.text.trim());
      final id = response['request_id'];
      if (id is! String || id.isEmpty) throw const FormatException();
      if (!mounted) return;
      setState(() {
        _requestId = id;
        _code.clear();
        _step = _Step.otp;
        final now = DateTime.now();
        _resendAt = now.add(
          Duration(seconds: (response['retry_after'] as int?) ?? 60),
        );
        _expiresAt = now.add(
          Duration(seconds: (response['expires_in'] as int?) ?? 300),
        );
        if (resend) _notice = 'Kode baru sudah dikirim. Gunakan kode terbaru.';
      });
      _ticker ??= Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() {}),
      );
    });
  }

  Future<void> _submit() async {
    if (_busy || !(_form.currentState?.validate() ?? false)) return;
    switch (_step) {
      case _Step.email:
        await _send();
      case _Step.otp:
        if (_expired) return;
        await _run(() async {
          final token = await PasswordResetService.verify(
            _requestId,
            _code.text,
          );
          if (!mounted) return;
          setState(() {
            _resetToken = token;
            _step = _Step.password;
            _ticker?.cancel();
          });
        });
      case _Step.password:
        await _run(() async {
          await PasswordResetService.update(
            _requestId,
            _resetToken,
            _password.text,
            _confirmation.text,
          );
          if (mounted) Navigator.pop(context, _email.text.trim());
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (_step) {
      _Step.email => 'Lupa kata sandi?',
      _Step.otp => 'Verifikasi OTP',
      _Step.password => 'Buat kata sandi baru',
    };
    final action = switch (_step) {
      _Step.email => 'Kirim kode OTP',
      _Step.otp => 'Verifikasi kode',
      _Step.password => 'Simpan kata sandi',
    };
    const expiredMessage = 'Kode OTP kedaluwarsa. Minta kode baru.';
    final errors = {
      if (_step == _Step.otp && _expired) expiredMessage,
      if (_error case final message?) message,
    };
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        backgroundColor: LoginEffectCfg.stage,
        appBar: AppBar(
          backgroundColor: LoginEffectCfg.stage,
          foregroundColor: LoginEffectCfg.ink,
          title: Text(title),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Card(
                  color: LoginEffectCfg.cardBg,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Center(child: ArravaLogo(size: 44)),
                          const SizedBox(height: 20),
                          ..._fields(),
                          if (errors.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  errors.join('\n'),
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                ),
                              ),
                            ),
                          if (_notice != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Semantics(
                                liveRegion: true,
                                child: Text(_notice!),
                              ),
                            ),
                          const SizedBox(height: 16),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: LoginEffectCfg.accent,
                            ),
                            onPressed: _busy || (_step == _Step.otp && _expired)
                                ? null
                                : _submit,
                            child: Text(action),
                          ),
                          if (_step == _Step.otp) ...[
                            TextButton(
                              onPressed: _busy || _wait > 0
                                  ? null
                                  : () => _send(resend: true),
                              child: Text(
                                _wait > 0
                                    ? 'Kirim ulang dalam $_wait detik'
                                    : 'Kirim ulang kode',
                              ),
                            ),
                            TextButton(
                              onPressed: _busy
                                  ? null
                                  : () => setState(_clearRequest),
                              child: const Text('Ganti email'),
                            ),
                          ],
                          if (_busy)
                            const LinearProgressIndicator(
                              semanticsLabel: 'Memproses permintaan',
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _fields() => switch (_step) {
    _Step.email => [
      const Text('Masukkan email akun Arrava untuk menerima kode OTP.'),
      const SizedBox(height: 12),
      TextFormField(
        key: const ValueKey('reset-email'),
        controller: _email,
        enabled: !_busy,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        decoration: const InputDecoration(labelText: 'Email'),
        validator: (value) => _emailPattern.hasMatch(value?.trim() ?? '')
            ? null
            : 'Masukkan alamat email yang valid.',
        onFieldSubmitted: (_) => _submit(),
      ),
    ],
    _Step.otp => [
      Text(
        'Masukkan kode 6 digit yang dikirim ke ${_email.text.trim()}. Kode berlaku 5 menit.',
      ),
      const SizedBox(height: 12),
      TextFormField(
        key: const ValueKey('reset-code'),
        controller: _code,
        enabled: !_busy && !_expired,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        decoration: const InputDecoration(labelText: 'Kode OTP'),
        validator: (value) =>
            value?.length == 6 ? null : 'Masukkan kode OTP 6 digit.',
        onFieldSubmitted: (_) => _submit(),
      ),
    ],
    _Step.password => [
      TextFormField(
        key: const ValueKey('reset-password'),
        controller: _password,
        enabled: !_busy,
        obscureText: true,
        autofillHints: const [AutofillHints.newPassword],
        decoration: const InputDecoration(labelText: 'Kata sandi baru'),
        validator: (value) => (value?.runes.length ?? 0) < 8
            ? 'Kata sandi minimal 8 karakter.'
            : null,
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _confirmation,
        enabled: !_busy,
        obscureText: true,
        decoration: const InputDecoration(labelText: 'Konfirmasi kata sandi'),
        validator: (value) => value == _password.text
            ? null
            : 'Konfirmasi kata sandi tidak cocok.',
        onFieldSubmitted: (_) => _submit(),
      ),
    ],
  };
}
