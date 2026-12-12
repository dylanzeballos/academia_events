import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/theme_extensions.dart';
import 'app_feedback.dart';
import 'clean_map_tile_layer.dart';

class LocationPickerMap extends StatefulWidget {
  const LocationPickerMap({super.key, required this.initialLatLng});

  final LatLng initialLatLng;

  @override
  State<LocationPickerMap> createState() => _LocationPickerMapState();
}

class _LocationPickerMapState extends State<LocationPickerMap> {
  late final MapController _mapController;
  late LatLng _selectedPoint;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedPoint = widget.initialLatLng;
  }

  Future<void> _goToCurrentLocation() async {
    setState(() => _locating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showLocationError('Activá el GPS para usar tu ubicación.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        _showLocationError(
          'El permiso de ubicación está bloqueado. Habilitalo en Ajustes.',
        );
        return;
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        _showLocationError('Permití el acceso a tu ubicación para continuar.');
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;

      final point = LatLng(position.latitude, position.longitude);
      _mapController.move(point, 16);
      setState(() => _selectedPoint = point);
    } on LocationServiceDisabledException {
      _showLocationError('Activá el GPS para usar tu ubicación.');
    } on PermissionDeniedException {
      _showLocationError('Permití el acceso a tu ubicación para continuar.');
    } on TimeoutException {
      _showLocationError('No se pudo obtener tu ubicación. Intentá de nuevo.');
    } on PlatformException {
      _showLocationError(
        'No se pudo obtener tu ubicación. Revisá los permisos del dispositivo.',
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _showLocationError(String message) {
    if (mounted) AppFeedback.error(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        foregroundColor: context.textOnBg,
        title: const Text('Seleccionar ubicación'),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedPoint,
              initialZoom: 15,
              onPositionChanged: (camera, hasGesture) {
                final center = camera.center;
                if (hasGesture && center != null) {
                  setState(() => _selectedPoint = center);
                }
              },
            ),
            children: const [CleanMapTileLayer()],
          ),
          IgnorePointer(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: Icon(
                  Icons.location_on_rounded,
                  size: 46,
                  color: AppColors.error,
                ),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 96,
            child: FloatingActionButton(
              heroTag: 'location_picker_my_location',
              tooltip: 'Mi ubicación',
              backgroundColor: context.cardBg,
              foregroundColor: AppColors.primary,
              onPressed: _locating ? null : _goToCurrentLocation,
              child: _locating
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(_selectedPoint),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                ),
              ),
              icon: const Icon(Icons.check_rounded),
              label: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Usar esta ubicación'),
                  Text(
                    '${_selectedPoint.latitude.toStringAsFixed(5)}, '
                    '${_selectedPoint.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Card(
              color: context.cardBg,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Text('Arrastrá el mapa para ubicar el pin.'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
