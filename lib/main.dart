// زیارمل AI — د هلمند پوهنتون محصلینو لپاره AI مرستندوی.
// جوړونکی: محمد زیارمل. ډیزاین: تیاره نیلي + طلایي، پښتو RTL.
// د AI کیلي په اپ کي نشته — اپ د Supabase Edge Function
// «ziarmal-ai» ته پوښتنه لېږي او ځواب اخلي.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'theme.dart';
import 'widgets.dart';
import 'screens/maker.dart';
import 'screens/auth.dart';

const String _supabaseUrl = 'https://brjiwhxxifbgsbelqxqp.supabase.co';
// Publishable anon key, injected at build time from GitHub Secrets
// (same pattern as the library app) — never committed in code.
const String _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const int _dailyLimit = 13;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);
  }
  runApp(const ZiarmalAiApp());
}

bool get _signedIn =>
    _supabaseAnonKey.isNotEmpty &&
    Supabase.instance.client.auth.currentSession != null;

class ZiarmalAiApp extends StatelessWidget {
  const ZiarmalAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'زیارمل AI',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ps'),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ps'), Locale('en')],
      theme: AppTheme.dark,
      home: const SplashScreen(),
    );
  }
}

// ------------------------------------------------------------------ splash
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  'assets/images/app-logo.png',
                  width: 130,
                  height: 130,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'زیارمل AI',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textWhite,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'د هلمند پوهنتون محصلینو لپاره AI مرستندوی —\nپوښتنه وکړه، ځواب واخله',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: AppColors.textMuted),
              ),
              const SizedBox(height: 12),
              const Text(
                'جوړونکی: محمد زیارمل',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  color: AppColors.gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),
              GoldButton(
                label: 'پیل کول',
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                        builder: (_) =>
                            _signedIn ? const ChatScreen() : const _Gate()),
                  );
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'محمد زیارمل • زیارمل AI',
                style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 13,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              const Text(
                'نسخه \u20661.0.0\u2069',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Gate extends StatefulWidget {
  const _Gate();
  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  @override
  Widget build(BuildContext context) {
    if (_signedIn) return const ChatScreen();
    return AuthScreen(onSignedIn: () => setState(() {}));
  }
}

// ------------------------------------------------------------------ chat
class _Msg {
  final String text;
  final bool mine;
  const _Msg(this.text, this.mine);
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<_Msg> _messages = [];
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _waiting = false;
  int _usedToday = 0;

  static const List<String> _starters = [
    'د حجروي غشا جوړښت او وظیفي په لنډ ډول تشریح کړه.',
    'فوتوسنتېز څه شی دی او په کومو برخو کي ترسره کیږي؟',
    'هایبریدایزیشن څه شی دی؟ د sp3 مثال ورکړه.',
    'احساس او ادراک څه فرق لري؟',
  ];

  @override
  void initState() {
    super.initState();
    _loadCount();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  Future<void> _loadCount() async {
    final prefs = await SharedPreferences.getInstance();
    final date = prefs.getString('q_date');
    var count = prefs.getInt('q_count') ?? 0;
    if (date != _today) {
      count = 0;
      await prefs.setString('q_date', _today);
      await prefs.setInt('q_count', 0);
    }
    if (mounted) setState(() => _usedToday = count);
  }

  Future<void> _bumpCount() async {
    final prefs = await SharedPreferences.getInstance();
    _usedToday += 1;
    await prefs.setString('q_date', _today);
    await prefs.setInt('q_count', _usedToday);
    if (mounted) setState(() {});
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String raw) async {
    final question = raw.trim();
    if (question.isEmpty || _waiting) return;
    if (_usedToday >= _dailyLimit) {
      showMsg(context, 'د نن ورځي ۱۳ پوښتني دي ختمي سوي، سبا بیا راشه');
      return;
    }
    _input.clear();
    setState(() {
      _messages.add(_Msg(question, true));
      _waiting = true;
    });
    _scrollDown();

    String answer;
    try {
      final resp = await http
          .post(
            Uri.parse('$_supabaseUrl/functions/v1/ziarmal-ai'),
            headers: {
              'Content-Type': 'application/json',
              if (_supabaseAnonKey.isNotEmpty) ...{
                'Authorization':
                    'Bearer ${Supabase.instance.client.auth.currentSession?.accessToken ?? _supabaseAnonKey}',
                'apikey': _supabaseAnonKey,
              },
            },
            body: jsonEncode({'question': question}),
          )
          .timeout(const Duration(seconds: 60));
      dynamic data;
      try {
        data = jsonDecode(utf8.decode(resp.bodyBytes));
      } catch (_) {
        data = null;
      }
      if (resp.statusCode == 200 && data is Map && data['answer'] != null) {
        answer = data['answer'].toString();
        await _bumpCount();
        if (data['remaining'] is num) {
          _usedToday = _dailyLimit - (data['remaining'] as num).toInt();
        }
      } else if (data is Map && data['error'] == 'limit') {
        _usedToday = _dailyLimit;
        answer = 'د نن ورځي ۱۳ پوښتني دي ختمي سوي، سبا بیا راشه';
      } else if (resp.statusCode == 429 ||
          (data is Map && data['error'] == 'quota')) {
        answer = 'د نن ورځي حد ختم سو، سبا بیا راشه';
      } else if (resp.statusCode == 404 ||
          (data is Map && data['error'] == 'server_not_configured')) {
        answer = 'سرور لا تیار نه دی — لږ وروسته بیا هڅه وکړه.';
      } else if (resp.statusCode == 401) {
        answer = 'اکونټ دي ختم سوی دی — ووځه او بیا ننوځه.';
      } else {
        answer = 'ځواب رانه غی — لږ وروسته بیا هڅه وکړه.';
      }
    } on SocketException {
      answer = 'انټرنیټ نشته — انټرنیټ چالان کړه';
    } on TimeoutException {
      answer = 'ځواب ناوخته سو — بیا هڅه وکړه.';
    } catch (_) {
      answer = 'انټرنیټ نشته — انټرنیټ چالان کړه';
    }

    if (!mounted) return;
    setState(() {
      _waiting = false;
      _messages.add(_Msg(answer, false));
    });
    _scrollDown();
  }

  Widget _bubble(_Msg m) {
    final mine = m.mine;
    final bubble = Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      constraints:
          BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
      decoration: BoxDecoration(
        color: mine ? AppColors.gold : Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(18),
          topRight: const Radius.circular(18),
          bottomLeft: Radius.circular(mine ? 18 : 4),
          bottomRight: Radius.circular(mine ? 4 : 18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: SelectableText(
        m.text,
        style: TextStyle(
          fontSize: 16,
          height: 1.6,
          color: mine ? AppColors.onGold : const Color(0xFF122741),
          fontWeight: mine ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
    if (mine) {
      return Align(alignment: Alignment.centerRight, child: bubble);
    }
    // AI message: small MZ logo avatar + name «زیارمل AI»
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.gold, width: 2),
              ),
              child: ClipOval(
                child: Image.asset('assets/images/app-logo.png',
                    width: 34, height: 34),
              ),
            ),
            const SizedBox(height: 2),
            const Text('زیارمل AI',
                style: TextStyle(
                    color: AppColors.gold,
                    fontSize: 9,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(width: 8),
        Flexible(child: bubble),
      ],
    );
  }

  Widget _starterCard(String q, int i) {
    const colors = [
      Color(0xFF43A047),
      Color(0xFF29B6F6),
      Color(0xFFFF9800),
      Color(0xFFEC407A),
    ];
    const icons = [
      Icons.biotech,
      Icons.eco,
      Icons.science,
      Icons.psychology,
    ];
    final color = colors[i % colors.length];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _send(q),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.13),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withOpacity(0.55), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.45),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(icons[i % icons.length],
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(q,
                    style: const TextStyle(
                        fontSize: 15,
                        color: AppColors.textWhite,
                        height: 1.6)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset('assets/images/app-logo.png',
                  width: 36, height: 36),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('زیارمل AI',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text('د محصلینو مرستندوی',
                    style:
                        TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'چټ پاک کړه',
            onPressed: () {
              if (_messages.isEmpty) return;
              setState(() => _messages.clear());
              showMsg(context, 'چټ پاک سو');
            },
          ),
          IconButton(
            icon: const Icon(Icons.person),
            tooltip: 'د اپ جوړونکی',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MakerScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'وتل',
            onPressed: () async {
              final ok = await confirmDialog(
                  context, 'وتل', 'له اکونټه ووځي؟');
              if (!ok) return;
              try {
                await Supabase.instance.client.auth.signOut();
              } catch (_) {}
              if (context.mounted) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const _Gate()),
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const SizedBox(height: 12),
                      // ---- Welcome card: logo + name ----
                      Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 24, horizontal: 18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF16365E), Color(0xFF0A1A2F)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                              color: AppColors.gold.withOpacity(0.6),
                              width: 1.4),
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
                                border: Border.all(
                                    color: AppColors.gold, width: 3),
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        AppColors.gold.withOpacity(0.4),
                                    blurRadius: 16,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: ClipOval(
                                child: Image.asset(
                                    'assets/images/app-logo.png',
                                    width: 92,
                                    height: 92),
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text('زیارمل AI',
                                style: TextStyle(
                                    fontSize: 26,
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
                              'سلام! زه زیارمل AI یم — د هلمند پوهنتون د محصلینو مرستندوی.\nد خپل مضمون پوښتنه ولیکه:',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 15,
                                  color: AppColors.textMuted,
                                  height: 1.7),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      for (var i = 0; i < _starters.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _starterCard(_starters[i], i),
                        ),
                    ],
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length + (_waiting ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i == _messages.length) {
                        return const Align(
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 10),
                            child: Text('ځواب لیکي...',
                                style: TextStyle(
                                    color: AppColors.gold,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold)),
                          ),
                        );
                      }
                      return _bubble(_messages[i]);
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    style: const TextStyle(
                        color: AppColors.textWhite, fontSize: 16),
                    decoration: const InputDecoration(
                      hintText: 'پوښتنه ولیکه...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FloatingActionButton(
                  onPressed: _waiting ? null : () => _send(_input.text),
                  child: const Icon(Icons.send),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: Text(
              'ځواب له کتاب او استاد سره وګوره • نن ${_dailyLimit - _usedToday} پوښتني پاته دي',
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
