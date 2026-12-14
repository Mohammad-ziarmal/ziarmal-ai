// اکونټ — هر محصل باید اکونټ جوړ کړي.
// Supabase Auth (هماغه پروجیکټ لکه کتابتون). انټرنیټ لازم دی.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme.dart';
import '../widgets.dart';

class WelcomeCard extends StatelessWidget {
  const WelcomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF16365E), Color(0xFF0A1A2F)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        border:
            Border.all(color: AppColors.gold.withOpacity(0.6), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withOpacity(0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset('assets/images/app-logo.png',
                  width: 84, height: 84),
            ),
          ),
          const SizedBox(height: 14),
          const Text('زیارمل AI',
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textWhite)),
          const SizedBox(height: 4),
          const Text('جوړونکی: محمد زیارمل',
              style: TextStyle(
                  fontSize: 14,
                  color: AppColors.gold,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text(
            'د هلمند پوهنتون محصلینو لپاره AI مرستندوی\nلومړی اکونټ جوړ کړه، بیا پوښتنه وکړه',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 15, color: AppColors.textMuted, height: 1.7),
          ),
        ],
      ),
    );
  }
}

class AuthScreen extends StatefulWidget {
  final VoidCallback onSignedIn;
  const AuthScreen({super.key, required this.onSignedIn});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _register = true;
  bool _busy = false;
  bool _showPassword = false;
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _faculty = TextEditingController();
  final _department = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _faculty.dispose();
    _department.dispose();
    super.dispose();
  }

  Future<bool> _online() async {
    try {
      final r = await InternetAddress.lookup('supabase.co')
          .timeout(const Duration(seconds: 5));
      return r.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _switchMode(bool register) {
    FocusScope.of(context).unfocus();
    setState(() {
      _register = register;
      _busy = false;
    });
  }

  Future<void> _showDialog(String message) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(message,
            style: const TextStyle(fontSize: 17, height: 1.7)),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('سمه ده'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_busy) return;
    final email = _email.text.trim();
    final password = _password.text;
    if (_register && _name.text.trim().isEmpty) {
      await _showDialog('نوم ولیکه');
      return;
    }
    if (!email.contains('@')) {
      await _showDialog('سم ایمیل ولیکه');
      return;
    }
    if (password.length < 6) {
      await _showDialog('پاسورډ لږ تر لږه ۶ توري وي');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      if (!await _online()) {
        await _showDialog('انټرنیټ نشته — انټرنیټ چالان کړه');
        return;
      }
      final auth = Supabase.instance.client.auth;
      if (_register) {
        final res = await auth
            .signUp(
              email: email,
              password: password,
              data: {
                'full_name': _name.text.trim(),
                'faculty': _faculty.text.trim(),
                'department': _department.text.trim(),
              },
            )
            .timeout(const Duration(seconds: 20));
        final user = res.user;
        // Supabase with email confirmation ON returns a fake user with
        // EMPTY identities when the email already exists — that was
        // Mohammad's case (his admin email). Detect it explicitly.
        final identities = user?.identities;
        if (user != null &&
            res.session == null &&
            (identities == null || identities.isEmpty)) {
          if (mounted) {
            setState(() => _register = false);
            await _showDialog('دا ایمیل مخکي شته — ننوځه ووهه');
          }
          return;
        }
        if (user != null && res.session != null) {
          try {
            await Supabase.instance.client
                .from('ai_students')
                .upsert({
                  'id': user.id,
                  'full_name': _name.text.trim(),
                  'email': email,
                  'faculty': _faculty.text.trim(),
                  'department': _department.text.trim(),
                })
                .timeout(const Duration(seconds: 10));
          } catch (_) {
            // Profile table may not exist yet; metadata already saved.
          }
        }
        if (res.session == null) {
          if (mounted) {
            setState(() => _register = false);
            await _showDialog(
                'ایمیل ته دي لینک ولیږل سو، هغه خلاص کړه بیا ننوځه');
          }
          return;
        }
      } else {
        await auth
            .signInWithPassword(email: email, password: password)
            .timeout(const Duration(seconds: 20));
      }
      if (mounted) widget.onSignedIn();
    } on TimeoutException {
      await _showDialog('وخت ختم سو — انټرنیټ وګوره او بیا هڅه وکړه');
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('already registered') ||
          m.contains('already exists') ||
          m.contains('user already')) {
        if (mounted) setState(() => _register = false);
        await _showDialog('دا ایمیل مخکي شته — ننوځه ووهه');
      } else if (m.contains('invalid login') ||
          m.contains('invalid credentials')) {
        await _showDialog('ایمیل یا پاسورډ غلط دی');
      } else if (m.contains('email not confirmed') ||
          m.contains('not confirmed')) {
        await _showDialog(
            'ایمیل ته دي لینک ولیږل سو، هغه خلاص کړه بیا ننوځه');
      } else if (m.contains('password')) {
        await _showDialog('پاسورډ سم نه دی — بل پاسورډ واچوه');
      } else {
        await _showDialog('ستونزه راغله — بیا هڅه وکړه');
      }
    } catch (_) {
      await _showDialog('انټرنیټ نشته — انټرنیټ چالان کړه');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, IconData icon,
      {bool obscure = false, TextInputType? type, bool ltr = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: obscure && !_showPassword,
        keyboardType: type,
        textDirection: ltr ? TextDirection.ltr : null,
        textAlign: ltr ? TextAlign.left : TextAlign.start,
        style: const TextStyle(color: AppColors.textWhite, fontSize: 16),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppColors.gold),
          suffixIcon: obscure
              ? IconButton(
                  icon: Icon(
                      _showPassword
                          ? Icons.visibility_off
                          : Icons.visibility,
                      color: AppColors.gold),
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                )
              : null,
        ),
      ),
    );
  }

  Widget _modeTab(String label, bool register) {
    final selected = _register == register;
    return Material(
      color: selected ? AppColors.gold : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _switchMode(register),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected ? AppColors.gold : AppColors.gold,
                width: 1.4),
          ),
          child: Text(label,
              style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: selected ? AppColors.onGold : AppColors.gold)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 48),
          children: [
            const WelcomeCard(),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Expanded(child: _modeTab('اکونټ جوړ کړه', true)),
                  const SizedBox(width: 8),
                  Expanded(child: _modeTab('ننوځه', false)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    if (_register) ...[
                      _field(_name, 'بشپړ نوم', Icons.person),
                      _field(_faculty, 'پوهنځی (اختیاري)', Icons.school),
                      _field(_department, 'څانګه (اختیاري)', Icons.book),
                    ],
                    _field(_email, 'ایمیل', Icons.email,
                        type: TextInputType.emailAddress, ltr: true),
                    _field(_password, 'پاسورډ', Icons.lock,
                        obscure: true, ltr: true),
                    const SizedBox(height: 6),
                    GoldButton(
                      label: _busy
                          ? 'لږ صبر وکړه...'
                          : (_register ? 'اکونټ جوړ کړه' : 'ننوځه'),
                      icon: _register ? Icons.person_add : Icons.login,
                      onPressed: _busy ? null : _submit,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'ځواب له کتاب او استاد سره وګوره',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
