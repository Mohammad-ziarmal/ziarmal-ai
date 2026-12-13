// اکونټ — هر محصل باید اکونټ جوړ کړي.
// Supabase Auth (هماغه پروجیکټ لکه کتابتون). انټرنیټ لازم دی.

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
      padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 18),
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
                  width: 100, height: 100),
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

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (_register && _name.text.trim().isEmpty) {
      showMsg(context, 'نوم ولیکه');
      return;
    }
    if (!email.contains('@')) {
      showMsg(context, 'سم ایمیل ولیکه');
      return;
    }
    if (password.length < 6) {
      showMsg(context, 'پاسورډ لږ تر لږه ۶ توري وي');
      return;
    }
    if (!await _online()) {
      if (mounted) showMsg(context, 'انټرنیټ نشته — انټرنیټ چالان کړه');
      return;
    }
    setState(() => _busy = true);
    try {
      final auth = Supabase.instance.client.auth;
      if (_register) {
        final res = await auth.signUp(
          email: email,
          password: password,
          data: {
            'full_name': _name.text.trim(),
            'faculty': _faculty.text.trim(),
            'department': _department.text.trim(),
          },
        );
        final user = res.user;
        if (user != null) {
          try {
            await Supabase.instance.client.from('ai_students').upsert({
              'id': user.id,
              'full_name': _name.text.trim(),
              'email': email,
              'faculty': _faculty.text.trim(),
              'department': _department.text.trim(),
            });
          } catch (_) {
            // Profile table may not exist yet; metadata already saved.
          }
        }
        if (res.session == null) {
          // Email confirmation is on: account made, must confirm/sign in.
          if (mounted) {
            showMsg(context,
                'اکونټ جوړ سو — ایمیل دي وګوره، بیا «ننوځه» ووهه');
            setState(() => _register = false);
          }
          return;
        }
      } else {
        await auth.signInWithPassword(email: email, password: password);
      }
      if (mounted) widget.onSignedIn();
    } on AuthException catch (e) {
      if (mounted) {
        final m = e.message.toLowerCase();
        showMsg(
            context,
            m.contains('already registered') || m.contains('already exists')
                ? 'دا ایمیل مخکي ثبت دی — «ننوځه» ووهه'
                : m.contains('invalid login')
                    ? 'ایمیل یا پاسورډ غلط دی'
                    : 'ستونزه راغله — بیا هڅه وکړه');
      }
    } catch (_) {
      if (mounted) showMsg(context, 'انټرنیټ نشته — انټرنیټ چالان کړه');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(TextEditingController c, String label, IconData icon,
      {bool obscure = false, TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: obscure,
        keyboardType: type,
        style: const TextStyle(color: AppColors.textWhite, fontSize: 16),
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppColors.gold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const WelcomeCard(),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _register
                      ? GoldButton(
                          label: 'اکونټ جوړ کړه',
                          onPressed: () => setState(() => _register = true))
                      : OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.gold,
                            side: const BorderSide(color: AppColors.gold),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => setState(() => _register = true),
                          child: const Text('اکونټ جوړ کړه'),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: !_register
                      ? GoldButton(
                          label: 'ننوځه',
                          onPressed: () => setState(() => _register = false))
                      : OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.gold,
                            side: const BorderSide(color: AppColors.gold),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: () => setState(() => _register = false),
                          child: const Text('ننوځه'),
                        ),
                ),
              ],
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
                        type: TextInputType.emailAddress),
                    _field(_password, 'پاسورډ', Icons.lock, obscure: true),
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
