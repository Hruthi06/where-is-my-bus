// lib/main.dart
import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(const WhereIsMyBusApp());
}

/// ---------------------------------------------------------------------------
/// App Root
/// ---------------------------------------------------------------------------
class WhereIsMyBusApp extends StatelessWidget {
  const WhereIsMyBusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "WHERE'S MY BUS",
      debugShowCheckedModeBanner: false,
      theme: _buildGlassTheme(),
      home: const RootScaffold(),
    );
  }

  ThemeData _buildGlassTheme() {
    // Theme H: Glassmorphism (soft teal gradient + frosted cards)
    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: const Color(0xFF0F1720), // deep dark background
      primaryColor: const Color(0xFF3DD4C6), // teal accent
      colorScheme: base.colorScheme.copyWith(
        primary: const Color(0xFF3DD4C6),
        onPrimary: Colors.black,
        secondary: const Color(0xFF5FE7D7),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleSpacing: 0,
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.transparent,
        selectedItemColor: Color(0xFF3DD4C6),
        unselectedItemColor: Colors.white70,
        showUnselectedLabels: true,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Root scaffold with Bottom Navigation
/// ---------------------------------------------------------------------------
class RootScaffold extends StatefulWidget {
  const RootScaffold({super.key});

  @override
  State<RootScaffold> createState() => _RootScaffoldState();
}

class _RootScaffoldState extends State<RootScaffold> {
  int _index = 1; // default to Map
  final DataService _dataService = DataService();

  final List<Widget> pages = [];

  @override
  void initState() {
    super.initState();
    pages.addAll([
      HomePage(dataService: _dataService),
      LiveMapPage(dataService: _dataService),
      RoutesListPage(dataService: _dataService),
      SettingsPage(dataService: _dataService),
    ]);
    _dataService.loadRoutesFromAsset("assets/tumkur_routes.json").catchError((e) {
      // ignore - user likely to add file
      // but you can show snackbars or logs
    });
  }

  @override
  void dispose() {
    _dataService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // glass background gradient
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text("WHERE'S MY BUS", style: TextStyle(letterSpacing: 1.2)),
        backgroundColor: Colors.transparent,
      ),
      body: Stack(
        children: [
          // soft background gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF092027), Color(0xFF07202A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          pages[_index],
        ],
      ),
      bottomNavigationBar: GlassBottomNav(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Glass Bottom Navigation Widget
/// ---------------------------------------------------------------------------
class GlassBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const GlassBottomNav({required this.currentIndex, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: BottomNavigationBar(
                currentIndex: currentIndex,
                onTap: onTap,
                type: BottomNavigationBarType.fixed,
                backgroundColor: Colors.transparent,
                elevation: 0,
                items: const [
                  BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
                  BottomNavigationBarItem(icon: Icon(Icons.map), label: "Live Map"),
                  BottomNavigationBarItem(icon: Icon(Icons.view_list), label: "Routes"),
                  BottomNavigationBarItem(icon: Icon(Icons.settings), label: "Settings"),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Data Service: load routes JSON and simulate buses
/// Expected JSON (basic):
/// {
///   "routes": [
///     {
///       "id": "R1",
///       "name": "Route A",
///       "stops": [{"lat":13.34,"lng":77.10,"name":"Stop 1"}, ...],
///       "polyline": [[lat,lng],[lat,lng],...]
///     }
///   ]
/// }
/// ---------------------------------------------------------------------------
class DataService with ChangeNotifier {
  List<RouteModel> routes = [];
  bool loaded = false;

  // Simulated buses: map routeId -> list of bus positions (one moving marker)
  final Map<String, LatLng> simulatedBusPositions = {};

  Timer? _simTimer;
  int _tick = 0;

  Future<void> loadRoutesFromAsset(String assetPath) async {
    try {
      final str = await rootBundle.loadString(assetPath);
      final jsonData = json.decode(str);
      final rlist = (jsonData['routes'] as List<dynamic>? ?? <dynamic>[]);
      routes = rlist.map((e) => RouteModel.fromJson(e)).toList();
      loaded = true;

      // initialize simulated positions
      for (final r in routes) {
        if (r.polyline.isNotEmpty) {
          simulatedBusPositions[r.id] = r.polyline.first;
        } else if (r.stops.isNotEmpty) {
          simulatedBusPositions[r.id] = r.stops.first.asLatLng;
        } else {
          simulatedBusPositions[r.id] = LatLng(13.34, 77.10); // fallback
        }
      }

      _startSimulation();
      notifyListeners();
    } catch (e) {
      // fail silently but set loaded false
      loaded = false;
      rethrow;
    }
  }

  void _startSimulation() {
    _simTimer?.cancel();
    _tick = 0;
    _simTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _tick++;
      // move each simulated bus along its polyline (if available)
      for (final r in routes) {
        final poly = r.polyline;
        if (poly.isEmpty) continue;
        final idx = _tick % poly.length;
        simulatedBusPositions[r.id] = poly[idx];
      }
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    super.dispose();
  }
}

/// ---------------------------------------------------------------------------
/// Models
/// ---------------------------------------------------------------------------
class RouteModel {
  final String id;
  final String name;
  final List<StopModel> stops;
  final List<LatLng> polyline;

  RouteModel({
    required this.id,
    required this.name,
    required this.stops,
    required this.polyline,
  });

  factory RouteModel.fromJson(Map<String, dynamic> j) {
    final stopsJson = (j['stops'] as List<dynamic>?) ?? [];
    final polyJson = (j['polyline'] as List<dynamic>?) ?? [];
    return RouteModel(
      id: j['id']?.toString() ?? UniqueKey().toString(),
      name: j['name'] ?? 'Unnamed',
      stops: stopsJson.map((s) => StopModel.fromJson(s)).toList(),
      polyline: polyJson
          .map<LatLng>((p) {
            if (p is List && p.length >= 2) {
              return LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble());
            }
            if (p is Map && p.containsKey('lat')) {
              return LatLng((p['lat'] as num).toDouble(), (p['lng'] as num).toDouble());
            }
            return LatLng(13.34, 77.10);
          })
          .toList()
          .cast<LatLng>(),
    );
  }
}

class StopModel {
  final String name;
  final double lat;
  final double lng;

  StopModel({required this.name, required this.lat, required this.lng});

  LatLng get asLatLng => LatLng(lat, lng);

  factory StopModel.fromJson(Map<String, dynamic> j) {
    return StopModel(
      name: j['name'] ?? 'Stop',
      lat: (j['lat'] as num?)?.toDouble() ?? 13.34,
      lng: (j['lng'] as num?)?.toDouble() ?? 77.10,
    );
  }
}

/// ---------------------------------------------------------------------------
/// Home Page
/// ---------------------------------------------------------------------------
class HomePage extends StatelessWidget {
  final DataService dataService;
  const HomePage({required this.dataService, super.key});

  @override
  Widget build(BuildContext context) {
    return CenteredGlassScaffold(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          const SizedBox(height: 100),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0),
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Welcome back,", style: TextStyle(fontSize: 14, color: Colors.white70)),
                  const SizedBox(height: 6),
                  const Text("Find your bus in Tumkur", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _homeButton(context, Icons.map, "Live Map", () {
                        // navigate to map tab by popping and switching index on root
                        final rootState = context.findAncestorStateOfType<_RootScaffoldState>();
                        rootState?.setState(() => rootState._index = 1);
                      }),
                      _homeButton(context, Icons.view_list, "Routes", () {
                        final rootState = context.findAncestorStateOfType<_RootScaffoldState>();
                        rootState?.setState(() => rootState._index = 2);
                      }),
                      _homeButton(context, Icons.search, "Search", () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => SearchPage(dataService: dataService)));
                      }),
                      _homeButton(context, Icons.settings, "Settings", () {
                        final rootState = context.findAncestorStateOfType<_RootScaffoldState>();
                        rootState?.setState(() => rootState._index = 3);
                      }),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0),
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Quick routes", style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  FutureBuilder(
                    future: Future.value(dataService.loaded),
                    builder: (context, snap) {
                      if (!dataService.loaded) {
                        return const SizedBox(
                          height: 60,
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final list = dataService.routes;
                      if (list.isEmpty) return const Text("No routes found in JSON.");
                      return Column(
                        children: list.take(3).map((r) {
                          return ListTile(
                            dense: true,
                            onTap: () {
                              Navigator.of(context).push(MaterialPageRoute(builder: (_) => RouteDetailsPage(route: r, dataService: dataService)));
                            },
                            title: Text(r.name),
                            subtitle: Text("${r.stops.length} stops"),
                            trailing: const Icon(Icons.chevron_right),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _homeButton(BuildContext context, IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 140,
        child: GlassCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Row(children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.all(8),
              child: Icon(icon, color: Theme.of(context).colorScheme.primary),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
          ]),
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Live Map Page (flutter_map 8.x)
/// ---------------------------------------------------------------------------
class LiveMapPage extends StatefulWidget {
  final DataService dataService;
  const LiveMapPage({required this.dataService, super.key});

  @override
  State<LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends State<LiveMapPage> {
  final MapController _mapController = MapController();
  LatLng _initialCenter = LatLng(13.340881, 77.101456);
  double _zoom = 13.0;
  StreamSubscription<dynamic>? _sub;

  @override
  void initState() {
    super.initState();
    // move map to first route if exists when loaded
    widget.dataService.addListener(_onDataChanged);
  }

  void _onDataChanged() {
    if (!mounted) return;
    if (widget.dataService.routes.isNotEmpty) {
      final r = widget.dataService.routes.first;
      final center = r.polyline.isNotEmpty ? r.polyline[(r.polyline.length / 2).floor()] : (r.stops.isNotEmpty ? r.stops.first.asLatLng : _initialCenter);
      _mapController.move(center, _zoom);
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.dataService.removeListener(_onDataChanged);
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = widget.dataService;
    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0),
            child: GlassCard(
              child: Row(
                children: [
                  Expanded(child: Text("Live Map", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                  IconButton(
                    icon: const Icon(Icons.my_location),
                    onPressed: () {
                      if (ds.routes.isNotEmpty) {
                        final route = ds.routes.first;
                        final center = route.polyline.isNotEmpty ? route.polyline.first : (route.stops.isNotEmpty ? route.stops.first.asLatLng : _initialCenter);
                        _mapController.move(center, 13);
                      }
                    },
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  color: Colors.black.withOpacity(0.25),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _initialCenter,
                      initialZoom: _zoom,
                      maxZoom: 19,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
                        userAgentPackageName: "com.example.whereismybus",
                      ),
                      // polylines
                      if (ds.loaded)
                        PolylineLayer(
                          polylines: ds.routes.map((r) {
                            return Polyline(
                              points: r.polyline,
                              strokeWidth: 4.0,
                              color: Colors.blue.withOpacity(0.6),
                            );
                          }).toList(),
                        ),
                      // markers: stops
                      if (ds.loaded)
                        MarkerLayer(
                          markers: ds.routes.expand((r) {
                            return r.stops.map((s) {
                              return Marker(
                                point: s.asLatLng,
                                width: 26,
                                height: 26,
                                child: Icon(Icons.location_on, color: Colors.white.withOpacity(0.9), size: 20),
                              );
                            });
                          }).toList(),
                        ),
                      // simulated bus markers per route
                      if (ds.loaded)
                        MarkerLayer(
                          markers: ds.routes.map((r) {
                            final pos = ds.simulatedBusPositions[r.id] ?? (r.polyline.isNotEmpty ? r.polyline.first : (r.stops.isNotEmpty ? r.stops.first.asLatLng : _initialCenter));
                            return Marker(
                              point: pos,
                              width: 40,
                              height: 40,
                              child: BusMarker(),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Simple bus icon widget (frosted)
class BusMarker extends StatelessWidget {
  const BusMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.95),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Theme.of(context).colorScheme.primary.withOpacity(0.25), blurRadius: 8, spreadRadius: 1),
        ],
      ),
      child: const Center(child: Icon(Icons.directions_bus, color: Colors.black, size: 18)),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Routes List Page
/// ---------------------------------------------------------------------------
class RoutesListPage extends StatelessWidget {
  final DataService dataService;
  const RoutesListPage({required this.dataService, super.key});

  @override
  Widget build(BuildContext context) {
    return CenteredGlassScaffold(
      child: Padding(
        padding: const EdgeInsets.only(top: 100.0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0),
              child: GlassCard(
                child: Row(
                  children: [
                    Expanded(child: Text("Routes", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                    Text(DateFormat.yMMMd().format(DateTime.now()), style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    color: Colors.black.withOpacity(0.20),
                    child: AnimatedBuilder(
                      animation: dataService,
                      builder: (context, child) {
                        if (!dataService.loaded) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final list = dataService.routes;
                        if (list.isEmpty) return const Center(child: Text("No routes found"));
                        return ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.all(12),
                          itemBuilder: (context, i) {
                            final r = list[i];
                            return ListTile(
                              tileColor: Colors.white.withOpacity(0.03),
                              title: Text(r.name),
                              subtitle: Text("${r.stops.length} stops"),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.of(context).push(MaterialPageRoute(builder: (_) => RouteDetailsPage(route: r, dataService: dataService)));
                              },
                            );
                          },
                          separatorBuilder: (_, __) => const Divider(height: 12, color: Colors.white12),
                          itemCount: list.length,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Route Details Page
/// ---------------------------------------------------------------------------
class RouteDetailsPage extends StatelessWidget {
  final RouteModel route;
  final DataService dataService;
  const RouteDetailsPage({required this.route, required this.dataService, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(route.name)),
      body: CenteredGlassScaffold(
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: Column(
            children: [
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(route.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    Text("${route.stops.length} stops • ${route.polyline.length} points"),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => RouteMapPreviewPage(route: route, dataService: dataService)));
                      },
                      icon: const Icon(Icons.map),
                      label: const Text("Open on map"),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GlassCard(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemBuilder: (_, i) {
                      final s = route.stops[i];
                      return ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(s.name),
                        subtitle: Text("${s.lat.toStringAsFixed(4)}, ${s.lng.toStringAsFixed(4)}"),
                      );
                    },
                    separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                    itemCount: route.stops.length,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// small preview map for route
class RouteMapPreviewPage extends StatelessWidget {
  final RouteModel route;
  final DataService dataService;
  const RouteMapPreviewPage({required this.route, required this.dataService, super.key});

  @override
  Widget build(BuildContext context) {
    final center = route.polyline.isNotEmpty ? route.polyline[(route.polyline.length / 2).floor()] : (route.stops.isNotEmpty ? route.stops.first.asLatLng : LatLng(13.34, 77.10));
    final mapCtrl = MapController();
    return Scaffold(
      appBar: AppBar(title: Text(route.name)),
      body: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: FlutterMap(
          mapController: mapCtrl,
          options: MapOptions(initialCenter: center, initialZoom: 13),
          children: [
            TileLayer(urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png", userAgentPackageName: "com.example.whereismybus"),
            if (route.polyline.isNotEmpty)
              PolylineLayer(polylines: [
                Polyline(points: route.polyline, color: Theme.of(context).colorScheme.primary.withOpacity(0.8), strokeWidth: 5),
              ]),
            if (route.stops.isNotEmpty)
              MarkerLayer(
                markers: route.stops.map((s) => Marker(point: s.asLatLng, width: 30, height: 30, child: const Icon(Icons.location_on))).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Search Page
/// ---------------------------------------------------------------------------
class SearchPage extends StatefulWidget {
  final DataService dataService;
  const SearchPage({required this.dataService, super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String query = "";

  @override
  Widget build(BuildContext context) {
    final items = widget.dataService.routes.where((r) => r.name.toLowerCase().contains(query.toLowerCase())).toList();
    return Scaffold(
      appBar: AppBar(title: const Text("Search routes")),
      body: CenteredGlassScaffold(
        child: Column(
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18.0),
              child: GlassCard(
                child: TextField(
                  decoration: const InputDecoration(hintText: "Search route by name", border: InputBorder.none),
                  onChanged: (v) => setState(() => query = v),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    color: Colors.black.withOpacity(0.2),
                    child: ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final r = items[i];
                        return ListTile(
                          title: Text(r.name),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => RouteDetailsPage(route: r, dataService: widget.dataService))),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Settings Page
/// ---------------------------------------------------------------------------
class SettingsPage extends StatelessWidget {
  final DataService dataService;
  const SettingsPage({required this.dataService, super.key});

  @override
  Widget build(BuildContext context) {
    return CenteredGlassScaffold(
      child: Padding(
        padding: const EdgeInsets.only(top: 100.0, left: 18, right: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Settings", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    title: const Text("Simulated realtime"),
                    value: true,
                    onChanged: (v) {
                      // Keeping simulation always on in this sample
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Simulation toggling is not implemented in this sample.")));
                    },
                  ),
                  ListTile(
                    title: const Text("About"),
                    subtitle: const Text("Where's My Bus — Tumkur sample"),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Reusable Glass Card & CenteredScaffold
/// ---------------------------------------------------------------------------
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const GlassCard({required this.child, this.padding = const EdgeInsets.all(12), this.radius = 14, super.key});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withOpacity(0.04)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class CenteredGlassScaffold extends StatelessWidget {
  final Widget child;
  const CenteredGlassScaffold({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: child,
      ),
    );
  }
}
