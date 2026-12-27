import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'main.dart';

/// Mijoz turgan joy, o'z joylashuvingiz va navigatorga o'tish.
class MapScreen extends StatefulWidget {
  const MapScreen(
      {super.key,
      required this.latitude,
      required this.longitude,
      this.tiles = true});

  final double latitude;
  final double longitude;

  /// Testda internetdan xarita yuklanmaydi.
  final bool tiles;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  StreamSubscription<Position>? _updates;
  LatLng? _me;

  LatLng get _client => LatLng(widget.latitude, widget.longitude);

  @override
  void initState() {
    super.initState();
    _follow();
  }

  Future<void> _follow() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever ||
          !mounted) {
        return;
      }
      _updates = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high, distanceFilter: 10),
      ).listen(
        (p) => setState(() => _me = LatLng(p.latitude, p.longitude)),
        onError: (_) {},
      );
    } catch (_) {
      // Joylashuv bo'lmasa ham mijoz manzili ko'rinaveradi.
    }
  }

  @override
  void dispose() {
    _updates?.cancel();
    super.dispose();
  }

  void _open(Uri uri) => launchUrl(uri, mode: LaunchMode.externalApplication);

  String get _distance {
    final me = _me;
    if (me == null) return 'Masofa: joylashuvingiz aniqlanmagan';
    final m = Geolocator.distanceBetween(
        me.latitude, me.longitude, widget.latitude, widget.longitude);
    final text =
        m < 1000 ? '${m.round()} m' : '${(m / 1000).toStringAsFixed(1)} km';
    return 'To‘g‘ri chiziq bo‘yicha: $text';
  }

  @override
  Widget build(BuildContext context) {
    final to = '${widget.latitude},${widget.longitude}';
    return Scaffold(
      appBar: AppBar(title: const Text('Mijoz joylashuvi')),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              options: MapOptions(initialCenter: _client, initialZoom: 15),
              children: [
                if (widget.tiles)
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'uz.ustago.ustago',
                  ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _client,
                      width: 48,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: const Icon(Icons.location_on,
                          size: 48, color: Colors.red),
                    ),
                    if (_me != null)
                      Marker(
                        point: _me!,
                        width: 26,
                        height: 26,
                        child: Container(
                          decoration: BoxDecoration(
                            color: yellow,
                            shape: BoxShape.circle,
                            border: Border.all(color: ink, width: 4),
                          ),
                        ),
                      ),
                  ],
                ),
                const Align(
                  alignment: Alignment.bottomRight,
                  child: ColoredBox(
                    color: Colors.white70,
                    child: Text(' © OpenStreetMap ',
                        style: TextStyle(fontSize: 10)),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(_distance,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: ink)),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                        backgroundColor: yellow,
                        foregroundColor: ink,
                        padding: const EdgeInsets.all(16)),
                    onPressed: () => _open(Uri.https('yandex.uz', '/maps/',
                        {'rtext': '~$to', 'rtt': 'auto'})),
                    icon: const Icon(Icons.navigation),
                    label: const Text('Yandexda yo‘l ko‘rsatish'),
                  ),
                  TextButton(
                    onPressed: () => _open(Uri.https('www.google.com',
                        '/maps/dir/', {'api': '1', 'destination': to})),
                    child: const Text('Google Xaritada ochish',
                        style: TextStyle(color: ink)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
