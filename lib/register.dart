import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'floating.dart';
import 'home.dart';
import 'main.dart';
import 'mascot.dart';
import 'profile.dart';

const districts = [
  'Bektemir', 'Chilonzor', 'Mirobod', 'Mirzo Ulug‘bek', 'Olmazor', 'Sergeli',
  'Shayxontohur', 'Uchtepa', 'Yakkasaroy', 'Yashnobod', 'Yunusobod',
  'Yangihayot',
];

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.asMaster});

  /// null bo'lsa, avval rol so'raladi.
  final bool? asMaster;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  late bool? _master = widget.asMaster;
  late final _name = TextEditingController(text: profile.value?.name);
  late final _phone =
      TextEditingController(text: profile.value?.phone ?? '+998');
  late final _experience = TextEditingController(
      text: profile.value?.experience?.toString() ?? '');
  late final _priceFrom =
      TextEditingController(text: profile.value?.priceFrom?.toString() ?? '');
  late final _priceTo =
      TextEditingController(text: profile.value?.priceTo?.toString() ?? '');
  late String? _photo = profile.value?.photo;
  late String? _service = profile.value?.service;
  late String? _district = profile.value?.district;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _experience.dispose();
    _priceFrom.dispose();
    _priceTo.dispose();
    super.dispose();
  }

  void _say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_outlined),
              title: const Text('Galereya'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final picked = await ImagePicker()
          .pickImage(source: source, maxWidth: 800, imageQuality: 80);
      if (picked == null) return;
      final dir = await getApplicationDocumentsDirectory();
      final path =
          '${dir.path}/profil_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(picked.path).copy(path);
      if (mounted) setState(() => _photo = path);
    } catch (_) {
      if (mounted) _say('Rasmni olib bo‘lmadi. Qayta urinib ko‘ring.');
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final master = _master!;
    if (master && photoOf(_photo) == null) {
      _say('Usta uchun rasm qo‘yish shart');
      return;
    }
    await saveProfile(Profile(
      isMaster: master,
      name: _name.text.trim(),
      phone: _phone.text.replaceAll(' ', ''),
      photo: _photo,
      service: _service,
      district: _district,
      experience: int.tryParse(_experience.text),
      priceFrom: int.tryParse(_priceFrom.text),
      priceTo: int.tryParse(_priceTo.text),
    ));
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    }
  }

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: grey,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none),
      );

  Widget _roleCard(bool master, IconData icon, String title, String text) {
    return Appear(
      order: master ? 3 : 1,
      child: Bouncy(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Material(
            color: master ? yellow : grey,
            elevation: 6,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => setState(() => _master = master),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(icon, size: 44, color: ink),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: ink)),
                          Text(text, style: const TextStyle(color: ink)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roles() {
    return Column(
      key: const ValueKey('roles'),
      children: [
        const Mascot(width: 110),
        const Text('Siz kimsiz?',
            style: TextStyle(
                fontSize: 26, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 6),
        const Text('Keyin profildan o‘zgartirishingiz mumkin'),
        const SizedBox(height: 22),
        _roleCard(false, Icons.person, 'Men mijozman', 'Usta chaqiraman'),
        _roleCard(true, Icons.engineering, 'Men ustaman', 'Buyurtma olaman'),
      ],
    );
  }

  Widget _details() {
    final master = _master!;
    final photo = photoOf(_photo);
    final fields = <Widget>[
      Center(
        child: Bouncy(
          child: GestureDetector(
            onTap: _pickPhoto,
            child: CircleAvatar(
              radius: 56,
              backgroundColor: yellow,
              backgroundImage: photo,
              child: photo == null
                  ? const Icon(Icons.add_a_photo_outlined,
                      size: 36, color: ink)
                  : null,
            ),
          ),
        ),
      ),
      Center(child: Text(master ? 'Rasmingiz (shart)' : 'Rasm (ixtiyoriy)')),
      TextFormField(
        controller: _name,
        decoration: _decoration('Ism va familiya'),
        validator: (v) =>
            (v?.trim().length ?? 0) < 3 ? 'Ismingizni yozing' : null,
      ),
      TextFormField(
        controller: _phone,
        keyboardType: TextInputType.phone,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))
        ],
        decoration: _decoration('Telefon raqami'),
        validator: (v) =>
            RegExp(r'^\+998\d{9}$').hasMatch((v ?? '').replaceAll(' ', ''))
                ? null
                : 'Raqam +998901234567 ko‘rinishida bo‘lsin',
      ),
      if (master) ...[
        DropdownButtonFormField<String>(
          initialValue: _service,
          decoration: _decoration('Xizmat turi'),
          items: [
            for (final (name, _) in services)
              DropdownMenuItem(value: name, child: Text(name)),
          ],
          onChanged: (v) => _service = v,
          validator: (v) => v == null ? 'Xizmatni tanlang' : null,
        ),
        DropdownButtonFormField<String>(
          initialValue: _district,
          decoration: _decoration('Ishlaydigan tumaningiz'),
          items: [
            for (final d in districts)
              DropdownMenuItem(value: d, child: Text(d)),
          ],
          onChanged: (v) => _district = v,
          validator: (v) => v == null ? 'Tumanni tanlang' : null,
        ),
        TextFormField(
          controller: _experience,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: _decoration('Tajriba (yil)'),
          validator: (v) {
            final years = int.tryParse(v ?? '');
            return years == null || years > 60 ? 'Necha yil?' : null;
          },
        ),
        TextFormField(
          controller: _priceFrom,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: _decoration('Eng past narx (so‘m)'),
          validator: (v) =>
              (int.tryParse(v ?? '') ?? 0) < 1000 ? 'Narxni yozing' : null,
        ),
        TextFormField(
          controller: _priceTo,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: _decoration('Eng yuqori narx (so‘m)'),
          validator: (v) {
            final to = int.tryParse(v ?? '') ?? 0;
            final from = int.tryParse(_priceFrom.text) ?? 0;
            return to < 1000 || to < from ? 'Past narxdan katta bo‘lsin' : null;
          },
        ),
      ],
      FilledButton(
        onPressed: _save,
        style: FilledButton.styleFrom(
          backgroundColor: yellow,
          foregroundColor: ink,
          minimumSize: const Size.fromHeight(56),
        ),
        child: const Text('Davom etish',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
    ];
    return Form(
      key: _form,
      child: Column(
        key: const ValueKey('details'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(master ? 'Usta profili' : 'Mijoz profili',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 16),
          for (var i = 0; i < fields.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Appear(order: i, child: fields[i]),
            ),
          if (widget.asMaster == null)
            TextButton(
              onPressed: () => setState(() => _master = null),
              child: const Text('Orqaga', style: TextStyle(color: ink)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: Navigator.of(context).canPop() ? AppBar() : null,
      body: FloatingBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                transitionBuilder: (child, animation) => SlideTransition(
                  position: Tween(
                          begin: const Offset(0.3, 0), end: Offset.zero)
                      .animate(animation),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: _master == null ? _roles() : _details(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
