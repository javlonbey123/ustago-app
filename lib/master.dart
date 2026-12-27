import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'main.dart';
import 'profile.dart';
import 'register.dart';
import 'selfie.dart';

/// Usta rejimining bosh sahifasi. Reyting, daromad, balans va sharhlar
/// server ulanguncha bo'sh: telefonda o'ylab topilgan raqam ko'rsatilmaydi.
class MasterHome extends StatefulWidget {
  const MasterHome({super.key, required this.name});

  final String name;

  @override
  State<MasterHome> createState() => _MasterHomeState();
}

class _MasterHomeState extends State<MasterHome> {
  static const _maxPhotos = 6;

  bool _onDuty = false;
  List<String> _photos = [];

  String get _today => DateTime.now().toIso8601String().substring(0, 10);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _onDuty = prefs.getString('duty_day') == _today;
      _photos = prefs.getStringList('work_photos') ?? [];
    });
  }

  Future<void> _setDuty(bool value) async {
    setState(() => _onDuty = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('duty_day', value ? _today : '');
  }

  Future<void> _savePhotos(List<String> photos) async {
    setState(() => _photos = photos);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('work_photos', photos);
  }

  Future<void> _addPhoto() async {
    try {
      final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 1200, imageQuality: 80);
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final path =
          '${dir.path}/ish_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(picked.path).copy(path);
      if (mounted) await _savePhotos([..._photos, path]);
    } catch (_) {
      _say('Rasmni olib bo‘lmadi. Qayta urinib ko‘ring.');
    }
  }

  Future<void> _removePhoto(String path) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rasm o‘chirilsinmi?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Yo‘q', style: TextStyle(color: ink))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child:
                  const Text('O‘chirish', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (yes == true && mounted) {
      await _savePhotos(_photos.where((p) => p != path).toList());
    }
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  void _edit() => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const RegisterScreen(asMaster: true)));

  Widget _card(Widget child, {Color color = Colors.white}) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(16)),
        child: child,
      );

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(value,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
            Text(label,
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      );

  Widget _line(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );

  Widget _income() {
    const days = ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'];
    final now = DateTime.now().weekday;
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Bugungi daromad',
              style: TextStyle(color: Colors.white70)),
          const Text('0 so‘m',
              style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: Colors.white)),
          const SizedBox(height: 14),
          // Oxirgi 7 kun, o'ngdagi ustun - bugun.
          Row(
            children: [
              for (var i = 6; i >= 0; i--)
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        color: i == 0 ? yellow : Colors.white24,
                      ),
                      const SizedBox(height: 6),
                      Text(days[(now - 1 - i) % 7],
                          style: const TextStyle(
                              fontSize: 11, color: Colors.white70)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      color: ink,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = profile.value;
    final photo = photoOf(p?.photo);
    return ColoredBox(
      color: grey,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _card(Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: ink,
                backgroundImage: photo,
                child:
                    photo == null ? const Icon(Icons.person, color: yellow) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.name,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: ink)),
                    Text(
                        '${p?.service ?? ''} · ${p?.district ?? ''} · '
                        '${p?.experience ?? 0} yil',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54)),
                  ],
                ),
              ),
              IconButton(
                  onPressed: _edit,
                  tooltip: 'O‘zgartirish',
                  icon: const Icon(Icons.edit_outlined, color: ink)),
            ],
          )),
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: DailySelfie(),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: selfieDone,
            builder: (context, selfie, _) => _card(
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: yellow,
                activeThumbColor: ink,
                title: Text(selfie && _onDuty ? 'Ishdaman' : 'Ishda emasman',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: ink)),
                subtitle: Text(!selfie
                    ? 'Avval bugungi selfini oling'
                    : _onDuty
                        ? 'Buyurtma qabul qilishga tayyorsiz'
                        : 'Buyurtma kelmaydi'),
                value: selfie && _onDuty,
                onChanged: selfie ? _setDuty : null,
              ),
            ),
          ),
          _income(),
          _card(Row(children: [
            _stat('—', 'Reyting'),
            _stat('0', 'Bajarilgan'),
          ])),
          _card(Column(children: [
            _line('Balans', '0 so‘m'),
            _line('Bepul davr', '30 kun'),
            const Text(
                'Bepul davr tasdiqlangandan boshlanadi. Keyin har bir '
                'buyurtmadan kichik komissiya olinadi.',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
          ])),
          _card(Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Ishlarim',
                  style: TextStyle(
                      fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final path in _photos)
                    GestureDetector(
                      onLongPress: () => _removePhoto(path),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(File(path),
                            width: 90,
                            height: 90,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox(
                                width: 90,
                                height: 90,
                                child: Icon(Icons.broken_image_outlined))),
                      ),
                    ),
                  if (_photos.length < _maxPhotos)
                    Material(
                      color: grey,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        onTap: _addPhoto,
                        child: const SizedBox(
                            width: 90,
                            height: 90,
                            child: Icon(Icons.add_a_photo_outlined)),
                      ),
                    ),
                ],
              ),
              if (_photos.isNotEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('O‘chirish uchun rasmni bosib turing',
                      style: TextStyle(fontSize: 12, color: Colors.black54)),
                ),
            ],
          )),
          _card(Material(
            color: Colors.white,
            child: Column(children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Xizmat narxi'),
                subtitle: Text(p?.priceFrom == null
                    ? 'Kiritilmagan'
                    : '${p!.priceFrom} – ${p.priceTo} so‘m'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _edit,
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Mijozlar sharhlari'),
                subtitle: Text('Hali sharh yo‘q'),
              ),
            ]),
          )),
          const Text(
              'Hisobingiz hali tasdiqlanmagan. Buyurtmalar va daromad '
              'server ulangach ishlaydi.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54)),
        ],
      ),
    );
  }
}
