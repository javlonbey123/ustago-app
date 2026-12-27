import 'package:flutter/material.dart';

import 'account.dart';
import 'home_map.dart';
import 'master.dart';
import 'main.dart';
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
            Icon(Icons.check_circle, size: 64, color: ink),
            SizedBox(height: 12),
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
    final found =
        services.where((s) => s.$1.toLowerCase().contains(_query)).toList();
    return LayoutBuilder(
      builder: (context, size) => Column(
        children: [
          SizedBox(height: size.maxHeight * 0.42, child: const HomeMap()),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Qanday ish bor?',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: ink)),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: _query,
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Usta qidirish',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: grey,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 4),
                for (final (name, icon) in found) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(icon, color: ink),
                    title: Text(name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, color: ink)),
                    trailing: const Icon(Icons.chevron_right,
                        color: Colors.black38),
                    onTap: () => _order(name),
                  ),
                  const Divider(height: 1),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
