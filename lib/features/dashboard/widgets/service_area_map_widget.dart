import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_colors.dart';
import '../models/service_area.dart';

class ServiceAreaMapWidget extends StatefulWidget {
  final List<ServiceArea> serviceAreas;
  final ServiceArea? previewArea;
  final void Function(LatLng)? onTap;
  final LatLng? initialCenter;

  const ServiceAreaMapWidget({
    super.key,
    required this.serviceAreas,
    this.previewArea,
    this.onTap,
    this.initialCenter,
  });

  @override
  State<ServiceAreaMapWidget> createState() => _ServiceAreaMapWidgetState();
}

class _ServiceAreaMapWidgetState extends State<ServiceAreaMapWidget> {
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AbodePalette.of(context);
    final center = widget.initialCenter ?? const LatLng(51.5074, -0.1278);

    final circles = [
      ...widget.serviceAreas.map((a) => CircleMarker(
            point: LatLng(a.lat, a.lng),
            radius: a.radius * 1000,
            useRadiusInMeter: true,
            color: c.purple.withValues(alpha: 0.15),
            borderColor: c.purple,
            borderStrokeWidth: 2,
          )),
      if (widget.previewArea != null)
        CircleMarker(
          point: LatLng(widget.previewArea!.lat, widget.previewArea!.lng),
          radius: widget.previewArea!.radius * 1000,
          useRadiusInMeter: true,
          color: c.green.withValues(alpha: 0.1),
          borderColor: c.green,
          borderStrokeWidth: 2,
        ),
    ];

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: center,
          initialZoom: 10,
          onTap: widget.onTap == null ? null : (_, latLng) => widget.onTap!(latLng),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'uk.co.flowsapp.flowApp',
          ),
          CircleLayer(circles: circles),
        ],
      ),
    );
  }
}
