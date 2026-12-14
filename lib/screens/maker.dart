// د اپ جوړونکی — محمد زیارمل.
// عکس: د هلمند کتابتون اپ د جوړونکي پاڼې هماغه عکس
// (assets/images/creator-photo.jpg) — اصلي څېره نه ده بدله سوې.
// اړیکې د ټپ کولو وړ دي: ټیلیفون → ډایل، واټساپ → چټ، ایمیل → میل.
// خدمتونه په ښایسته ډیجیټل کارډونو کې دي — هر کارډ خپل رنګ او آیکون لري.

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';
import '../widgets.dart';

class MakerScreen extends StatelessWidget {
  const MakerScreen({super.key});

  Future<void> _open(BuildContext context, Uri uri) async {
    var ok = false;
    try {
      ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('دا لینک خلاص نه سو.'),
          backgroundColor: AppColors.card,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// یو خدمت کارډ: رنګین آیکون + نوم، ګردې کونجونه، لږ سیوری.
  Widget _serviceCard({
    required IconData icon,
    required String name,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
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
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.45),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: 30),
            ),
            const SizedBox(height: 12),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textWhite,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('د اپ جوړونکی'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ---- زیارمل AI: لوګو + نوم ----
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.gold, width: 3),
                    ),
                    child: ClipOval(
                      child: Image.asset('assets/images/app-logo.png',
                          width: 84, height: 84),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('زیارمل AI',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textWhite)),
                  const SizedBox(height: 4),
                  const Text('د هلمند پوهنتون محصلینو لپاره AI مرستندوی',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14, color: AppColors.textMuted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // ---- جوړونکی: عکس + نوم په ښایسته کارډ کې ----
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.gold, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withOpacity(0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/creator-photo.jpg',
                        width: 150,
                        height: 150,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'محمد زیارمل',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textWhite,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'د اپ جوړونکی',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: AppColors.gold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          // ---- اړیکې: طلایي ښکاره تڼۍ ----
          GoldButton(
            label: 'ټیلیفون: 0700979657',
            icon: Icons.phone,
            onPressed: () =>
                _open(context, Uri.parse('tel:0700979657')),
          ),
          const SizedBox(height: 12),
          GoldButton(
            label: 'واټساپ: 0700979657',
            icon: Icons.chat_bubble,
            onPressed: () => _open(
                context, Uri.parse('https://wa.me/93700979657')),
          ),
          const SizedBox(height: 12),
          GoldButton(
            label: 'ایمیل',
            icon: Icons.email,
            onPressed: () => _open(
                context,
                Uri.parse(
                    'mailto:ziarmalsahabmohammadullah@gmail.com')),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () => _open(
                context,
                Uri.parse(
                    'mailto:ziarmalsahabmohammadullah@gmail.com')),
            child: const Text(
              'ziarmalsahabmohammadullah@gmail.com',
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.gold,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 28),
          // ---- خدمتونه ----
          const Text(
            'ستاسو لپاره سافټویر جوړوم',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'که غواړي د خپل شرکت لپاره ډیجیټل سافټویر ولري، زه یي درته جوړوم:',
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textWhite,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.15,
            children: [
              _serviceCard(
                icon: Icons.store,
                name: 'د دوکان لپاره',
                color: const Color(0xFF43A047), // شنه
              ),
              _serviceCard(
                icon: Icons.local_pharmacy,
                name: 'د دواخاني لپاره',
                color: const Color(0xFF29B6F6), // آسماني
              ),
              _serviceCard(
                icon: Icons.school,
                name: 'د مکتب لپاره',
                color: const Color(0xFFFF9800), // نارنجي
              ),
              _serviceCard(
                icon: Icons.business,
                name: 'د سنټر لپاره',
                color: const Color(0xFFEC407A), // ګلابي
              ),
            ],
          ),
          const SizedBox(height: 14),
          _serviceCard(
            icon: Icons.auto_awesome,
            name: 'او هر بل کار لپاره',
            color: AppColors.gold, // طلایي
          ),
          const SizedBox(height: 20),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'آنلاین که آف‌لاین — فرق نه کوي.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
