// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart';
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:geolocator/geolocator.dart'; // For getting user's location
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmaps;
import 'package:geocoding/geocoding.dart'; // For reverse geocoding
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart';

class LocationPickerWidgetUpdated extends StatefulWidget {
  const LocationPickerWidgetUpdated({
    super.key,
    this.width,
    this.height,
    required this.googleApiKey,
  });

  final double? width;
  final double? height;
  final String googleApiKey;

  @override
  State<LocationPickerWidgetUpdated> createState() =>
      _LocationPickerWidgetUpdatedState();
}

class _LocationPickerWidgetUpdatedState
    extends State<LocationPickerWidgetUpdated> {
  late gmaps.GoogleMapController _mapController;
  late FlutterGooglePlacesSdk _places;

  gmaps.LatLng _center =
      const gmaps.LatLng(25.276987, 55.296249); // Default: Dubai
  String _streetAddress = "Selected Location";
  bool _isLoadingLocation = true;

  final TextEditingController _searchController = TextEditingController();
  List<AutocompletePrediction> _predictions = [];

  @override
  void initState() {
    super.initState();
    _places = FlutterGooglePlacesSdk(widget.googleApiKey);
    _initializeLocation();
  }

  Future<void> _initializeLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _isLoadingLocation = false;
          _streetAddress = "Location services are disabled.";
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            _isLoadingLocation = false;
            _streetAddress = "Location permission denied.";
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _isLoadingLocation = false;
          _streetAddress = "Location permission permanently denied.";
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _center = gmaps.LatLng(position.latitude, position.longitude);
        _isLoadingLocation = false;
      });

      _fetchAddress(_center);
    } catch (e) {
      setState(() {
        _isLoadingLocation = false;
        _streetAddress = "Error getting location.";
      });
    }
  }

  Future<void> _fetchAddress(gmaps.LatLng latLng) async {
    try {
      List<Placemark> placemarks =
          await placemarkFromCoordinates(latLng.latitude, latLng.longitude);
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        setState(() {
          _streetAddress = place.street ?? "Street address not available";
        });
      } else {
        setState(() {
          _streetAddress = "Address not found.";
        });
      }
    } catch (e) {
      setState(() {
        _streetAddress = "Error fetching address.";
      });
    }
  }

  void _searchPlaces(String input) async {
    if (input.isEmpty) {
      setState(() => _predictions = []);
      return;
    }

    final result = await _places.findAutocompletePredictions(input);
    setState(() => _predictions = result.predictions);
  }

  void _selectPlace(String placeId) async {
    final details = await _places.fetchPlace(
      placeId,
      fields: [PlaceField.Location, PlaceField.Address],
    );

    if (details.place != null && details.place!.latLng != null) {
      final newPos = gmaps.LatLng(
        details.place!.latLng!.lat,
        details.place!.latLng!.lng,
      );
      _mapController.animateCamera(
        gmaps.CameraUpdate.newLatLng(newPos),
      );
      setState(() {
        _center = newPos;
        _predictions.clear();
        _searchController.clear();
        _streetAddress = details.place!.address ?? "";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      child: Stack(
        children: [
          if (_isLoadingLocation)
            const Center(child: CircularProgressIndicator()),

          if (!_isLoadingLocation)
            gmaps.GoogleMap(
              initialCameraPosition: gmaps.CameraPosition(
                target: _center,
                zoom: 15.0,
              ),
              onMapCreated: (controller) {
                _mapController = controller;
              },
              onCameraIdle: () async {
                _fetchAddress(_center);
              },
              onCameraMove: (position) {
                _center = position.target;
              },
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
            ),

          // Search bar & suggestions
          Positioned(
            top: 20,
            left: 15,
            right: 15,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: "Search location",
                      contentPadding: EdgeInsets.all(10),
                      border: InputBorder.none,
                    ),
                    onChanged: _searchPlaces,
                  ),
                ),
                if (_predictions.isNotEmpty)
                  Container(
                    color: Colors.white,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _predictions.length,
                      itemBuilder: (context, index) {
                        final prediction = _predictions[index];
                        return ListTile(
                          title: Text(prediction.fullText ?? ""),
                          onTap: () => _selectPlace(prediction.placeId),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),

          if (!_isLoadingLocation)
            const Center(
              child: Icon(
                Icons.location_on,
                color: Colors.red,
                size: 40.0,
              ),
            ),
        ],
      ),
    );
  }
}
