import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Profil faqat shu telefonda saqlanadi (server hali yo'q).
class Profile {
  const Profile({
    required this.isMaster,
    required this.name,
    required this.phone,
    this.photo,
    this.service,
    this.district,
    this.experience,
    this.priceFrom,
    this.priceTo,
  });

  final bool isMaster;
  final String name;
  final String phone;
  final String? photo;
  final String? service;
  final String? district;
  final int? experience;
  final int? priceFrom;
  final int? priceTo;

  /// Usta rejimi uchun hamma ma'lumot to'ldirilganmi.
  bool get masterReady =>
      photo != null && service != null && district != null &&
      experience != null && priceFrom != null && priceTo != null;

  Profile withRole(bool master) => Profile(
      isMaster: master,
      name: name,
      phone: phone,
      photo: photo,
      service: service,
      district: district,
      experience: experience,
      priceFrom: priceFrom,
      priceTo: priceTo);

  Map<String, Object?> toJson() => {
        'isMaster': isMaster,
        'name': name,
        'phone': phone,
        'photo': photo,
        'service': service,
        'district': district,
        'experience': experience,
        'priceFrom': priceFrom,
        'priceTo': priceTo,
      };

  static Profile fromJson(Map<String, dynamic> j) => Profile(
      isMaster: j['isMaster'] as bool,
      name: j['name'] as String,
      phone: j['phone'] as String,
      photo: j['photo'] as String?,
      service: j['service'] as String?,
      district: j['district'] as String?,
      experience: j['experience'] as int?,
      priceFrom: j['priceFrom'] as int?,
      priceTo: j['priceTo'] as int?);
}

final profile = ValueNotifier<Profile?>(null);

Future<void> loadProfile() async {
  final saved = (await SharedPreferences.getInstance()).getString('profile');
  if (saved == null) return;
  try {
    profile.value =
        Profile.fromJson(jsonDecode(saved) as Map<String, dynamic>);
  } catch (_) {
    // Buzilgan yozuv bo'lsa, qayta ro'yxatdan o'tiladi.
  }
}

Future<void> saveProfile(Profile? value) async {
  profile.value = value;
  final prefs = await SharedPreferences.getInstance();
  if (value == null) {
    await prefs.remove('profile');
  } else {
    await prefs.setString('profile', jsonEncode(value.toJson()));
  }
}

ImageProvider? photoOf(String? path) =>
    path != null && File(path).existsSync() ? FileImage(File(path)) : null;
