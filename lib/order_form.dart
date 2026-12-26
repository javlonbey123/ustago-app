import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import 'main.dart';
import 'orders.dart';
import 'profile.dart';

class OrderForm extends StatefulWidget {
  const OrderForm({super.key, required this.service, this.problem = ''});

  final String service;
  final String problem;

  @override
  State<OrderForm> createState() => _OrderFormState();
}

class _OrderFormState extends State<OrderForm> {
  final _form = GlobalKey<FormState>();
  late final _problem = TextEditingController(text: widget.problem);
  final _address = TextEditingController();
  late final _phone =
      TextEditingController(text: profile.value?.phone ?? '+998');

  Position? _position;
  String _payment = 'Naqd';
  bool _locating = false;

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _say('Telefonda joylashuvni (GPS) yoqing');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _say('Joylashuvga ruxsat berilmadi. Manzilni yozib yuboring.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 30),
        ),
      );
      if (mounted) setState(() => _position = position);
    } catch (_) {
      _say('Joylashuv aniqlanmadi. Qayta urinib ko‘ring.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  void dispose() {
    _problem.dispose();
    _address.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    orders.value = [
      Order(widget.service, _problem.text.trim(), _address.text.trim(),
          _phone.text.replaceAll(' ', ''),
          latitude: _position?.latitude, longitude: _position?.longitude,
          payment: _payment),
      ...orders.value,
    ];
    Navigator.of(context).pop(true);
  }

  Widget _field(TextEditingController controller, String label,
      String? Function(String) check,
      {int lines = 1, TextInputType? type, List<TextInputFormatter>? formats}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: lines,
        keyboardType: type,
        inputFormatters: formats,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: grey,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none),
        ),
        validator: (value) => check(value?.trim() ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.service} chaqirish')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _field(_problem, 'Muammo',
                  (v) => v.length < 5 ? 'Muammoni yozing' : null,
                  lines: 3),
              OutlinedButton.icon(
                onPressed: _locating ? null : _locate,
                style: OutlinedButton.styleFrom(
                  foregroundColor: ink,
                  minimumSize: const Size.fromHeight(52),
                ),
                icon: Icon(_position == null
                    ? Icons.my_location
                    : Icons.check_circle_outline),
                label: Text(_locating
                    ? 'Aniqlanmoqda...'
                    : _position == null
                        ? 'Joylashuvimni yuborish'
                        : 'Joylashuv qo‘shildi'),
              ),
              const SizedBox(height: 14),
              _field(
                  _address,
                  'Manzil (uy, xonadon, mo‘ljal)',
                  (v) => _position == null && v.length < 5
                      ? 'Manzilni yozing yoki joylashuvni yuboring'
                      : null),
              _field(
                _phone,
                'Telefon raqami',
                (v) => RegExp(r'^\+998\d{9}$').hasMatch(v.replaceAll(' ', ''))
                    ? null
                    : 'Raqam +998901234567 ko‘rinishida bo‘lsin',
                type: TextInputType.phone,
                formats: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))
                ],
              ),
              const Text('To‘lov turi',
                  style: TextStyle(fontWeight: FontWeight.w800, color: ink)),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'Naqd',
                      icon: Icon(Icons.payments_outlined),
                      label: Text('Naqd')),
                  ButtonSegment(
                      value: 'Karta',
                      icon: Icon(Icons.credit_card),
                      label: Text('Karta')),
                ],
                selected: {_payment},
                onSelectionChanged: (v) => setState(() => _payment = v.first),
              ),
              const SizedBox(height: 6),
              const Text('Pul ish tugagach ustaning o‘ziga to‘lanadi.'),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: yellow,
                  foregroundColor: ink,
                  minimumSize: const Size.fromHeight(56),
                ),
                child: const Text('Buyurtmani tasdiqlash',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
