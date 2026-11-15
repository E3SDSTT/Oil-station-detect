import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/location_service.dart';
import 'fond_carte.dart';

/// Carte où le commerçant épingle l'emplacement de sa boutique
/// (toucher la carte pour déplacer l'épingle).
class SelecteurPosition extends StatefulWidget {
  final LatLng position;
  final ValueChanged<LatLng> onChanged;

  const SelecteurPosition({
    super.key,
    required this.position,
    required this.onChanged,
  });

  @override
  State<SelecteurPosition> createState() => _SelecteurPositionState();
}

class _SelecteurPositionState extends State<SelecteurPosition> {
  final _carte = MapController();
  bool _localisation = false;

  Future<void> _maPosition() async {
    setState(() => _localisation = true);
    final r = await LocationService.positionActuelle();
    if (!mounted) return;
    setState(() => _localisation = false);
    widget.onChanged(r.position);
    _carte.move(r.position, 17);
    if (r.avertissement != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(r.avertissement!)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 240,
        child: Stack(
          children: [
            FlutterMap(
              mapController: _carte,
              options: MapOptions(
                initialCenter: widget.position,
                initialZoom: 16,
                onTap: (_, point) => widget.onChanged(point),
              ),
              children: [
                fondCarte(),
                MarkerLayer(markers: [
                  Marker(
                    point: widget.position,
                    width: 44,
                    height: 44,
                    alignment: Alignment.topCenter,
                    child: Icon(Icons.location_on, size: 44, color: scheme.error),
                  ),
                ]),
                attributionOsm,
              ],
            ),
            Positioned(
              right: 8,
              top: 8,
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: 'Utiliser ma position',
                onPressed: _localisation ? null : _maPosition,
                child: _localisation
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
