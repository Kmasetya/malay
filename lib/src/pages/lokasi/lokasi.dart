import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:lomba/src/core/tutorial_overlay.dart';

// ==================== MODEL DATA ====================

class _RumahSakit {
  final String nama;
  final String jarak;
  final double jarakMeters;
  final String alamat;
  final String telepon;
  final LatLng lokasi;

  const _RumahSakit({
    required this.nama,
    required this.jarak,
    required this.jarakMeters,
    required this.alamat,
    required this.telepon,
    required this.lokasi,
  });
}

// ==================== PAGE ====================

class LokasiPage extends StatefulWidget {
  const LokasiPage({super.key});

  @override
  State<LokasiPage> createState() => _LokasiPageState();
}

class _LokasiPageState extends State<LokasiPage> {
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  LatLng? _currentPosition;
  bool _isLoadingLocation = true;
  String? _errorMessage;

  List<_RumahSakit> _daftarRumahSakit = [];
  bool _isLoadingHospitals = false;

  // Route state
  List<LatLng> _routePoints = [];
  bool _isLoadingRoute = false;
  _RumahSakit? _selectedHospital;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();

    // Tampilkan tutorial pop-up (hanya muncul pertama kali)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        TutorialOverlay.showPageTutorial(
          context: context,
          pageKey: 'lokasi',
          title: 'Fitur Cari Lokasi',
          description:
              '⚠️ Layanan ini memerlukan koneksi data/internet untuk memuat peta dan mencari fasilitas kesehatan.\n\nAplikasi akan mencari daftar Rumah Sakit dan Klinik terdekat dalam radius 10 KM.\n\nKlik "Rute" untuk melihat panduan jalan langsung di peta!',
          icon: Icons.location_on_rounded,
          iconColor: const Color(0xFFE53935),
        );
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  // ===== GET CURRENT GPS LOCATION =====
  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _errorMessage = 'Location services are disabled. Please enable GPS.';
          _isLoadingLocation = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _errorMessage = 'Location permission denied.';
            _isLoadingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _errorMessage =
              'Location permission permanently denied. Please enable it in settings.';
          _isLoadingLocation = false;
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final currentLatLng = LatLng(position.latitude, position.longitude);

      setState(() {
        _currentPosition = currentLatLng;
        _isLoadingLocation = false;
      });

      // Fetch hospitals after getting location
      _fetchHospitals(currentLatLng);
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to get location: $e';
        _isLoadingLocation = false;
      });
    }
  }

  // ===== GET HOSPITALS FROM OVERPASS API =====
  // Daftar server Overpass mirror (fallback jika server utama lambat/down)
  static const List<String> _overpassServers = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
  ];

  /// Cek apakah ada internet (bukan cuma WiFi ESP32 tanpa internet)
  Future<bool> _hasInternetAccess() async {
    try {
      final result = await http.get(
        Uri.parse('https://www.google.com/generate_204'),
      ).timeout(const Duration(seconds: 5));
      return result.statusCode == 204 || result.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<void> _fetchHospitals(LatLng center) async {
    setState(() {
      _isLoadingHospitals = true;
      _errorMessage = null;
    });

    // 1. Cek koneksi internet dulu
    final hasInternet = await _hasInternetAccess();
    if (!hasInternet) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Tidak ada koneksi internet.\n\n'
              'Jika Anda terhubung ke WiFi alat IoT (HealthMonitor_ESP), '
              'harap putuskan dulu dan sambungkan ke WiFi dengan internet '
              'atau gunakan data seluler.';
          _isLoadingHospitals = false;
        });
      }
      return;
    }

    // 2. Coba Overpass API dulu
    bool overpassSuccess = await _fetchFromOverpass(center);

    // 3. Jika Overpass gagal, fallback ke Nominatim
    if (!overpassSuccess) {
      debugPrint('⚠️ Overpass gagal, mencoba Nominatim...');
      await _fetchFromNominatim(center);
    }
  }

  /// Fetch dari Overpass API (sumber utama — data paling lengkap)
  Future<bool> _fetchFromOverpass(LatLng center) async {
    // Query yang lebih ringan & reliable: pisahkan node/way/relation,
    // gunakan timeout lebih pendek, radius 10km dulu
    final lat = center.latitude;
    final lon = center.longitude;

    final query = '''
[out:json][timeout:25];
(
  node["amenity"="hospital"](around:15000,$lat,$lon);
  way["amenity"="hospital"](around:15000,$lat,$lon);
  relation["amenity"="hospital"](around:15000,$lat,$lon);
  node["amenity"="clinic"](around:15000,$lat,$lon);
  way["amenity"="clinic"](around:15000,$lat,$lon);
  node["amenity"="doctors"](around:10000,$lat,$lon);
  way["amenity"="doctors"](around:10000,$lat,$lon);
  node["healthcare"="hospital"](around:15000,$lat,$lon);
  way["healthcare"="hospital"](around:15000,$lat,$lon);
  node["healthcare"="clinic"](around:10000,$lat,$lon);
  way["healthcare"="clinic"](around:10000,$lat,$lon);
);
out center;
'''.trim();

    http.Response? response;
    String? lastError;

    // Coba tiap server hingga berhasil
    for (final serverUrl in _overpassServers) {
      try {
        debugPrint('Mencoba server Overpass: $serverUrl');
        final url = Uri.parse(serverUrl);
        response = await http.post(
          url,
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: 'data=${Uri.encodeComponent(query)}',
        ).timeout(const Duration(seconds: 35));

        if (response.statusCode == 200) {
          debugPrint('✅ Berhasil dari server: $serverUrl');
          break;
        } else {
          lastError = 'HTTP ${response.statusCode}';
          debugPrint('❌ Server $serverUrl gagal: $lastError');
          response = null;
        }
      } catch (e) {
        lastError = e.toString();
        debugPrint('❌ Server $serverUrl error: $e');
        response = null;
      }
    }

    if (response == null || response.statusCode != 200) {
      debugPrint('Semua server Overpass gagal: $lastError');
      return false;
    }

    try {
      debugPrint('Overpass body length: ${response.body.length}');
      final data = json.decode(response.body);
      final elements = data['elements'] as List;
      debugPrint('Found ${elements.length} elements from Overpass API');

      final parsed = _parseOverpassElements(elements, center);

      if (mounted) {
        setState(() {
          _daftarRumahSakit = parsed.take(30).toList();
          _isLoadingHospitals = false;
          if (parsed.isEmpty) {
            _errorMessage = 'Tidak ditemukan fasilitas kesehatan dalam radius 15KM.';
          }
        });
      }

      return parsed.isNotEmpty;
    } catch (e) {
      debugPrint('Overpass parse error: $e');
      return false;
    }
  }

  /// Parse elemen dari Overpass API response
  List<_RumahSakit> _parseOverpassElements(List elements, LatLng center) {
    final List<_RumahSakit> fetchedList = [];
    final Set<String> seenKeys = {};
    int unnamedCounter = 0;

    for (var el in elements) {
      final tags = el['tags'] as Map<String, dynamic>? ?? {};

      // Koordinat: node punya lat/lon, way/relation punya center
      double? lat;
      double? lon;
      if (el['lat'] != null && el['lon'] != null) {
        lat = (el['lat'] as num).toDouble();
        lon = (el['lon'] as num).toDouble();
      } else if (el['center'] != null) {
        lat = (el['center']['lat'] as num?)?.toDouble();
        lon = (el['center']['lon'] as num?)?.toDouble();
      }
      if (lat == null || lon == null) continue;

      // Ambil nama (coba beberapa tag)
      String name = (tags['name'] ??
              tags['name:id'] ??
              tags['name:en'] ??
              tags['official_name'] ??
              tags['brand'] ??
              tags['operator'] ??
              '')
          .toString()
          .trim();

      // Jika tidak ada nama, buat nama fallback dari tipe faskes
      if (name.isEmpty) {
        final amenity = tags['amenity']?.toString() ?? tags['healthcare']?.toString() ?? 'faskes';
        final typeLabel = {
              'hospital': 'Rumah Sakit',
              'clinic': 'Klinik',
              'doctors': 'Praktik Dokter',
            }[amenity] ??
            'Faskes';
        unnamedCounter++;
        name = '$typeLabel #$unnamedCounter';
      }

      // Deduplicate berdasarkan koordinat (bukan nama, karena beda cabang bisa sama nama)
      final coordKey = '${lat.toStringAsFixed(4)}_${lon.toStringAsFixed(4)}';
      if (seenKeys.contains(coordKey)) continue;
      seenKeys.add(coordKey);

      final phone = tags['phone'] ??
          tags['contact:phone'] ??
          tags['contact:mobile'] ??
          'Tidak tersedia';

      // Susun alamat dari tag yang tersedia
      final addressParts = <String>[];
      if (tags['addr:street'] != null) addressParts.add(tags['addr:street']);
      if (tags['addr:housenumber'] != null) {
        addressParts.add('No. ${tags['addr:housenumber']}');
      }
      if (tags['addr:village'] != null) addressParts.add(tags['addr:village']);
      if (tags['addr:suburb'] != null) addressParts.add(tags['addr:suburb']);
      if (tags['addr:city'] != null) addressParts.add(tags['addr:city']);
      if (tags['addr:full'] != null && addressParts.isEmpty) {
        addressParts.add(tags['addr:full']);
      }
      final address = addressParts.isNotEmpty
          ? addressParts.join(', ')
          : 'Alamat tidak tersedia';

      final double distMeters = Geolocator.distanceBetween(
        center.latitude,
        center.longitude,
        lat,
        lon,
      );

      fetchedList.add(_RumahSakit(
        nama: name,
        jarak: '${(distMeters / 1000).toStringAsFixed(2)} KM',
        jarakMeters: distMeters,
        alamat: address,
        telepon: phone.toString(),
        lokasi: LatLng(lat, lon),
      ));
    }

    fetchedList.sort((a, b) => a.jarakMeters.compareTo(b.jarakMeters));
    debugPrint('Total faskes valid dari Overpass: ${fetchedList.length}');
    return fetchedList;
  }

  /// Fallback: Fetch dari Nominatim API jika Overpass gagal/down
  Future<void> _fetchFromNominatim(LatLng center) async {
    try {
      final List<_RumahSakit> allResults = [];

      // Cari beberapa tipe faskes
      for (final keyword in ['hospital', 'clinic', 'dokter']) {
        final url = Uri.parse(
          'https://nominatim.openstreetmap.org/search'
          '?q=$keyword'
          '&format=json'
          '&limit=15'
          '&viewbox=${center.longitude - 0.15},${center.latitude + 0.15},'
          '${center.longitude + 0.15},${center.latitude - 0.15}'
          '&bounded=1'
          '&addressdetails=1',
        );

        final response = await http.get(url, headers: {
          'User-Agent': 'HealthMonitorApp/1.0',
        }).timeout(const Duration(seconds: 15));

        if (response.statusCode == 200) {
          final List results = json.decode(response.body);
          debugPrint('Nominatim "$keyword": ${results.length} results');

          for (var el in results) {
            final lat = double.tryParse(el['lat']?.toString() ?? '');
            final lon = double.tryParse(el['lon']?.toString() ?? '');
            if (lat == null || lon == null) continue;

            final String name = (el['display_name'] ?? '').toString().split(',').first.trim();
            if (name.isEmpty) continue;

            final addr = el['address'] as Map<String, dynamic>? ?? {};
            final addressParts = <String>[];
            if (addr['road'] != null) addressParts.add(addr['road']);
            if (addr['suburb'] != null) addressParts.add(addr['suburb']);
            if (addr['city'] != null) addressParts.add(addr['city']);
            final address = addressParts.isNotEmpty
                ? addressParts.join(', ')
                : 'Alamat tidak tersedia';

            final double distMeters = Geolocator.distanceBetween(
              center.latitude, center.longitude, lat, lon,
            );

            allResults.add(_RumahSakit(
              nama: name,
              jarak: '${(distMeters / 1000).toStringAsFixed(2)} KM',
              jarakMeters: distMeters,
              alamat: address,
              telepon: 'Tidak tersedia',
              lokasi: LatLng(lat, lon),
            ));
          }
        }

        // Jeda 1 detik agar tidak di-rate-limit oleh Nominatim
        await Future.delayed(const Duration(seconds: 1));
      }

      // Deduplicate berdasarkan koordinat
      final Set<String> seenKeys = {};
      final deduped = <_RumahSakit>[];
      for (final rs in allResults) {
        final key = '${rs.lokasi.latitude.toStringAsFixed(4)}_${rs.lokasi.longitude.toStringAsFixed(4)}';
        if (!seenKeys.contains(key)) {
          seenKeys.add(key);
          deduped.add(rs);
        }
      }

      deduped.sort((a, b) => a.jarakMeters.compareTo(b.jarakMeters));
      debugPrint('Total faskes valid dari Nominatim: ${deduped.length}');

      if (mounted) {
        setState(() {
          _daftarRumahSakit = deduped.take(25).toList();
          _isLoadingHospitals = false;
          if (deduped.isEmpty) {
            _errorMessage = 'Tidak ditemukan fasilitas kesehatan.\nCoba pindah lokasi atau cek koneksi internet.';
          }
        });
      }
    } catch (e) {
      debugPrint('Nominatim error: $e');
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal mencari fasilitas kesehatan: $e';
          _isLoadingHospitals = false;
        });
      }
    }
  }

  // ===== FETCH ROUTE FROM OSRM =====
  Future<void> _fetchRoute(_RumahSakit hospital) async {
    if (_currentPosition == null) return;

    setState(() {
      _isLoadingRoute = true;
      _selectedHospital = hospital;
    });

    try {
      final start = _currentPosition!;
      final end = hospital.lokasi;

      // OSRM free routing API
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${start.longitude},${start.latitude};'
        '${end.longitude},${end.latitude}'
        '?overview=full&geometries=geojson',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final routes = data['routes'] as List;

        if (routes.isNotEmpty) {
          final geometry = routes[0]['geometry'];
          final coordinates = geometry['coordinates'] as List;

          final points = coordinates.map<LatLng>((coord) {
            return LatLng(
              (coord[1] as num).toDouble(),
              (coord[0] as num).toDouble(),
            );
          }).toList();

          if (mounted) {
            setState(() {
              _routePoints = points;
              _isLoadingRoute = false;
            });

            // Zoom to fit route
            final bounds = LatLngBounds.fromPoints([start, end]);
            _mapController.fitCamera(
              CameraFit.bounds(
                bounds: bounds,
                padding: const EdgeInsets.all(80),
              ),
            );

            // Minimize bottom sheet
            _sheetController.animateTo(
              0.13,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        }
      } else {
        debugPrint('OSRM error: ${response.statusCode}');
        if (mounted) {
          setState(() => _isLoadingRoute = false);
        }
      }
    } catch (e) {
      debugPrint('Route error: $e');
      if (mounted) {
        setState(() => _isLoadingRoute = false);
      }
    }
  }

  // ===== CLEAR ROUTE =====
  void _clearRoute() {
    setState(() {
      _routePoints = [];
      _selectedHospital = null;
    });
  }

  // ===== RECENTER MAP =====
  void _recenterMap() {
    if (_currentPosition != null) {
      _clearRoute();
      _mapController.move(_currentPosition!, 15.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingLocation) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF4285F4)),
              SizedBox(height: 16),
              Text(
                'Getting your location...',
                style: TextStyle(fontSize: 16, color: Color(0xFF757575)),
              ),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null && _currentPosition == null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.location_off_rounded,
                  size: 64,
                  color: Color(0xFFB0B0B0),
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Color(0xFF757575),
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _isLoadingLocation = true;
                      _errorMessage = null;
                    });
                    _getCurrentLocation();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try Again'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D2D2D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          // ===== FLUTTER MAP =====
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentPosition!,
              initialZoom: 15.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                userAgentPackageName: 'com.lomba.app',
              ),
              // Route polyline
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 5.0,
                      color: const Color(0xFF1565C0),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  // User location
                  Marker(
                    point: _currentPosition!,
                    width: 60,
                    height: 60,
                    child: _buildUserLocationDot(),
                  ),
                  // Hospital markers
                  ..._daftarRumahSakit.map((rs) => Marker(
                    point: rs.lokasi,
                    width: 40,
                    height: 40,
                    child: Icon(
                      Icons.location_on,
                      color: _selectedHospital?.nama == rs.nama
                          ? const Color(0xFF1565C0) // Blue for selected
                          : const Color(0xFFE53935), // Red for others
                      size: 40,
                    ),
                  )),
                ],
              ),
            ],
          ),

          // ===== SEARCH BAR =====
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 20,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      const Icon(
                        Icons.search,
                        color: Color(0xFF9E9E9E),
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                            hintText: 'Search Maps',
                            hintStyle: TextStyle(
                              color: Color(0xFF9E9E9E),
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            isDense: true,
                          ),
                          style: const TextStyle(
                            fontSize: 16,
                            color: Color(0xFF2D2D2D),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ===== MAP CONTROL BUTTONS =====
          Positioned(
            right: 16,
            top: MediaQuery.of(context).padding.top + 80,
            child: Column(
              children: [
                _buildMapControlButton(
                  icon: Icons.layers_outlined,
                  onTap: () {},
                ),
                const SizedBox(height: 8),
                _buildMapControlButton(
                  icon: Icons.navigation_outlined,
                  onTap: _recenterMap,
                ),
              ],
            ),
          ),

          // ===== DRAGGABLE BOTTOM SHEET: RUMAH SAKIT TERDEKAT =====
          DraggableScrollableSheet(
            controller: _sheetController,
            initialChildSize: 0.38,
            minChildSize: 0.13,
            maxChildSize: 0.85,
            snap: true,
            snapSizes: const [0.13, 0.38, 0.85],
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 16,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.zero,
                  children: [
                    // Drag handle
                    Center(
                      child: Container(
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFDDDDDD),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.local_hospital_rounded,
                              color: Color(0xFF4CAF50),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Rumah Sakit Terdekat',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1A1A1A),
                                ),
                              ),
                              Text(
                                'Berdasarkan lokasi Anda saat ini',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF9E9E9E),
                                ),
                              ),
                            ],
                          ),
                          if (_isLoadingHospitals) ...[
                            // Spacer agar loading di ujung kanan
                            const Spacer(),
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const Divider(height: 1, color: Color(0xFFF0F0F0)),

                    // Daftar rumah sakit
                    if (!_isLoadingHospitals && _daftarRumahSakit.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Column(
                            children: [
                              const Icon(
                                Icons.local_hospital_outlined,
                                size: 48,
                                color: Color(0xFFBDBDBD),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _errorMessage ?? 'Tidak ditemukan fasilitas kesehatan di sekitar Anda.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Color(0xFF757575)),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: () {
                                  if (_currentPosition != null) {
                                    _fetchHospitals(_currentPosition!);
                                  }
                                },
                                icon: const Icon(Icons.refresh, size: 18),
                                label: const Text('Coba Lagi'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1565C0),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ..._daftarRumahSakit.map(
                        (rs) => _buildRumahSakitCard(context, rs),
                      ),

                    const SizedBox(height: 20),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ==================== HOSPITAL CARD ====================

  Widget _buildRumahSakitCard(BuildContext context, _RumahSakit rs) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nama
              Text(
                rs.nama,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 4),

              // Jarak
              Row(
                children: [
                  const Icon(
                    Icons.circle,
                    size: 6,
                    color: Color(0xFF9E9E9E),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    rs.jarak,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF9E9E9E),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              // Alamat
              Text(
                rs.alamat,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF5A5A5A),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),

              // Tombol Rute & Telepon
              Row(
                children: [
                  // Tombol Rute
                  _buildActionButton(
                    icon: _isLoadingRoute && _selectedHospital?.nama == rs.nama
                        ? Icons.hourglass_top_rounded
                        : Icons.directions_rounded,
                    label: _isLoadingRoute && _selectedHospital?.nama == rs.nama
                        ? 'Memuat...'
                        : 'Rute',
                    bgColor: const Color(0xFF1565C0),
                    onTap: () {
                      _fetchRoute(rs);
                    },
                  ),
                  const SizedBox(width: 10),

                  // Tombol Telepon
                  _buildActionButton(
                    icon: Icons.phone_rounded,
                    label: 'Telepon',
                    bgColor: const Color(0xFF2E7D32),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          title: const Text('Hubungi Fasilitas Kesehatan'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rs.nama,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.phone_rounded,
                                    size: 16,
                                    color: Color(0xFF2E7D32),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    rs.telepon,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2E7D32),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Tutup'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFFF0F0F0)),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 15),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==================== USER LOCATION DOT ====================

  Widget _buildUserLocationDot() {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF4285F4).withOpacity(0.15),
          ),
        ),
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF4285F4).withOpacity(0.25),
          ),
        ),
        CustomPaint(size: const Size(50, 50), painter: _DirectionConePainter()),
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF4285F4),
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4285F4).withOpacity(0.4),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ==================== MAP CONTROL BUTTON ====================

  Widget _buildMapControlButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, color: const Color(0xFF2D2D2D), size: 22),
      ),
    );
  }
}

// ==================== DIRECTION CONE PAINTER ====================

class _DirectionConePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.5,
        colors: [
          const Color(0xFF4285F4).withOpacity(0.4),
          const Color(0xFF4285F4).withOpacity(0.0),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: size.width / 2));

    final conePath = Path();
    conePath.moveTo(center.dx, center.dy - size.height * 0.4);
    conePath.lineTo(
      center.dx - size.width * 0.22,
      center.dy - size.height * 0.05,
    );
    conePath.arcToPoint(
      Offset(center.dx + size.width * 0.22, center.dy - size.height * 0.05),
      radius: const Radius.circular(14),
      clockwise: true,
    );
    conePath.close();
    canvas.drawPath(conePath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
