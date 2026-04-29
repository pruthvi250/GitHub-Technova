import 'package:flutter/material.dart';

const _kBg = Color(0xFFF0F6FF);
const _kCard = Color(0xFFFFFFFF);
const _kBlueDeep = Color(0xFF2563C8);
const _kBlue = Color(0xFF4E90E8);
const _kBlueFaint = Color(0xFFE8F2FF);
const _kBluePastel = Color(0xFF9FC3F8);
const _kGreen = Color(0xFF3DC47E);
const _kGreenFaint = Color(0xFFDFF5E8);
const _kText = Color(0xFF1A2340);
const _kSubtext = Color(0xFF6B80AA);

const _kShadow = BoxShadow(
  color: Color(0x26000000),
  blurRadius: 12,
  spreadRadius: 1,
  offset: Offset(0, 4),
);

class AboutAppScreen extends StatelessWidget {
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: _kText),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'About SympLY',
          style: TextStyle(
            color: _kBlueDeep,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
        children: [
          // App hero card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2563C8), Color(0xFF4E90E8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [_kShadow],
            ),
            child: Column(
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.health_and_safety_rounded,
                    color: Colors.white,
                    size: 44,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'SympLY',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'AI Health Triage',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 15,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Version 1.0.0',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // What is SympLY
          _InfoCard(
            icon: Icons.auto_awesome_rounded,
            iconColor: _kBlueDeep,
            iconBg: _kBlueFaint,
            title: 'What is SympLY?',
            body:
                'SympLY is an AI-powered health triage application designed to help you '
                'understand your symptoms, assess health risks, and make informed decisions '
                'about seeking medical care — all from your smartphone.\n\n'
                'Using Google Gemini AI, SympLY analyses your symptoms in real time and '
                'provides personalised guidance based on your health profile.',
          ),

          // Key Features
          _InfoCard(
            icon: Icons.star_rounded,
            iconColor: const Color(0xFFFFB830),
            iconBg: const Color(0xFFFFF9DB),
            title: 'Key Features',
            body: null,
            child: Column(
              children: [
                _FeatureTile(
                  icon: Icons.analytics_rounded,
                  color: _kBlueDeep,
                  label: 'AI Symptom Analysis',
                  desc: 'Gemini-powered triage with risk scoring',
                ),
                _FeatureTile(
                  icon: Icons.accessibility_new_rounded,
                  color: _kGreen,
                  label: 'Interactive Body Map',
                  desc: 'Tap body regions to identify symptoms',
                ),
                _FeatureTile(
                  icon: Icons.dashboard_rounded,
                  color: _kBlue,
                  label: 'Health Dashboard',
                  desc: 'Track trends, scores and risk history',
                ),
                _FeatureTile(
                  icon: Icons.sos_rounded,
                  color: const Color(0xFFD32F2F),
                  label: 'Emergency SOS',
                  desc: 'Send live location to emergency contact',
                ),
                _FeatureTile(
                  icon: Icons.group_rounded,
                  color: const Color(0xFFFF7B6B),
                  label: 'Family Assessment',
                  desc: 'Assess symptoms for family members',
                ),
                _FeatureTile(
                  icon: Icons.mic_rounded,
                  color: const Color(0xFF9C27B0),
                  label: 'Voice Input',
                  desc: 'Describe symptoms by speaking',
                ),
              ],
            ),
          ),

          // Technology
          _InfoCard(
            icon: Icons.memory_rounded,
            iconColor: const Color(0xFF9C27B0),
            iconBg: const Color(0xFFF3E5F5),
            title: 'Technology',
            body:
                '• AI Engine: Google Gemini 2.5 Flash\n'
                '• Backend: Firebase (Auth, Firestore, Storage)\n'
                '• Framework: Flutter (Dart)\n'
                '• State Management: Riverpod\n'
                '• Local Storage: Hive\n'
                '• Notifications: Flutter Local Notifications\n'
                '• Location: Geolocator',
          ),

          // Medical Disclaimer
          _InfoCard(
            icon: Icons.warning_amber_rounded,
            iconColor: const Color(0xFFFF7B6B),
            iconBg: const Color(0xFFFFE4E4),
            title: 'Medical Disclaimer',
            body:
                'SympLY is for informational purposes only. It does not provide medical '
                'diagnoses or replace professional medical advice. Always consult a '
                'qualified healthcare professional for any health concerns.\n\n'
                'In case of a medical emergency, call your local emergency services immediately.',
          ),

          // Developer
          _InfoCard(
            icon: Icons.code_rounded,
            iconColor: _kGreen,
            iconBg: _kGreenFaint,
            title: 'Developer',
            body:
                'Built with ❤️ by the SympLY Team\n\n'
                '📧  support@symply.health\n'
                '🌐  www.symply.health\n\n'
                '© 2026 SympLY. All rights reserved.',
          ),

          // Acknowledgements
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _kBlueFaint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kBluePastel, width: 1.2),
            ),
            child: const Row(
              children: [
                Icon(Icons.favorite_rounded, color: _kBlueDeep, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Thank you for trusting SympLY with your health. Stay safe, stay healthy.',
                    style: TextStyle(
                      color: _kBlueDeep,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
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

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor, iconBg;
  final String title;
  final String? body;
  final Widget? child;

  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    this.body,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFB8D0F0), width: 1.2),
        boxShadow: const [_kShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  color: _kText,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (body != null)
            Text(
              body!,
              style: const TextStyle(
                color: _kSubtext,
                fontSize: 14,
                height: 1.6,
              ),
            ),
          if (child != null) child!,
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label, desc;
  const _FeatureTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _kText,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  desc,
                  style: const TextStyle(color: _kSubtext, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
