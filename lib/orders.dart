import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';

/// Sinov rejimi: buyurtmalar faqat ilova ochiq turganda saqlanadi.
class Order {
  Order(this.service, this.problem, this.address, this.phone,
      {this.latitude, this.longitude, this.payment = 'Naqd'});

  final String service;
  final String problem;
  final String address;
  final String phone;
  final double? latitude;
  final double? longitude;
  final String payment;
  bool cancelled = false;
}

final orders = ValueNotifier<List<Order>>([]);

class OrdersList extends StatelessWidget {
  const OrdersList({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<Order>>(
      valueListenable: orders,
      builder: (context, list, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('Buyurtmalarim',
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, color: ink)),
            const SizedBox(height: 16),
            if (list.isEmpty) const Text('Hozircha buyurtma yo‘q.'),
            for (final order in list)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: grey, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.service,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: ink)),
                    const SizedBox(height: 4),
                    Text(order.problem),
                    if (order.address.isNotEmpty) Text(order.address),
                    Text(order.phone),
                    Text('To‘lov: ${order.payment}'),
                    if (order.latitude != null)
                      TextButton.icon(
                        onPressed: () => launchUrl(
                          Uri.https('www.google.com', '/maps/search/', {
                            'api': '1',
                            'query': '${order.latitude},${order.longitude}',
                          }),
                          mode: LaunchMode.externalApplication,
                        ),
                        icon: const Icon(Icons.map_outlined, color: ink),
                        label: const Text('Xaritada ko‘rish',
                            style: TextStyle(color: ink)),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      order.cancelled ? 'Bekor qilindi' : 'Yangi buyurtma',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    if (!order.cancelled) const _Steps(),
                    if (!order.cancelled)
                      TextButton(
                        onPressed: () {
                          order.cancelled = true;
                          orders.value = [...orders.value];
                        },
                        child: const Text('Bekor qilish',
                            style: TextStyle(color: ink)),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Buyurtma bosqichlari. Server ulanguncha faqat birinchisi yonadi.
class _Steps extends StatelessWidget {
  const _Steps();

  static const _labels = ['Yangi', 'Qabul qilindi', 'Jarayonda', 'Bajarildi'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          for (var i = 0; i < _labels.length; i++)
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i == 0 ? yellow : Colors.white,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(_labels[i],
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10, color: ink)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
