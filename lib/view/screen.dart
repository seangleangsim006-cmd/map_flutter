import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:math' show cos, sqrt, asin;
import 'dart:convert';
import 'dart:async';
import 'package:http/http.dart' as http;
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

/* =========================
   SHOP MODEL
========================= */
class Shop {
  final String id;
  final String name;
  final String address;
  final LatLng location;
  final String type;
  final String image;
  final double rating;

  Shop({
    required this.id,
    required this.name,
    required this.address,
    required this.location,
    required this.type,
    required this.image,
    required this.rating,
  });
}

/* =========================
   PROVIDER
========================= */
class SelectPaymentProvider extends ChangeNotifier {
  String _selectedAddress = "";
  LatLng? _selectedLatLng;
  Shop? _selectedShop;
  double _distanceToShop = 0.0;
  int _deliveryTime = 0;

  String get selectedAddress => _selectedAddress;
  LatLng? get selectedLatLng => _selectedLatLng;
  Shop? get selectedShop => _selectedShop;
  double get distanceToShop => _distanceToShop;
  int get deliveryTime => _deliveryTime;

  void setSelectedAddress(String address) {
    _selectedAddress = address;
    notifyListeners();
  }

  void setSelectedLatLng(LatLng? latLng) {
    _selectedLatLng = latLng;
    notifyListeners();
  }

  void setSelectedShop(Shop? shop) {
    _selectedShop = shop;
    notifyListeners();
  }

  void setDistanceToShop(double distance) {
    _distanceToShop = distance;
    notifyListeners();
  }

  void setDeliveryTime(int time) {
    _deliveryTime = time;
    notifyListeners();
  }

  final List<Shop> shops = [
    Shop(
      id: '1',
      name: 'Central Market Store',
      address: 'St 130, Phnom Penh',
      location: LatLng(11.5614, 104.9224),
      type: 'Supermarket',
      image: '🏪',
      rating: 4.5,
    ),
    Shop(
      id: '2',
      name: 'Royal Plaza Shop',
      address: 'St 154, Phnom Penh',
      location: LatLng(11.5534, 104.9312),
      type: 'Mall',
      image: '🏬',
      rating: 4.7,
    ),
    Shop(
      id: '3',
      name: 'Riverside Market',
      address: 'Sisowath Quay, Phnom Penh',
      location: LatLng(11.5689, 104.9289),
      type: 'Market',
      image: '🛒',
      rating: 4.3,
    ),
    Shop(
      id: '4',
      name: 'Downtown Store',
      address: 'St 63, Phnom Penh',
      location: LatLng(11.5498, 104.9201),
      type: 'Store',
      image: '🏪',
      rating: 4.6,
    ),
  ];

  double calculateDistance(LatLng from, LatLng to) {
    var p = 0.017453292519943295;
    var c = cos;
    var a = 0.5 -
        c((to.latitude - from.latitude) * p) / 2 +
        c(from.latitude * p) *
            c(to.latitude * p) *
            (1 - c((to.longitude - from.longitude) * p)) /
            2;
    return 12742 * asin(sqrt(a));
  }

  Shop? findNearestShop(LatLng userLocation) {
    if (shops.isEmpty) return null;
    Shop? nearest;
    double minDistance = double.infinity;
    for (var shop in shops) {
      double distance = calculateDistance(userLocation, shop.location);
      if (distance < minDistance) {
        minDistance = distance;
        nearest = shop;
      }
    }
    _distanceToShop = minDistance;
    notifyListeners();
    return nearest;
  }

  List<Map<String, dynamic>> getShopsWithDistance(LatLng userLocation) {
    List<Map<String, dynamic>> shopsWithDistance = shops.map((shop) {
      double distance = calculateDistance(userLocation, shop.location);
      return {'shop': shop, 'distance': distance};
    }).toList();
    shopsWithDistance.sort((a, b) =>
        (a['distance'] as double).compareTo(b['distance'] as double));
    return shopsWithDistance;
  }
}

/* =========================
   CONFIRM ORDER PAGE
========================= */
class ConfirmOrder extends StatelessWidget {
  const ConfirmOrder({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text("Confirm Order",
            style: TextStyle(fontWeight: FontWeight.w600)),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.of(context).pop(),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(20, 24, 20, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.blue[700]!, Colors.blue[500]!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.location_on, color: Colors.white, size: 28),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Delivery Address",
                            style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        SizedBox(height: 4),
                        Text("Select your delivery location",
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.9))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Consumer<SelectPaymentProvider>(
                    builder: (context, provider, _) {
                      bool hasAddress = provider.selectedAddress.isNotEmpty;
                      return GestureDetector(
                        onTap: () async {
                          final result = await Navigator.of(context)
                              .push<Map<String, dynamic>>(
                            PageRouteBuilder(
                              pageBuilder: (_, __, ___) =>
                                  ChangeNotifierProvider.value(
                                value: provider,
                                child: LocationPicker(),
                              ),
                              transitionsBuilder: (_, animation, __, child) =>
                                  SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(1, 0),
                                  end: Offset.zero,
                                ).animate(CurvedAnimation(
                                    parent: animation,
                                    curve: Curves.easeInOut)),
                                child: child,
                              ),
                              transitionDuration: Duration(milliseconds: 300),
                            ),
                          );
                          if (result != null) {
                            provider.setSelectedAddress(result["address"]);
                            provider.setSelectedLatLng(
                                LatLng(result["lat"], result["lng"]));
                            provider.setSelectedShop(result["shop"]);
                            provider.setDistanceToShop(
                                result["distance"] ?? 0.0);
                            provider.setDeliveryTime(result["duration"] ?? 0);
                          }
                        },
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 300),
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: hasAddress
                                  ? Colors.blue[700]!
                                  : Colors.grey[300]!,
                              width: hasAddress ? 2 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                blurRadius: hasAddress ? 12 : 8,
                                offset: Offset(0, 4),
                                color: Colors.black.withOpacity(
                                    hasAddress ? 0.15 : 0.08),
                              )
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: hasAddress
                                      ? Colors.blue[50]
                                      : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  hasAddress
                                      ? Icons.check_circle
                                      : Icons.add_location,
                                  color: hasAddress
                                      ? Colors.blue[700]
                                      : Colors.grey[600],
                                  size: 24,
                                ),
                              ),
                              SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      hasAddress
                                          ? "Delivery Location"
                                          : "Add Address",
                                      style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey[600]),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      hasAddress
                                          ? provider.selectedAddress
                                          : "Tap to select your delivery address",
                                      style: TextStyle(
                                        fontSize: hasAddress ? 15 : 16,
                                        fontWeight: hasAddress
                                            ? FontWeight.w500
                                            : FontWeight.w400,
                                        color: hasAddress
                                            ? Colors.black87
                                            : Colors.grey[500],
                                      ),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.arrow_forward_ios,
                                  size: 18, color: Colors.grey[400]),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  Consumer<SelectPaymentProvider>(
                    builder: (context, provider, _) {
                      if (provider.selectedShop == null)
                        return SizedBox.shrink();
                      Shop shop = provider.selectedShop!;
                      double distance = provider.distanceToShop;
                      int deliveryTime = provider.deliveryTime > 0
                          ? provider.deliveryTime
                          : (distance * 5).ceil();
                      return Container(
                        margin: EdgeInsets.only(top: 16),
                        padding: EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.green[200]!),
                          boxShadow: [
                            BoxShadow(
                                blurRadius: 8,
                                offset: Offset(0, 2),
                                color: Colors.black.withOpacity(0.05))
                          ],
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                      color: Colors.green[50],
                                      borderRadius: BorderRadius.circular(8)),
                                  child: Text(shop.image,
                                      style: TextStyle(fontSize: 24)),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(shop.name,
                                          style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600)),
                                      Row(
                                        children: [
                                          Icon(Icons.star,
                                              size: 16, color: Colors.amber),
                                          SizedBox(width: 4),
                                          Text('${shop.rating}',
                                              style: TextStyle(
                                                  color: Colors.grey[600])),
                                          SizedBox(width: 12),
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                                color: Colors.blue[50],
                                                borderRadius:
                                                    BorderRadius.circular(4)),
                                            child: Text(shop.type,
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.blue[700])),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 12),
                            Divider(),
                            SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Icon(Icons.route,
                                          size: 20, color: Colors.blue[700]),
                                      SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Distance',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600])),
                                          Text(
                                              '${distance.toStringAsFixed(1)} km',
                                              style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.blue[700])),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                    width: 1,
                                    height: 40,
                                    color: Colors.grey[300]),
                                Expanded(
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      Icon(Icons.schedule,
                                          size: 20, color: Colors.green[700]),
                                      SizedBox(width: 8),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text('Est. Time',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[600])),
                                          Text('$deliveryTime min',
                                              style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.green[700])),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  Consumer<SelectPaymentProvider>(
                    builder: (context, provider, _) {
                      if (provider.selectedLatLng == null)
                        return SizedBox.shrink();
                      return Container(
                        margin: EdgeInsets.only(top: 16),
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: GoogleMap(
                          initialCameraPosition: CameraPosition(
                              target: provider.selectedLatLng!, zoom: 13),
                          markers: {
                            Marker(
                              markerId: MarkerId("selected"),
                              position: provider.selectedLatLng!,
                              icon: BitmapDescriptor.defaultMarkerWithHue(
                                  BitmapDescriptor.hueBlue),
                            ),
                            if (provider.selectedShop != null)
                              Marker(
                                markerId: MarkerId("shop"),
                                position: provider.selectedShop!.location,
                                icon: BitmapDescriptor.defaultMarkerWithHue(
                                    BitmapDescriptor.hueGreen),
                              ),
                          },
                          zoomControlsEnabled: false,
                          myLocationButtonEnabled: false,
                          mapToolbarEnabled: false,
                          scrollGesturesEnabled: false,
                          zoomGesturesEnabled: false,
                          tiltGesturesEnabled: false,
                          rotateGesturesEnabled: false,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Consumer<SelectPaymentProvider>(
        builder: (context, provider, _) {
          bool hasAddress = provider.selectedAddress.isNotEmpty;
          return Container(
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                    blurRadius: 10,
                    offset: Offset(0, -4),
                    color: Colors.black.withOpacity(0.05))
              ],
            ),
            child: ElevatedButton(
              onPressed: hasAddress ? () {} : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue[700],
                disabledBackgroundColor: Colors.grey[300],
                padding: EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: Text(
                "Continue to Payment",
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: hasAddress ? Colors.white : Colors.grey[500]),
              ),
            ),
          );
        },
      ),
    );
  }
}

/* =========================
   LOCATION PICKER PAGE  
   with Real-Time Tracking
========================= */
class LocationPicker extends StatefulWidget {
  const LocationPicker({super.key});

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  late GoogleMapController mapController;
  LatLng selectedPoint = LatLng(11.5564, 104.9282);
  String address = "Loading location...";
  bool isLoading = false;
  bool isLoadingCurrentLocation = false;
  bool isLoadingRoute = false;
  bool showNearbyShops = false;

  // ✅ NEW: tracking state
  bool isTracking = false;
  StreamSubscription<Position>? _locationSubscription;

  TextEditingController searchController = TextEditingController();
  Set<Marker> markers = {};
  Set<Polyline> polylines = {};
  Shop? nearestShop;
  List<Map<String, dynamic>> nearbyShops = [];
  List<LatLng> routeCoordinates = [];
  double routeDistance = 0.0;
  int routeDuration = 0;

  final String googleApiKey = "YOUR_API_KEY_HERE";

  SelectPaymentProvider get _provider => context.read<SelectPaymentProvider>();

  // ✅ Location stream settings — adjust for battery vs accuracy tradeoff
  final LocationSettings _locationSettings = AndroidSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 10, // Only update when moved 10 metres
    intervalDuration: const Duration(seconds: 5),
  );

  @override
  void initState() {
    super.initState();
    _initializeWithRealLocation();
  }

  /// On open: request permission then start tracking immediately
  Future<void> _initializeWithRealLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      // Jump to current position first
      try {
        Position position = await Geolocator.getCurrentPosition(
          locationSettings: LocationSettings(accuracy: LocationAccuracy.high),
        );
        LatLng currentLocation =
            LatLng(position.latitude, position.longitude);
        selectedPoint = currentLocation;

        // Move camera to real location
        await _updateLocation(currentLocation, moveCamera: true);

        // Start continuous tracking
        _startTracking();
      } catch (e) {
        // Fall back to default Phnom Penh location
        await _updateLocation(selectedPoint);
      }
    } else {
      // No permission — load default location
      await _updateLocation(selectedPoint);
    }
  }

  /// ✅ Start real-time location stream
  void _startTracking() {
    setState(() => isTracking = true);

    _locationSubscription =
        Geolocator.getPositionStream(locationSettings: _locationSettings)
            .listen((Position position) async {
      if (!mounted) return;

      LatLng newLocation = LatLng(position.latitude, position.longitude);

      // Only update if moved meaningfully (distanceFilter handles this,
      // but double-check to avoid unnecessary route refetches)
      double moved = _provider.calculateDistance(selectedPoint, newLocation);
      if (moved < 0.01) return; // less than 10m — skip

      setState(() => selectedPoint = newLocation);

      // Update address + route silently (no full loading overlay)
      await _getAddress(newLocation);
      _findNearbyShops(newLocation);

      if (nearestShop != null) {
        await _getDirections(newLocation, nearestShop!.location);
      } else {
        _updateMarkersWithRoute();
      }

      // Follow the user on the map while tracking
      try {
        mapController.animateCamera(
          CameraUpdate.newLatLng(newLocation),
        );
      } catch (_) {}
    });
  }

  /// ✅ Stop tracking stream
  void _stopTracking() {
    _locationSubscription?.cancel();
    _locationSubscription = null;
    setState(() => isTracking = false);
  }

  /// ✅ Toggle tracking on/off
  void _toggleTracking() {
    if (isTracking) {
      _stopTracking();
    } else {
      _startTracking();
    }
  }

  void _onMapCreated(GoogleMapController controller) {
    mapController = controller;
  }

  Future<void> _updateLocation(LatLng position,
      {bool moveCamera = false}) async {
    setState(() {
      selectedPoint = position;
      isLoadingRoute = true;
    });

    await _getAddress(position);
    _findNearbyShops(position);

    if (nearestShop != null) {
      await _getDirections(position, nearestShop!.location);
    } else {
      _updateMarkers();
    }

    setState(() => isLoadingRoute = false);

    if (moveCamera) {
      try {
        mapController.animateCamera(
          CameraUpdate.newLatLngZoom(position, 15),
        );
      } catch (_) {}
    }
  }

  Future<void> _getDirections(LatLng origin, LatLng destination) async {
    String url = 'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${origin.latitude},${origin.longitude}'
        '&destination=${destination.latitude},${destination.longitude}'
        '&mode=driving'
        '&key=$googleApiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'OK') {
          String encodedPolyline =
              data['routes'][0]['overview_polyline']['points'];
          List<PointLatLng> result =
              PolylinePoints.decodePolyline(encodedPolyline);
          routeCoordinates =
              result.map((p) => LatLng(p.latitude, p.longitude)).toList();
          routeDistance =
              data['routes'][0]['legs'][0]['distance']['value'] / 1000;
          routeDuration =
              data['routes'][0]['legs'][0]['duration']['value'] ~/ 60;
          _updateMarkersWithRoute();
          _fitBoundsToRoute();
        } else if (data['status'] == 'REQUEST_DENIED') {
          _showApiError();
          _fallbackToStraightLine(origin, destination);
        } else {
          _fallbackToStraightLine(origin, destination);
        }
      } else {
        _fallbackToStraightLine(origin, destination);
      }
    } catch (e) {
      _fallbackToStraightLine(origin, destination);
    }
  }

  void _fallbackToStraightLine(LatLng origin, LatLng destination) {
    routeCoordinates = [origin, destination];
    routeDistance = _provider.calculateDistance(origin, destination);
    routeDuration = (routeDistance * 5).ceil();
    _updateMarkersWithRoute();
  }

  void _showApiError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(Icons.warning, color: Colors.white),
          SizedBox(width: 8),
          Expanded(
              child: Text(
                  'Please enable Directions API in Google Cloud Console')),
        ]),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 5),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _updateMarkersWithRoute() {
    Set<Marker> newMarkers = {
      Marker(
        markerId: MarkerId("selected"),
        position: selectedPoint,
        draggable: !isTracking, // ✅ Disable drag while tracking
        icon: BitmapDescriptor.defaultMarkerWithHue(
          isTracking
              ? BitmapDescriptor.hueBlue   // solid blue when tracking
              : BitmapDescriptor.hueAzure, // lighter when manual
        ),
        infoWindow: InfoWindow(
            title: isTracking ? "📍 Live Location" : "Your Location"),
        onDragEnd: isTracking
            ? null
            : (newPosition) => _updateLocation(newPosition),
      ),
    };

    for (var shop in _provider.shops) {
      bool isNearest = shop == nearestShop;
      newMarkers.add(Marker(
        markerId: MarkerId(shop.id),
        position: shop.location,
        icon: BitmapDescriptor.defaultMarkerWithHue(
          isNearest ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueOrange,
        ),
        infoWindow: InfoWindow(
          title: shop.name,
          snippet: isNearest ? '⭐ Nearest Shop' : shop.type,
        ),
        onTap: () => _showShopDetails(shop),
      ));
    }

    if (nearestShop != null && routeCoordinates.length >= 2) {
      polylines = {
        Polyline(
          polylineId: PolylineId("route_border"),
          points: routeCoordinates,
          color: Colors.white,
          width: 8,
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
        ),
        Polyline(
          polylineId: PolylineId("route"),
          points: routeCoordinates,
          color: Color(0xFF4285F4),
          width: 5,
          jointType: JointType.round,
          startCap: Cap.roundCap,
          endCap: Cap.roundCap,
          patterns: routeCoordinates.length == 2
              ? [PatternItem.dash(10), PatternItem.gap(5)]
              : [],
        ),
      };
    }

    setState(() => markers = newMarkers);
  }

  void _fitBoundsToRoute() {
    if (routeCoordinates.length < 2) return;
    LatLngBounds bounds = _createBounds(routeCoordinates);
    Future.delayed(Duration(milliseconds: 300), () {
      try {
        mapController.animateCamera(CameraUpdate.newLatLngBounds(bounds, 80));
      } catch (_) {}
    });
  }

  LatLngBounds _createBounds(List<LatLng> positions) {
    double south = positions.first.latitude;
    double west = positions.first.longitude;
    double north = positions.first.latitude;
    double east = positions.first.longitude;
    for (LatLng pos in positions) {
      if (pos.latitude < south) south = pos.latitude;
      if (pos.longitude < west) west = pos.longitude;
      if (pos.latitude > north) north = pos.latitude;
      if (pos.longitude > east) east = pos.longitude;
    }
    return LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );
  }

  void _updateMarkers() {
    Set<Marker> newMarkers = {
      Marker(
        markerId: MarkerId("selected"),
        position: selectedPoint,
        draggable: !isTracking,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: InfoWindow(title: "Your Location"),
        onDragEnd: isTracking
            ? null
            : (newPosition) => _updateLocation(newPosition),
      ),
    };
    for (var shop in _provider.shops) {
      newMarkers.add(Marker(
        markerId: MarkerId(shop.id),
        position: shop.location,
        icon:
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: InfoWindow(title: shop.name, snippet: shop.type),
        onTap: () => _showShopDetails(shop),
      ));
    }
    setState(() => markers = newMarkers);
  }

  void _findNearbyShops(LatLng userLocation) {
    nearbyShops = _provider.getShopsWithDistance(userLocation);
    if (nearbyShops.isNotEmpty) {
      nearestShop = nearbyShops.first['shop'];
      _provider.setDistanceToShop(nearbyShops.first['distance']);
    }
  }

  void _showShopDetails(Shop shop) {
    double distance;
    int deliveryTime;
    if (shop == nearestShop && routeDistance > 0) {
      distance = routeDistance;
      deliveryTime = routeDuration;
    } else {
      distance = _provider.calculateDistance(selectedPoint, shop.location);
      deliveryTime = (distance * 5).ceil();
    }

    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => Container(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.green[50],
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(shop.image, style: TextStyle(fontSize: 32)),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shop.name,
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                      Row(
                        children: [
                          Icon(Icons.star, size: 16, color: Colors.amber),
                          SizedBox(width: 4),
                          Text('${shop.rating}'),
                          SizedBox(width: 12),
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                                color: Colors.blue[50],
                                borderRadius: BorderRadius.circular(4)),
                            child: Text(shop.type,
                                style: TextStyle(
                                    fontSize: 12, color: Colors.blue[700])),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8)),
              child: Row(
                children: [
                  Icon(Icons.location_on, size: 20, color: Colors.grey[600]),
                  SizedBox(width: 8),
                  Expanded(
                      child: Text(shop.address,
                          style: TextStyle(color: Colors.grey[700]))),
                ],
              ),
            ),
            SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      children: [
                        Icon(Icons.route, color: Colors.blue[700]),
                        SizedBox(height: 4),
                        Text('${distance.toStringAsFixed(1)} km',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700])),
                        Text('Distance',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600])),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8)),
                    child: Column(
                      children: [
                        Icon(Icons.schedule, color: Colors.green[700]),
                        SizedBox(height: 4),
                        Text('$deliveryTime min',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.green[700])),
                        Text('Est. Time',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600])),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    setState(() => isLoadingCurrentLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition();
        LatLng currentLocation = LatLng(position.latitude, position.longitude);
        mapController.animateCamera(
            CameraUpdate.newLatLngZoom(currentLocation, 15));
        await _updateLocation(currentLocation);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Please enable location permission"),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Could not get current location"),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      setState(() => isLoadingCurrentLocation = false);
    }
  }

  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) return;
    // Stop tracking when user manually searches
    if (isTracking) _stopTracking();
    setState(() => isLoading = true);
    try {
      List<Location> locations = await locationFromAddress(query);
      if (locations.isNotEmpty) {
        LatLng newPoint =
            LatLng(locations.first.latitude, locations.first.longitude);
        mapController.animateCamera(CameraUpdate.newLatLngZoom(newPoint, 15));
        await _updateLocation(newPoint);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Could not find the location"),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
      ));
    } finally {
      setState(() => isLoading = false);
    }
  }

  Future<void> _getAddress(LatLng point) async {
    try {
      List<Placemark> placemarks =
          await placemarkFromCoordinates(point.latitude, point.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        setState(() {
          address = [
            place.street,
            place.subLocality,
            place.locality,
            place.administrativeArea,
            place.country,
          ].where((e) => e != null && e.isNotEmpty).join(", ");
          if (address.isEmpty) {
            address =
                "Location: ${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)}";
          }
        });
      }
    } catch (e) {
      setState(() => address = "Address not available");
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SelectPaymentProvider>();

    return Scaffold(
      appBar: AppBar(
        title:
            Text("Select Location", style: TextStyle(fontWeight: FontWeight.w600)),
        elevation: 0,
        actions: [
          // ✅ Tracking toggle button in AppBar
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              onPressed: _toggleTracking,
              icon: Icon(
                isTracking ? Icons.location_on : Icons.location_off,
                color: isTracking ? Colors.green : Colors.grey,
              ),
              label: Text(
                isTracking ? "Live" : "Static",
                style: TextStyle(
                    color: isTracking ? Colors.green : Colors.grey,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),
          IconButton(
            icon: Icon(showNearbyShops ? Icons.map : Icons.list),
            onPressed: () => setState(() => showNearbyShops = !showNearbyShops),
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition:
                CameraPosition(target: selectedPoint, zoom: 14),
            markers: markers,
            polylines: polylines,
            onTap: isTracking
                ? null // ✅ Disable manual tap while tracking
                : (position) => _updateLocation(position),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: true,
            mapType: MapType.normal,
          ),

          // ✅ Live tracking banner
          if (isTracking)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.green[700],
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                        blurRadius: 8, color: Colors.black.withOpacity(0.2))
                  ],
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white)),
                    ),
                    SizedBox(width: 10),
                    Text("Tracking your live location",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                    Spacer(),
                    GestureDetector(
                      onTap: _stopTracking,
                      child: Icon(Icons.close, color: Colors.white, size: 20),
                    ),
                  ],
                ),
              ),
            ),

          // Search Bar (hidden while tracking to avoid confusion)
          if (!isTracking)
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                        blurRadius: 8,
                        color: Colors.black.withOpacity(0.15))
                  ],
                ),
                child: TextField(
                  controller: searchController,
                  decoration: InputDecoration(
                    hintText: "Search location...",
                    prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear),
                            onPressed: () {
                              searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                  onChanged: (value) => setState(() {}),
                  onSubmitted: _searchLocation,
                ),
              ),
            ),

          // Nearby Shops List
          if (showNearbyShops && nearbyShops.isNotEmpty)
            Positioned(
              top: 80,
              left: 16,
              right: 16,
              child: Container(
                constraints: BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                        blurRadius: 8,
                        color: Colors.black.withOpacity(0.15))
                  ],
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.all(8),
                  itemCount: nearbyShops.length,
                  separatorBuilder: (_, __) => Divider(height: 1),
                  itemBuilder: (context, index) {
                    Shop shop = nearbyShops[index]['shop'];
                    double distance = nearbyShops[index]['distance'];
                    int time = (distance * 5).ceil();
                    bool isNearest = index == 0;
                    return ListTile(
                      leading: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isNearest
                              ? Colors.green[50]
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child:
                            Text(shop.image, style: TextStyle(fontSize: 24)),
                      ),
                      title: Row(
                        children: [
                          Text(shop.name,
                              style:
                                  TextStyle(fontWeight: FontWeight.w600)),
                          if (isNearest) ...[
                            SizedBox(width: 8),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(4)),
                              child: Text('NEAREST',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ],
                      ),
                      subtitle: Text(
                          '${distance.toStringAsFixed(1)} km • $time min'),
                      trailing: Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () {
                        mapController.animateCamera(
                            CameraUpdate.newLatLngZoom(shop.location, 15));
                        _showShopDetails(shop);
                      },
                    );
                  },
                ),
              ),
            ),

          // Route Loading Indicator
          if (isLoadingRoute)
            Positioned(
              top: showNearbyShops && nearbyShops.isNotEmpty ? 400 : 80,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white)),
                      ),
                      SizedBox(width: 12),
                      Text('Finding best route...',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
            ),

          // Current Location Button
          Positioned(
            right: 16,
            bottom: 180,
            child: FloatingActionButton(
              heroTag: "current_location",
              onPressed: isLoadingCurrentLocation
                  ? null
                  : _getCurrentLocation,
              backgroundColor: Colors.white,
              elevation: 4,
              child: isLoadingCurrentLocation
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(Icons.my_location, color: Colors.blue[700]),
            ),
          ),

          // Zoom Controls
          Positioned(
            right: 16,
            bottom: 260,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: "zoom_in",
                  onPressed: () =>
                      mapController.animateCamera(CameraUpdate.zoomIn()),
                  backgroundColor: Colors.white,
                  elevation: 4,
                  child: Icon(Icons.add, color: Colors.blue[700]),
                ),
                SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: "zoom_out",
                  onPressed: () =>
                      mapController.animateCamera(CameraUpdate.zoomOut()),
                  backgroundColor: Colors.white,
                  elevation: 4,
                  child: Icon(Icons.remove, color: Colors.blue[700]),
                ),
              ],
            ),
          ),

          // Address Bottom Sheet
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                      blurRadius: 10,
                      offset: Offset(0, -4),
                      color: Colors.black.withOpacity(0.1))
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isTracking
                              ? Colors.green[50]
                              : Colors.blue[50],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isTracking
                              ? Icons.location_on
                              : Icons.location_on,
                          color: isTracking
                              ? Colors.green[700]
                              : Colors.blue[700],
                          size: 24,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isTracking ? "Live Location" : "Your Location",
                              style: TextStyle(
                                  fontSize: 14,
                                  color: isTracking
                                      ? Colors.green[700]
                                      : Colors.grey[600],
                                  fontWeight: FontWeight.w500),
                            ),
                            SizedBox(height: 4),
                            Text(address,
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (nearestShop != null) ...[
                    SizedBox(height: 12),
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green[200]!),
                      ),
                      child: Row(
                        children: [
                          Text(nearestShop!.image,
                              style: TextStyle(fontSize: 20)),
                          SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Nearest: ${nearestShop!.name}',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                if (routeCoordinates.length > 2)
                                  Text('Via street route',
                                      style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[600])),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                routeDistance > 0
                                    ? '${routeDistance.toStringAsFixed(1)} km'
                                    : '${provider.distanceToShop.toStringAsFixed(1)} km',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green[700]),
                              ),
                              if (routeDuration > 0)
                                Text('$routeDuration min',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600])),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(Icons.close),
                          label: Text("Cancel"),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop({
                              "lat": selectedPoint.latitude,
                              "lng": selectedPoint.longitude,
                              "address": address,
                              "shop": nearestShop,
                              "distance": routeDistance > 0
                                  ? routeDistance
                                  : provider.distanceToShop,
                              "duration": routeDuration,
                            });
                          },
                          icon: Icon(Icons.check),
                          label: Text("Confirm Location"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[700],
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Loading Overlay
          if (isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: Center(
                child: Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Searching location...',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    // ✅ Always cancel stream on dispose to prevent memory leaks
    _locationSubscription?.cancel();
    searchController.dispose();
    super.dispose();
  }
}