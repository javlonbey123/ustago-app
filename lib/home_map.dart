import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'main.dart';

/// Testda internetdan xarita yuklanmaydi.
bool mapTiles = true;

const _tashkent = LatLng(41.3111, 69.2797);

/// Bosh sahifadagi xarita. Joylashuv ruxsati faqat tugma bosilganda so'raladi.
class HomeMap extends StatefulWidget {
  const HomeMap({super.key});

  @override
  State<HomeMap> createState() => _HomeMapState();
}

class _HomeMapState extends State<HomeMap> {
  final _controller = MapController();
  LatLng? _me;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _locate(ask: false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _locate({required bool ask}) async {
    if (_locating) return;
    _locating = true;
    String? problem;
    try {
      var permission = await Geolocator.checkPermission();
      if (ask && permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        problem = 'Joylashuvga ruxsat berilmagan';
      } else if (!await Geolocator.isLocationServiceEnabled()) {
        problem = 'Telefonda joylashuvni (GPS) yoqing';
      } else {
        final p = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 30)),
        );
        if (!mounted) return;
        final me = LatLng(p.latitude, p.longitude);
        setState(() => _me = me);
        _controller.move(me, 16);
      }
    } catch (_) {
      problem = 'Joylashuv aniqlanmadi';
    } finally {
      _locating = false;
    }
    if (ask && problem != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: _controller,
          options: const MapOptions(
            initialCenter: _tashkent,
            initialZoom: 14,
            interactionOptions: InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          ),
          children: [
            if (mapTiles)
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'uz.ustago.ustago',
              ),
            if (_me != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _me!,
                    width: 26,
                    height: 26,
                    child: Container(
                      decoration: BoxDecoration(
                        color: yellow,
                        shape: BoxShape.circle,
                        border: Border.all(color: ink, width: 5),
                      ),
                    ),
                  ),
                ],
              ),
            const Align(
              alignment: Alignment.bottomLeft,
              child: ColoredBox(
                color: Colors.white70,
                child: Text(' © OpenStreetMap ',
                    style: TextStyle(fontSize: 10)),
              ),
            ),
          ],
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: FloatingActionButton.small(
            heroTag: null,
            tooltip: 'Mening joylashuvim',
            backgroundColor: Colors.white,
            foregroundColor: ink,
            onPressed: () => _locate(ask: true),
            child: const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }
}
