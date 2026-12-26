import 'package:flutter/material.dart';

import 'account.dart';
import 'main.dart';
import 'mascot.dart';
import 'order_form.dart';
import 'orders.dart';
import 'profile.dart';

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
  String _query = '';

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 11) return 'Xayrli tong! ☀️';
    if (hour >= 11 && hour < 18) return 'Xayrli kun! 👋';
    return 'Xayrli kech! 🌙';
  }

  Future<void> _order(String service, [String problem = '']) async {
    final sent = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
          builder: (_) => OrderForm(service: service, problem: problem)),
    );
    if (sent != true || !mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Mascot(width: 120),
            Text('Buyurtma qabul qilindi!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Yaxshi', style: TextStyle(color: ink)),
          ),
        ],
      ),
    );
    if (mounted) setState(() => _tab = 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ValueListenableBuilder<Profile?>(
          valueListenable: profile,
          builder: (context, p, _) => switch (_tab) {
            0 => p?.isMaster == true ? MasterHome(name: p!.name) : _services(),
            1 => const OrdersList(),
            _ => const AccountView(),
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        indicatorColor: yellow,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Bosh sahifa'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Buyurtmalarim'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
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
            const SizedBox(height: 4),
            Text(_greeting, style: const TextStyle(fontSize: 15, color: ink)),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: _query,
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Qanday usta kerak?',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: grey,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: yellow, borderRadius: BorderRadius.circular(20)),
              child: const Row(
                children: [
                  Expanded(
                    child: Text('Uyda nimadir buzildimi?\nUstani tez chaqiring!',
                        style: TextStyle(
                            fontSize: 18,
                            height: 1.4,
                            fontWeight: FontWeight.w800,
                            color: ink)),
                  ),
                  SizedBox(width: 8),
                  Mascot(),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (service, problem) in const [
                    ('Santexnik', 'Kran oqyapti'),
                    ('Elektrik', 'Rozetka ishlamayapti'),
                    ('Konditsioner', 'Konditsioner sovutmayapti'),
                    ('Qulf ustasi', 'Eshik ochilmayapti'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        label: Text(problem),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: yellow, width: 2),
                        onPressed: () => _order(service, problem),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final (name, icon) in services.where(
                    (s) => s.$1.toLowerCase().contains(_query)))
                  Appear(
                    order: services.indexWhere((s) => s.$1 == name),
                    child: Bouncy(child: Material(
                    color: grey,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _order(name),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(
                                color: yellow, shape: BoxShape.circle),
                            child: Icon(icon, size: 28, color: ink),
                          ),
                          const SizedBox(height: 8),
                          Text(name,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ink)),
                        ],
                      ),
                    ),
                  )),
                  ),
              ],
            ),
          ],
    );
  }
}
