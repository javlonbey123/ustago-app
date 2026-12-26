import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';

/// Sinov rejimi: buyurtmalar faqat ilova ochiq turganda saqlanadi.
class Order {
  Order(this.service, this.problem, this.address, this.phone,
      {this.latitude, this.longitude});

  final String service;
  final String problem;
  final String address;
  final String phone;
  final double? latitude;
  final double? longitude;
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
