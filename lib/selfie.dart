import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'main.dart';

/// Bugungi selfi olinganmi.
final selfieDone = ValueNotifier<bool>(false);

/// Kunlik selfi. Rasm faqat shu telefonda qoladi; yuz avtomatik
/// solishtirilmaydi.
class DailySelfie extends StatefulWidget {
  const DailySelfie({super.key});

  @override
  State<DailySelfie> createState() => _DailySelfieState();
}

class _DailySelfieState extends State<DailySelfie> {
  bool _done = false;

  String get _today => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final done = prefs.getString('selfie_day') == _today;
    selfieDone.value = done;
    if (mounted) setState(() => _done = done);
  }

  Future<void> _take() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 800,
        imageQuality: 70,
      );
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      // Bitta fayl: eski selfi ustiga yoziladi.
      await File(picked.path).copy('${dir.path}/selfi.jpg');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('selfie_day', _today);
      selfieDone.value = true;
      if (mounted) setState(() => _done = true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Kamera ochilmadi. Qayta urinib ko‘ring.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: _done ? const Color(0xFFE3F6E3) : yellow,
          borderRadius: BorderRadius.circular(20)),
      child: _done
          ? const Text('✅ Ish boshlandi. Bugungi selfi olindi.',
              style: TextStyle(fontWeight: FontWeight.w800, color: ink))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Ishni boshlash uchun selfi oling',
                    style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: ink)),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: _take,
                  style: FilledButton.styleFrom(
                      backgroundColor: ink, foregroundColor: Colors.white),
                  icon: const Icon(Icons.camera_front),
                  label: const Text('Selfi olish'),
                ),
              ],
            ),
    );
  }
}
