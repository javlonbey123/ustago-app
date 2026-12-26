import 'package:flutter/material.dart';

import 'main.dart';
import 'orders.dart';
import 'profile.dart';
import 'register.dart';
import 'selfie.dart';

/// "Profil" bo'limi: rejim almashtirish va ma'lumotni o'chirish.
class AccountView extends StatelessWidget {
  const AccountView({super.key});

  Future<void> _switch(BuildContext context, Profile p) async {
    if (p.isMaster || p.masterReady) {
      await saveProfile(p.withRole(!p.isMaster));
    } else {
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const RegisterScreen(asMaster: true)));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final navigator = Navigator.of(context);
    await saveProfile(null);
    orders.value = [];
    navigator.pushNamedAndRemoveUntil('/register', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Profile?>(
      valueListenable: profile,
      builder: (context, p, _) {
        if (p == null) return const SizedBox.shrink();
        final photo = photoOf(p.photo);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Center(
              child: CircleAvatar(
                radius: 56,
                backgroundColor: yellow,
                backgroundImage: photo,
                child: photo == null
                    ? const Icon(Icons.person, size: 48, color: ink)
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Text(p.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: ink)),
            Text(p.phone, textAlign: TextAlign.center),
            Text(
              p.isMaster
                  ? '${p.service} · ${p.district} · ${p.experience} yil'
                  : 'Mijoz',
              textAlign: TextAlign.center,
            ),
            if (p.isMaster && p.priceFrom != null)
              Text('Narx: ${p.priceFrom} – ${p.priceTo} so‘m',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _switch(context, p),
              style: FilledButton.styleFrom(
                backgroundColor: yellow,
                foregroundColor: ink,
                minimumSize: const Size.fromHeight(54),
              ),
              icon: const Icon(Icons.swap_horiz),
              label: Text(p.isMaster
                  ? 'Mijoz rejimiga o‘tish'
                  : 'Usta rejimiga o‘tish'),
            ),
            if (p.isMaster)
              TextButton(
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) =>
                            const RegisterScreen(asMaster: true))),
                child: const Text('Narx va ma’lumotlarni o‘zgartirish',
                    style: TextStyle(color: ink)),
              ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => _delete(context),
              child: const Text('Ma’lumotlarimni o‘chirish',
                  style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }
}

/// Usta rejimining bosh sahifasi.
class MasterHome extends StatelessWidget {
  const MasterHome({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Salom, usta $name!',
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 16),
        const DailySelfie(),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: yellow, borderRadius: BorderRadius.circular(20)),
          child: const Text(
              'Hisobingiz hali tasdiqlanmagan. Tasdiqlash va buyurtmalar '
              'server ulangach ishlaydi.',
              style: TextStyle(fontWeight: FontWeight.w700, color: ink)),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
              color: grey, borderRadius: BorderRadius.circular(20)),
          child: const Text(
              '🎁 Birinchi 1 oy bepul!\nKeyin har bir bajarilgan buyurtma '
              'summasidan kichik komissiya olinadi.',
              style: TextStyle(fontWeight: FontWeight.w700, color: ink)),
        ),
        const SizedBox(height: 40),
        const Icon(Icons.inbox_outlined, size: 72, color: Colors.grey),
        const Center(child: Text('Hozircha yangi buyurtma yo‘q')),
      ],
    );
  }
}
