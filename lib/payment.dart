import 'package:flutter/material.dart';

import 'main.dart';

/// Ilova pul yechmaydi va karta raqamini so'ramaydi: tanlov ustaga
/// mijoz qanday to'lashini bildiradi.
const paymentMethods = <(String, IconData, String)>[
  ('Naqd', Icons.payments_outlined, 'Ish tugagach ustaga naqd pul'),
  ('Karta', Icons.credit_card, 'Ustaning kartasiga o‘tkazma'),
];

class PaymentPicker extends StatelessWidget {
  const PaymentPicker(
      {super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('To‘lov usuli',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: ink)),
              const SizedBox(height: 8),
              for (final (name, icon, hint) in paymentMethods)
                ListTile(
                  leading: Icon(icon, color: ink),
                  title: Text(name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(hint),
                  trailing: Icon(
                    name == value
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: ink,
                  ),
                  onTap: () => Navigator.pop(context, name),
                ),
              const ListTile(
                enabled: false,
                leading: Icon(Icons.account_balance_wallet_outlined),
                title: Text('Payme / Click'),
                subtitle: Text('Tez orada'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final icon = paymentMethods.firstWhere((m) => m.$1 == value).$2;
    return Material(
      color: grey,
      borderRadius: BorderRadius.circular(16),
      child: ListTile(
        leading: Icon(icon, color: ink),
        title: Text(value,
            style: const TextStyle(fontWeight: FontWeight.w800, color: ink)),
        subtitle: const Text('To‘lov usuli'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _open(context),
      ),
    );
  }
}
