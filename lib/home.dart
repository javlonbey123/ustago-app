import 'package:flutter/material.dart';

import 'main.dart';
import 'order_form.dart';
import 'orders.dart';

const services = <(String, IconData)>[
  ('Elektrik', Icons.bolt),
  ('Santexnik', Icons.water_drop_outlined),
  ('Konditsioner', Icons.ac_unit),
  ('Texnika', Icons.local_laundry_service_outlined),
  ('Mebel', Icons.chair_outlined),
  ('Ta’mirlash', Icons.home_repair_service_outlined),
  ('Bo‘yoqchi', Icons.format_paint_outlined),
  ('Qulf ustasi', Icons.lock_outline),
  ('Boshqa', Icons.more_horiz),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  Future<void> _order(String service) async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => OrderForm(service: service)),
    );
    if (sent == true && mounted) setState(() => _tab = 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _tab == 0 ? _services() : const OrdersList()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        indicatorColor: yellow,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Bosh sahifa'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Buyurtmalarim'),
        ],
      ),
    );
  }

  Widget _services() {
    return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text('UstaGo',
                style: TextStyle(
                    fontSize: 24, fontWeight: FontWeight.w800, color: ink)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: yellow, borderRadius: BorderRadius.circular(20)),
              child: const Text('Ustani tez chaqiring',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final (name, icon) in services)
                  Material(
                    color: grey,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _order(name),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, size: 32, color: ink),
                          const SizedBox(height: 8),
                          Text(name,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ink)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
    );
  }
}
