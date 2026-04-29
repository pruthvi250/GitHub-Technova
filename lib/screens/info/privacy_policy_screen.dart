import 'package:flutter/material.dart';

const _kBg = Color(0xFFF0F6FF);
const _kCard = Color(0xFFFFFFFF);
const _kBlueDeep = Color(0xFF2563C8);
const _kBlueFaint = Color(0xFFE8F2FF);
const _kBluePastel = Color(0xFF9FC3F8);
const _kText = Color(0xFF1A2340);
const _kSubtext = Color(0xFF6B80AA);

const _kShadow = BoxShadow(
  color: Color(0x26000000),
  blurRadius: 12,
  spreadRadius: 1,
  offset: Offset(0, 4),
);

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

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
          'Privacy Policy',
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
          // Header card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2563C8), Color(0xFF4E90E8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [_kShadow],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_rounded, color: Colors.white, size: 36),
                const SizedBox(height: 12),
                const Text(
                  'Your Privacy Matters',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Last updated: April 2026',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _Section(
            icon: Icons.info_outline_rounded,
            title: '1. Introduction',
            body:
                'SympLY ("we", "our", or "us") is an AI-powered health triage application. '
                'This Privacy Policy explains how we collect, use, and protect your personal '
                'information when you use our app. By using SympLY, you agree to the practices '
                'described in this policy.',
          ),

          _Section(
            icon: Icons.data_usage_rounded,
            title: '2. Information We Collect',
            body:
                '• Personal details you provide: name, age, gender, blood group, height.\n'
                '• Health information: symptoms, medical history, allergies, assessment results.\n'
                '• Emergency contact number (WhatsApp) for SOS functionality.\n'
                '• Profile photo (stored securely in Firebase Storage).\n'
                '• Device location — only when you trigger the Emergency SOS feature.\n'
                '• Authentication data: email address and encrypted password via Firebase Auth.',
          ),

          _Section(
            icon: Icons.medical_services_outlined,
            title: '3. How We Use Your Information',
            body:
                '• To provide personalised AI health assessments and symptom analysis.\n'
                '• To display your health history and trends on the Health Dashboard.\n'
                '• To send your live location to your emergency contact during an SOS event.\n'
                '• To send daily health reminder notifications (only if enabled by you).\n'
                '• To improve the accuracy and relevance of our AI models.',
          ),

          _Section(
            icon: Icons.storage_rounded,
            title: '4. Data Storage & Security',
            body:
                'Your data is stored securely using Google Firebase (Firestore & Storage), '
                'which is protected by industry-standard encryption at rest and in transit. '
                'Assessment data is also cached locally on your device for offline access. '
                'We do not sell, rent, or share your personal data with third parties for '
                'marketing purposes.',
          ),

          _Section(
            icon: Icons.share_rounded,
            title: '5. Data Sharing',
            body:
                'We do not share your personal health data with any third party except:\n'
                '• Google Firebase — for secure cloud storage and authentication.\n'
                '• Google Gemini AI — anonymised symptom text for AI analysis only.\n'
                '• WhatsApp — your location and name are shared only when you press SOS.\n\n'
                'No data is shared with advertisers, insurers, or employers.',
          ),

          _Section(
            icon: Icons.location_on_outlined,
            title: '6. Location Data',
            body:
                'SympLY requests location permission only when you activate the Emergency SOS '
                'feature. Your location is never tracked in the background. The location is '
                'used solely to generate a Google Maps link sent to your emergency contact '
                'via WhatsApp.',
          ),

          _Section(
            icon: Icons.child_care_rounded,
            title: '7. Children\'s Privacy',
            body:
                'SympLY is not intended for children under the age of 13. We do not knowingly '
                'collect personal information from children. If you believe a child has provided '
                'us with personal data, please contact us immediately.',
          ),

          _Section(
            icon: Icons.edit_outlined,
            title: '8. Your Rights',
            body:
                'You have the right to:\n'
                '• Access and review all personal data stored in your profile.\n'
                '• Edit or delete your profile information at any time.\n'
                '• Delete your account and all associated data by contacting us.\n'
                '• Opt out of notifications at any time via Profile → Settings.',
          ),

          _Section(
            icon: Icons.warning_amber_rounded,
            title: '9. Medical Disclaimer',
            body:
                'SympLY is for informational purposes only and does not constitute medical '
                'advice, diagnosis, or treatment. Always consult a qualified healthcare '
                'professional for medical concerns. Do not use SympLY as a substitute for '
                'professional medical advice in an emergency — call your local emergency '
                'services immediately.',
          ),

          _Section(
            icon: Icons.update_rounded,
            title: '10. Changes to This Policy',
            body:
                'We may update this Privacy Policy from time to time. We will notify you of '
                'significant changes via an in-app notification. Continued use of SympLY after '
                'changes constitutes your acceptance of the updated policy.',
          ),

          _Section(
            icon: Icons.mail_outline_rounded,
            title: '11. Contact Us',
            body:
                'If you have any questions about this Privacy Policy or your data, '
                'please contact us at:\n\n'
                '📧  support@symply.health\n'
                '🌐  www.symply.health',
          ),

          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _kBlueFaint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kBluePastel, width: 1.2),
            ),
            child: const Row(
              children: [
                Icon(Icons.verified_rounded, color: _kBlueDeep, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'SympLY is committed to protecting your privacy and keeping your health data safe.',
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

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const _Section({required this.icon, required this.title, required this.body});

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
                  color: _kBlueFaint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _kBlueDeep, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _kText,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            body,
            style: const TextStyle(color: _kSubtext, fontSize: 14, height: 1.6),
          ),
        ],
      ),
    );
  }
}
