import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'main.dart';
import 'orders.dart';

class OrderForm extends StatefulWidget {
  const OrderForm({super.key, required this.service});

  final String service;

  @override
  State<OrderForm> createState() => _OrderFormState();
}

class _OrderFormState extends State<OrderForm> {
  final _form = GlobalKey<FormState>();
  final _problem = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController(text: '+998');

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
          _phone.text.replaceAll(' ', '')),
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
              _field(_address, 'Manzil',
                  (v) => v.length < 5 ? 'Manzilni yozing' : null),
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
