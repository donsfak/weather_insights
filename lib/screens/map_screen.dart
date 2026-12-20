import '../l10n/weather_format.dart';
import '../services/precipitation_service.dart';
import '../l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../services/config.dart';
import '../managers/settings_manager.dart';
import '../services/weather_service.dart';
import '../models/weather_model.dart';
import 'dart:async';
import 'dart:ui';
import '../widgets/map_timeline_control.dart';
import '../widgets/precipitation_overlay.dart';
import '../widgets/precipitation_legend.dart';

class MapScreen extends StatefulWidget {
  final LatLng? initialLocation;

  const MapScreen({super.key, this.initialLocation});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  LatLng _center = const LatLng(5.4164, -4.0083); // Default to Abidjan
  LatLng? _userLocation;
  WeatherModel? _weather;
  final WeatherService _weatherService = WeatherService();
  String Function(AppLocalizations) _locationStatus = (t) => t.locating;
  bool _isLocationLoading = true;

  // Forecasting
  final _radar = PrecipitationService();
  List<PrecipitationFrame>? _frames;
  int _index = 0;
  Future<void> _loadRadar() async {
    List<PrecipitationFrame> frames;
    try {
      frames = await _radar.fetchFrames().timeout(const Duration(seconds: 12));
    } catch (_) {
      frames = [];
    }
    if (!mounted) return;
    setState(() {
      _frames = frames;
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final last = frames.lastIndexWhere((frame) => frame.timestamp <= now);
      _index = last < 0 ? 0 : last;
    });
  }

  bool _isPlaying = false;
  Timer? _animationTimer;

  // Layer Control
  String _currentLayer = 'precipitation'; // precipitation, temp_new
  static const _api = WeatherApi.configured;

  @override
  void initState() {
    super.initState();
    _loadRadar();
    if (widget.initialLocation != null) {
      _center = widget.initialLocation!;
      _userLocation = widget.initialLocation; // Treat as user loc for now
      _locationStatus = (t) => t.selectedCity;
      _isLocationLoading = false;
      _fetchWeatherForLocation(_center);
    } else {
      _requestLocationPermission();
    }
  }

  Future<void> _requestLocationPermission() async {
    try {
      bool serviceEnabled;
      LocationPermission permission;

      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _locationStatus = (t) => t.gpsOff;
          _isLocationLoading = false;
        });
        debugPrint('[MAP] Location services are disabled');
        return;
      }

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          setState(() {
            _locationStatus = (t) => t.gpsDenied;
            _isLocationLoading = false;
          });
          debugPrint('[MAP] Location permission denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locationStatus = (t) => t.gpsSettings;
          _isLocationLoading = false;
        });
        debugPrint('[MAP] Location permission denied forever');
        return;
      }

      await _getUserLocation();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _locationStatus = (t) => t.gpsError;
        _isLocationLoading = false;
      });
      debugPrint('[MAP] Permission error: $e');
    }
  }

  @override
  void dispose() {
    _animationTimer?.cancel();
    _radar.client.close();
    _weatherService.client.close();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _getUserLocation() async {
    try {
      debugPrint('[MAP] Requesting current position...');

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      if (!mounted) return;
      setState(() {
        _userLocation = LatLng(position.latitude, position.longitude);
        _center = _userLocation!;
        _locationStatus = (t) => t.located;
        _isLocationLoading = false;
      });

      // Move map to user location with animation
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _mapController.move(_center, 13.0);
      });

      _fetchWeatherForLocation(_center);
    } catch (e) {
      debugPrint('[MAP] Error getting location: $e');
      if (!mounted) return;
      setState(() {
        _locationStatus = (t) => t.gpsError;
        _isLocationLoading = false;
        // Use default location (Abidjan)
        _center = const LatLng(5.4164, -4.0083);
      });
      _mapController.move(_center, 11.0);
      _fetchWeatherForLocation(_center);
    }
  }

  Future<void> _fetchWeatherForLocation(LatLng location) async {
    if (!_api.available) return;
    try {
      final weather = await _weatherService.fetchWeatherByCoords(
        location.latitude,
        location.longitude,
      );
      if (mounted && weather != null && weather.daily.isNotEmpty) {
        setState(() => _weather = weather);
      }
    } catch (_) {
      // Map tiles are independent of the optional forecast.
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final frames = _frames;
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 10.0,
              onTap: (tapPosition, point) {
                _fetchWeatherForLocation(point);
              },
            ),
            children: [
              // Dark Base Map (CartoDB Dark Matter)
              TileLayer(
                urlTemplate:
                    'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'app.weatherinsights.mobile',
                tileProvider: NetworkTileProvider(),
              ),
              if (_currentLayer != 'temp_new' &&
                  frames != null &&
                  frames.isNotEmpty)
                PrecipitationOverlay(
                  frames: frames,
                  currentFrameIndex: _currentLayer == 'radar'
                      ? frames.length - 1
                      : _index,
                ),
              // Temperature layer (fallback)
              if (_currentLayer == 'temp_new')
                TileLayer(
                  urlTemplate: _api.tiles,
                  userAgentPackageName: 'app.weatherinsights.mobile',
                ),
              // User location marker
              if (_userLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _userLocation!,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              // Saved locations markers
              MarkerLayer(markers: _buildSavedLocationMarkers()),
            ],
          ),

          // Close button (top left)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            child: _buildGlassButton(
              icon: Icons.close,
              onPressed: () => Navigator.pop(context),
            ),
          ),

          // Layer Control (top right)
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            right: 16,
            child: Column(
              children: [
                _buildGlassButton(
                  icon: Icons.layers,
                  onPressed: () {
                    setState(() {
                      _animationTimer?.cancel();
                      _isPlaying = false;
                      if (_currentLayer == 'precipitation') {
                        _currentLayer = !_api.available ? 'radar' : 'temp_new';
                      } else if (_currentLayer == 'temp_new') {
                        _currentLayer = 'radar';
                      } else {
                        _currentLayer = 'precipitation';
                      }
                    });

                    String layerName = t.precipitation;
                    if (_currentLayer == 'temp_new') {
                      layerName = t.temperature;
                    } else if (_currentLayer == 'radar') {
                      layerName = '${t.radar} · RainViewer';
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(layerName),
                        duration: const Duration(milliseconds: 1000),
                        backgroundColor: Colors.black87,
                        behavior: SnackBarBehavior.floating,
                        margin: const EdgeInsets.only(
                          bottom: 120,
                          left: 20,
                          right: 20,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildGlassButton(
                  icon: Icons.my_location,
                  onPressed: _userLocation != null
                      ? () {
                          _mapController.move(_userLocation!, 12.0);
                          _fetchWeatherForLocation(_userLocation!);
                        }
                      : null,
                ),
                const SizedBox(height: 8),
                _buildGlassButton(
                  icon: Icons.add,
                  onPressed: () {
                    _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom + 1,
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildGlassButton(
                  icon: Icons.remove,
                  onPressed: () {
                    _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom - 1,
                    );
                  },
                ),
              ],
            ),
          ),

          // Weather info card (top center)
          if (_weather != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 16,
              left: 80,
              right: 80,
              child: _buildWeatherCard(isDarkMode),
            ),

          // Precipitation Legend (Top Right, below layers button)
          if (_currentLayer == 'precipitation')
            Positioned(
              top: MediaQuery.of(context).padding.top + 260,
              right: 16,
              child: const PrecipitationLegend(),
            ),
          Positioned(
            bottom: MediaQuery.paddingOf(context).bottom + 12,
            left: 16,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                if (_isLocationLoading || _userLocation == null)
                  _caption(_locationStatus(t)),
                if (_currentLayer != 'temp_new' &&
                    (frames == null || frames.isEmpty))
                  _caption(
                    frames == null ? t.radarLoading : t.radarUnavailable,
                  ),
                if (_currentLayer == 'precipitation' &&
                    frames != null &&
                    frames.isNotEmpty)
                  MapTimelineControl(
                    frames: frames,
                    index: _index,
                    isPlaying: _isPlaying,
                    onChanged: (value) {
                      _animationTimer?.cancel();
                      setState(() {
                        _index = value;
                        _isPlaying = false;
                      });
                    },
                    onPlayPause: _togglePlay,
                  ),
                _caption('© OpenStreetMap · CARTO · RainViewer'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _caption(String message) => DecoratedBox(
    decoration: BoxDecoration(
      color: Colors.black87,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    ),
  );

  Widget _buildGlassButton({required IconData icon, VoidCallback? onPressed}) {
    final t = AppLocalizations.of(context)!;
    final tooltip = icon == Icons.layers
        ? t.layers
        : icon == Icons.add
        ? t.zoomIn
        : icon == Icons.remove
        ? t.zoomOut
        : icon == Icons.my_location
        ? t.recenter
        : MaterialLocalizations.of(context).closeButtonTooltip;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: IconButton(
            tooltip: tooltip,
            icon: Icon(icon, color: Colors.white),
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }

  Widget _buildWeatherCard(bool isDarkMode) {
    final temp = SettingsManager().convertTemp(
      _weather!.current?.temp ?? _weather!.daily.first.temp,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.3),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Colors.white.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${temp.toStringAsFixed(0)}${SettingsManager().tempUnit}',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                weatherCondition(
                  _weather!.current?.icon ?? _weather!.daily.first.icon,
                  AppLocalizations.of(context)!,
                ).$1,
                color: Colors.white,
                size: 28,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _weather!.city,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Marker> _buildSavedLocationMarkers() {
    final savedLocations = SettingsManager().savedLocations.value;
    return savedLocations.map((cityName) {
      final coords = _getCityCoordinates(cityName);
      return Marker(
        point: coords,
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () {
            _mapController.move(coords, 12.0);
            _fetchWeatherForLocation(coords);
          },
          child: const Icon(Icons.location_pin, color: Colors.red, size: 40),
        ),
      );
    }).toList();
  }

  LatLng _getCityCoordinates(String cityName) {
    // Mock coordinates - in real app, use geocoding API
    final Map<String, LatLng> cityCoords = {
      'New York': const LatLng(40.7128, -74.0060),
      'London': const LatLng(51.5074, -0.1278),
      'Paris': const LatLng(48.8566, 2.3522),
      'Tokyo': const LatLng(35.6762, 139.6503),
      'Abidjan': const LatLng(5.3600, -4.0083),
      'Abobo': const LatLng(5.4164, -4.0211),
    };
    return cityCoords[cityName] ?? const LatLng(0, 0);
  }

  void _togglePlay() {
    setState(() {
      _isPlaying = !_isPlaying;
      if (_isPlaying) {
        _startAnimation();
      } else {
        _animationTimer?.cancel();
      }
    });
  }

  void _startAnimation() {
    _animationTimer?.cancel();
    _animationTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (mounted && _frames != null && _frames!.isNotEmpty) {
        setState(() => _index = (_index + 1) % _frames!.length);
      }
    });
  }
}
