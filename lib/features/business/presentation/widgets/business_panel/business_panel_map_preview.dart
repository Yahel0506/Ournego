import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:ournego/core/mapbox_config.dart';
import 'package:ournego/core/theme/tokens/ournego_radius_tokens.dart';

class BusinessPanelMapPreview extends StatelessWidget {
  const BusinessPanelMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    this.radius = OurnegoRadiusTokens.xl,
  });

  final double latitude;
  final double longitude;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final token = MapboxConfig.accessToken;
    final hasMapbox = token.isNotEmpty;
    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: colorScheme.inverseSurface.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: IgnorePointer(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: LatLng(latitude, longitude),
                    initialZoom: 16,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.none,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: hasMapbox
                          ? 'https://api.mapbox.com/styles/v1/mapbox/streets-v12/tiles/512/{z}/{x}/{y}@2x?access_token=$token'
                          : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.ournego.app',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: LatLng(latitude, longitude),
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.location_on_rounded,
                            color: colorScheme.error,
                            size: 32,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
