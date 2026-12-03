import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:flutter_feather_icons/flutter_feather_icons.dart';
import '../models/user_quest.dart';

class PinPickerResult { final PinEvidence pin; PinPickerResult(this.pin); }

class PinPickerScreen extends StatefulWidget {
  final double initialLat; final double initialLng; final double? targetLat; final double? targetLng; final double radiusM;
  const PinPickerScreen({super.key, required this.initialLat, required this.initialLng, this.targetLat, this.targetLng, this.radiusM=50});
  @override State<PinPickerScreen> createState()=>_PinPickerScreenState();
}

class _PinPickerScreenState extends State<PinPickerScreen> {
  late LatLng pin;
  final MapController _map = MapController();

  @override void initState(){ super.initState(); pin = LatLng(widget.initialLat, widget.initialLng); }

  @override
  Widget build(BuildContext context) {
    final target = (widget.targetLat!=null && widget.targetLng!=null) ? LatLng(widget.targetLat!, widget.targetLng!) : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Location Pin')),
      body: Column(children:[
        Expanded(child: FlutterMap(
          mapController: _map,
          options: MapOptions(initialCenter: pin, initialZoom: 17, onTap: (_, p)=>setState(()=>pin=p)),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.pogetit.pogetit'),
            if (target!=null) CircleLayer(circles:[CircleMarker(point: target, radius: widget.radiusM, useRadiusInMeter: true, color: const Color(0x2200AAFF), borderColor: const Color(0x8800AAFF), borderStrokeWidth: 2)]),
            MarkerLayer(markers:[
              Marker(point: pin, width: 40, height: 40, child: const Icon(FeatherIcons.mapPin, color: Colors.red, size: 36)),
              if(target!=null) Marker(point: target, width: 30, height: 30, child: const Icon(FeatherIcons.target, color: Colors.blue, size: 28)),
            ]),
          ],
        )),
        Padding(padding: const EdgeInsets.all(16), child: ShadCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
            Text('Pin: ${pin.latitude.toStringAsFixed(6)}, ${pin.longitude.toStringAsFixed(6)}'),
            const SizedBox(height: 8),
            Text('Tap map to place/adjust pin, then confirm.', style: ShadTheme.of(context).textTheme.muted),
            const SizedBox(height: 12),
            Row(children:[
              ShadButton.outline(onPressed: ()=>Navigator.pop(context), child: const Text('Cancel')),
              const SizedBox(width: 8),
              ShadButton(onPressed: (){
                Navigator.pop(context, PinPickerResult(PinEvidence(lat: pin.latitude, lng: pin.longitude, accuracyM: 0, timestampMs: DateTime.now().millisecondsSinceEpoch)));
              }, child: const Text('Confirm Pin')),
            ])
          ]),
        ))
      ]),
    );
  }
}
