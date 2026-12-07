import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../config/app_config.dart';
import '../services/location_service.dart';

class MapPickerResult {
  final LatLng coordinates;
  final String address;

  const MapPickerResult({
    required this.coordinates,
    required this.address,
  });
}

class MapPickerScreen extends StatefulWidget {
  final LatLng? initialCoordinates;
  final String? initialAddress;

  const MapPickerScreen({
    super.key,
    this.initialCoordinates,
    this.initialAddress,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final _locationService = LocationService();
  final _mapController = MapController();
  final _searchCtrl = TextEditingController();

  late LatLng _selected;
  String _address = 'Tap on map or drag pin to pick delivery address';
  bool _loadingAddress = false;
  List<LocationResult> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _selected = widget.initialCoordinates ?? LocationService.defaultCenter;
    if (widget.initialAddress != null && widget.initialAddress!.isNotEmpty) {
      _address = widget.initialAddress!;
    } else {
      _initLocation();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    setState(() => _loadingAddress = true);
    final current = await _locationService.getCurrentLatLng();
    if (!mounted) return;
    _selected = current;
    _mapController.move(_selected, 15);
    await _resolveAddress(_selected);
  }

  Future<void> _resolveAddress(LatLng point) async {
    setState(() {
      _selected = point;
      _loadingAddress = true;
    });
    final resolved = await _locationService.reverseGeocode(point);
    if (!mounted) return;
    setState(() {
      _address = resolved;
      _loadingAddress = false;
    });
  }

  Future<void> _search() async {
    final q = _searchCtrl.text.trim();
    if (q.length < 3) return;
    setState(() => _loadingAddress = true);
    final results = await _locationService.searchAddress(q);
    if (!mounted) return;
    setState(() {
      _searchResults = results;
      _loadingAddress = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Delivery Location (OSM)'),
        actions: [
          IconButton(
            tooltip: 'Use Current GPS',
            onPressed: _initLocation,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selected,
              initialZoom: 14.5,
              onTap: (_, point) => _resolveAddress(point),
            ),
            children: [
              TileLayer(
                urlTemplate: AppConfig.osmTileUrl,
                userAgentPackageName: AppConfig.osmUserAgent,
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: _selected,
                    width: 48,
                    height: 48,
                    child: const Icon(
                      Icons.location_pin,
                      color: Colors.red,
                      size: 46,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Column(
              children: [
                Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(14),
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                      hintText: 'Search area, street, or city...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: _search,
                        icon: const Icon(Icons.arrow_forward),
                      ),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                if (_searchResults.isNotEmpty)
                  Card(
                    margin: const EdgeInsets.only(top: 6),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 190),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: _searchResults.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final r = _searchResults[i];
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.place_outlined),
                            title: Text(
                              r.address,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () {
                              setState(() {
                                _selected = r.coordinates;
                                _address = r.address;
                                _searchResults = [];
                              });
                              _mapController.move(_selected, 15.5);
                            },
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 16,
            child: SafeArea(
              child: Card(
                elevation: 6,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.map_outlined, color: Colors.teal),
                          const SizedBox(width: 8),
                          const Text(
                            'OpenStreetMap Selected Address',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          if (_loadingAddress)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _address,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => Navigator.pop(
                          context,
                          MapPickerResult(
                            coordinates: _selected,
                            address: _address,
                          ),
                        ),
                        icon: const Icon(Icons.check),
                        label: const Text('Confirm Delivery Location'),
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
