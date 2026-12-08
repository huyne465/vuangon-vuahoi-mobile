import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/themes/app_theme.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/location/device_location.dart';
import '../../../../core/location/geo.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/bag.dart';

/// Tile layer of the map. Tests replace it so no tile is ever fetched.
/// OSM's public tile server is for development only: pick a provider before release.
Widget Function() mapTileLayer = () => TileLayer(
      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
      userAgentPackageName: 'vn.id.vuangonvuahoi.app',
    );

const _hoChiMinhCity = LatLng(10.7769, 106.7009);

/// One marker per store that has bags (count badge) and the phone's position if known.
/// Tapping a marker lists that store's bags in a card; tapping a bag calls [onOpenBag].
class BagsMap extends StatefulWidget {
  const BagsMap({super.key, required this.bags, required this.position, required this.onOpenBag});
  final List<Bag> bags;
  final GeoPoint? position;
  final void Function(Bag bag) onOpenBag;

  @override
  State<BagsMap> createState() => _BagsMapState();
}

class _BagsMapState extends State<BagsMap> {
  String? _selected;

  @override
  Widget build(BuildContext context) {
    // Stores in list order; stores without coordinates cannot be placed.
    final byStore = <String, List<Bag>>{};
    for (final bag in widget.bags.where((b) => b.store.point != null)) {
      (byStore[bag.store.id] ??= []).add(bag);
    }
    LatLng latLng(GeoPoint p) => LatLng(p.lat, p.lng);
    final points = [for (final bags in byStore.values) latLng(bags.first.store.point!)];
    final selected = byStore[_selected];
    final position = widget.position;

    return Stack(children: [
      FlutterMap(
        options: MapOptions(
          initialCenter: _hoChiMinhCity,
          initialZoom: 12,
          initialCameraFit: points.isEmpty
              ? null
              : CameraFit.coordinates(coordinates: points, padding: EdgeInsets.fromLTRB(72.r, 72.r, 72.r, 72.r + MediaQuery.paddingOf(context).bottom), maxZoom: 15),
          onTap: (_, _) => setState(() => _selected = null),
        ),
        children: [
          mapTileLayer(),
          if (position != null)
            MarkerLayer(markers: [
              Marker(
                point: latLng(position),
                width: 24.r,
                height: 24.r,
                child: const DecoratedBox(
                  key: ValueKey('my-position'),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(BorderSide(color: Colors.white, width: 3)),
                  ),
                ),
              ),
            ]),
          MarkerLayer(markers: [
            for (final bags in byStore.values)
              Marker(
                point: latLng(bags.first.store.point!),
                width: 56.r,
                height: 56.r,
                child: Semantics(
                  button: true,
                  label: '${bags.first.store.name}, ${bags.length} túi',
                  child: GestureDetector(
                    key: ValueKey('store-marker-${bags.first.store.id}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selected = bags.first.store.id),
                    child: Badge(
                      label: Text('${bags.length}'),
                      backgroundColor: AppColors.ink,
                      child: Icon(
                        Icons.location_on,
                        size: 44.r,
                        color: bags.first.store.id == _selected ? AppColors.primaryStrong : AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
          ]),
          SimpleAttributionLayer.singleLink(
            text: '© OpenStreetMap',
            alignment: Alignment.topRight,
            onTap: () => sl<ExternalLauncher>().open(Uri.parse('https://www.openstreetmap.org/copyright')),
          ),
        ],
      ),
      if (selected != null)
        Positioned(
          left: 12.w,
          right: 12.w,
          bottom: 12.h + MediaQuery.paddingOf(context).bottom, // above the floating nav bar
          child: _StoreCard(
            bags: selected,
            position: position,
            onOpenBag: widget.onOpenBag,
            onClose: () => setState(() => _selected = null),
          ),
        ),
    ]);
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.bags, required this.position, required this.onOpenBag, required this.onClose});
  final List<Bag> bags;
  final GeoPoint? position;
  final void Function(Bag bag) onOpenBag;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final store = bags.first.store;
    final point = store.point;
    final distance = position != null && point != null ? formatDistance(distanceMeters(position!, point)) : null;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
      child: Card(
        margin: EdgeInsets.zero,
        color: Colors.white,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 4.w, 0),
            child: Row(children: [
              Expanded(
                child: Text(
                  distance == null ? store.name : '${store.name} · $distance',
                  style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(tooltip: 'Đóng', onPressed: onClose, icon: const Icon(Icons.close)),
            ]),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.only(bottom: 8.h),
              children: [
                for (final bag in bags)
                  ListTile(
                    onTap: () => onOpenBag(bag),
                    title: Text(bag.name),
                    subtitle: Text('Nhận ${vnRange(bag.pickupStart, bag.pickupEnd)} · ${formatVnd(bag.salePrice)}'),
                    trailing: const Icon(Icons.chevron_right),
                  ),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}
