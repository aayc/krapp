import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../data/models/restroom.dart';
import '../../data/models/user_profile.dart';
import '../../providers/providers.dart';
import '../../services/location_service.dart';
import '../add_restroom/add_restroom_screen.dart';
import '../common/delight.dart';
import '../profile/profile_screen.dart';
import '../restroom_detail/restroom_detail_screen.dart';
import 'widgets/cute_markers.dart';
import 'widgets/restroom_preview_sheet.dart';

/// The home screen: a full-bleed Google Map of restroom pins.
///
/// Interaction model:
///  - Pins are clustered natively (fast, handles thousands of markers).
///  - A search bar geocodes any place/address so you're not tied to your GPS.
///  - Tapping a pin opens a lightweight preview sheet -> full detail screen.
///  - The "＋" button enters *placing mode*: the map shows a fixed centre pin
///    and the user pans the map under it to choose a precise location, then
///    confirms. This is far more accurate on a phone than tap-to-drop.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const _clusterManagerId = ClusterManagerId('restrooms');

  GoogleMapController? _controller;

  /// Live camera target/zoom, tracked so we can (a) read the centre when the
  /// user confirms a placement and (b) zoom in on a tapped cluster.
  LatLng _cameraTarget = const LatLng(
    LocationService.defaultLat,
    LocationService.defaultLng,
  );
  double _cameraZoom = 14;

  bool _placingMode = false;
  bool _myLocationEnabled = false;

  /// Count of restrooms currently within the visible map region. This is the
  /// honest "how many can I see right now" number (recomputed as the camera
  /// settles), unlike a raw total of every restroom in the database.
  int _visibleCount = 0;

  /// Pre-rendered pastel pin icons, keyed by rating bucket (see [_ratingBucket]).
  /// Empty until [_prepareMarkers] finishes; we fall back to coloured default
  /// markers in the meantime.
  Map<int, BitmapDescriptor> _pinIcons = const {};

  static const CameraPosition _initialCamera = CameraPosition(
    target: LatLng(LocationService.defaultLat, LocationService.defaultLng),
    zoom: 14,
  );

  @override
  void initState() {
    super.initState();
    _prepareMarkers();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locateMe(animate: true));
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Location + search
  // ---------------------------------------------------------------------------

  Future<void> _locateMe({bool animate = false}) async {
    final result = await ref.read(locationServiceProvider).getCurrentPosition();
    if (!mounted) return;

    if (result.denied) {
      _showSnack('Location is off — search a place above, or enable location in Settings.');
      return;
    }
    final position = result.position;
    if (position == null) return;

    setState(() => _myLocationEnabled = true);
    if (animate) {
      await _controller?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(position.latitude, position.longitude),
          15.5,
        ),
      );
      await _recomputeVisibleCount();
    }
  }

  /// Geocodes [query] (an address or a free-form place name) and flies the
  /// camera there — framing the place's whole viewport when one is known
  /// ("Yellowstone" shows the park, not a random meadow at street level).
  Future<void> _searchAddress(String query) async {
    final result = await ref
        .read(geocodingServiceProvider)
        .search(query, near: _cameraTarget);
    if (!mounted) return;
    if (result == null) {
      _showSnack('Couldn\'t find "$query" — try a place name or an address.');
      return;
    }
    FocusScope.of(context).unfocus();
    if (result.label != null) _showSnack('📍 ${result.label}');
    final update = result.hasViewport
        ? CameraUpdate.newLatLngBounds(
            LatLngBounds(
              southwest: result.southwest!,
              northeast: result.northeast!,
            ),
            48,
          )
        : CameraUpdate.newLatLngZoom(result.location, 15);
    await _controller?.animateCamera(update);
    await _recomputeVisibleCount();
  }

  // ---------------------------------------------------------------------------
  // Markers + clustering
  // ---------------------------------------------------------------------------

  Future<void> _prepareMarkers() async {
    final icons = <int, BitmapDescriptor>{};
    for (var bucket = 0; bucket < 4; bucket++) {
      icons[bucket] = await CuteMarkers.pin(
        color: _colorForBucket(bucket),
        icon: Icons.wc,
      );
    }
    if (mounted) setState(() => _pinIcons = icons);
  }

  Set<Marker> _buildMarkers(List<Restroom> restrooms) {
    return restrooms.map((restroom) {
      final bucket = _ratingBucket(restroom);
      final icon = _pinIcons[bucket] ??
          BitmapDescriptor.defaultMarkerWithHue(_hueForBucket(bucket));
      return Marker(
        markerId: MarkerId(restroom.id),
        position: LatLng(restroom.latitude, restroom.longitude),
        clusterManagerId: _clusterManagerId,
        icon: icon,
        onTap: () => _openPreview(restroom),
      );
    }).toSet();
  }

  /// Buckets a restroom by rating so the map reads at a glance.
  /// 0 = no reviews, 1 = poor (<3), 2 = ok (<4), 3 = great (>=4).
  int _ratingBucket(Restroom restroom) {
    if (!restroom.hasReviews) return 0;
    if (restroom.averageRating < 3) return 1;
    if (restroom.averageRating < 4) return 2;
    return 3;
  }

  Color _colorForBucket(int bucket) {
    switch (bucket) {
      case 1:
        return const Color(0xFFFF7A97); // coral
      case 2:
        return const Color(0xFFFFB750); // peach
      case 3:
        return const Color(0xFF45CBA8); // mint
      default:
        return const Color(0xFF9B87F5); // lavender (unreviewed)
    }
  }

  double _hueForBucket(int bucket) {
    switch (bucket) {
      case 1:
        return BitmapDescriptor.hueRed;
      case 2:
        return BitmapDescriptor.hueOrange;
      case 3:
        return BitmapDescriptor.hueGreen;
      default:
        return BitmapDescriptor.hueViolet;
    }
  }

  Future<void> _onClusterTap(Cluster cluster) async {
    await _controller?.animateCamera(
      CameraUpdate.newLatLngZoom(cluster.position, _cameraZoom + 2),
    );
    await _recomputeVisibleCount();
  }

  /// Counts restrooms inside the current visible map bounds.
  Future<void> _recomputeVisibleCount() async {
    final controller = _controller;
    if (controller == null) return;
    final bounds = await controller.getVisibleRegion();
    final restrooms = ref.read(restroomsProvider).value ?? const <Restroom>[];
    var count = 0;
    for (final r in restrooms) {
      if (bounds.contains(LatLng(r.latitude, r.longitude))) count++;
    }
    if (mounted && count != _visibleCount) {
      setState(() => _visibleCount = count);
    }
  }

  // ---------------------------------------------------------------------------
  // Preview + add flows
  // ---------------------------------------------------------------------------

  void _openPreview(Restroom restroom) {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => RestroomPreviewSheet(
        restroom: restroom,
        onViewDetails: () {
          Navigator.of(context).pop();
          _openDetail(restroom.id);
        },
      ),
    );
  }

  void _openDetail(String restroomId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RestroomDetailScreen(restroomId: restroomId),
      ),
    );
  }

  Future<void> _confirmPlacement() async {
    HapticFeedback.mediumImpact();
    final target = _cameraTarget;
    setState(() => _placingMode = false);
    final createdId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => AddRestroomScreen(location: target),
      ),
    );
    if (createdId != null && mounted) {
      _showSnack('✨ Added — thanks for sharing!');
      _openDetail(createdId);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    // Keep the in-view count fresh when the underlying data changes.
    ref.listen(restroomsProvider, (_, _) => _recomputeVisibleCount());

    final restroomsAsync = ref.watch(restroomsProvider);
    final restrooms = restroomsAsync.value ?? const <Restroom>[];

    return Scaffold(
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _initialCamera,
            markers: _buildMarkers(restrooms),
            clusterManagers: {
              ClusterManager(
                clusterManagerId: _clusterManagerId,
                onClusterTap: _onClusterTap,
              ),
            },
            myLocationEnabled: _myLocationEnabled,
            myLocationButtonEnabled: false,
            // Pinch + double-tap zoom gestures stay on; the Android-only
            // built-in zoom buttons stay off to keep the map clean.
            zoomGesturesEnabled: true,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: true,
            padding: _mapPadding(context),
            onMapCreated: (controller) {
              _controller = controller;
              _recomputeVisibleCount();
            },
            onCameraMove: (position) {
              _cameraTarget = position.target;
              _cameraZoom = position.zoom;
            },
            onCameraIdle: _recomputeVisibleCount,
          ),

          // The pin overlay is inset by the same padding as the map, so its
          // dot sits exactly on the camera target that gets saved.
          if (_placingMode)
            Positioned.fill(
              child: Padding(
                padding: _mapPadding(context),
                child: const _CenterPin(),
              ),
            ),

          _TopBar(
            count: _visibleCount,
            loading: restroomsAsync.isLoading,
            placing: _placingMode,
            onSearch: _searchAddress,
            profile: ref.watch(profileProvider),
            onProfileTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ProfileScreen.edit(),
              ),
            ),
          ),

          // Map buttons keep fixed positions and fade away in placing mode —
          // nothing shifts when the mode toggles.
          Positioned(
            right: 16,
            bottom: 92,
            child: FadeHide(
              visible: !_placingMode,
              child: _RoundIconButton(
                icon: Icons.my_location_rounded,
                onPressed: () => _locateMe(animate: true),
              ),
            ),
          ),

          Positioned(
            right: 16,
            bottom: 32,
            child: FadeHide(
              visible: !_placingMode,
              child: _AddRestroomButton(
                onPressed: () => setState(() => _placingMode = true),
              ),
            ),
          ),

          if (_placingMode)
            _PlacementBar(
              onCancel: () => setState(() => _placingMode = false),
              onConfirm: _confirmPlacement,
            ),
        ],
      ),
    );
  }

  EdgeInsets _mapPadding(BuildContext context) {
    // Constant across modes so the camera anchor, attribution, and controls
    // never jump when placing mode toggles. Top clears the search bar + chips.
    return EdgeInsets.only(
      bottom: 12,
      top: MediaQuery.of(context).padding.top + 120,
    );
  }
}

/// Fixed pin drawn over the map's camera target while placing a new restroom.
/// Pops in when placing mode starts, then bobs gently to invite panning.
///
/// Rendered inside a container padded like the GoogleMap itself, so `Center`
/// here == the camera target the placement saves. The ground dot marks that
/// exact spot; only the pin above it bobs.
class _CenterPin extends StatelessWidget {
  const _CenterPin();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Center(
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // 8x8 dot — the Stack's base size — centred on the target.
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
            ),
            // Pin hovers above the dot (the glyph has ~6px internal padding,
            // so bottom: 0 puts its tip right at the dot).
            Positioned(
              bottom: 0,
              child: PopIn(
                from: 0.4,
                dy: -26,
                child: Bob(
                  child: Icon(
                    Icons.location_on,
                    size: 52,
                    color: scheme.primary,
                    shadows: const [
                      Shadow(blurRadius: 6, color: Colors.black38, offset: Offset(0, 2)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Top overlay: a floating search bar plus brand, live count, and avatar chips.
///
/// In placing mode the chips fade out to declutter, but the search bar stays —
/// searching an address flies the camera there, which is exactly how you line
/// the placement pin up with a faraway spot.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.count,
    required this.loading,
    required this.placing,
    required this.onSearch,
    required this.profile,
    required this.onProfileTap,
  });

  final int count;
  final bool loading;
  final bool placing;
  final Future<void> Function(String) onSearch;
  final UserProfile? profile;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        child: Column(
          children: [
            PopIn(dy: -18, child: _SearchField(onSubmit: onSearch)),
            const SizedBox(height: 10),
            FadeHide(
              visible: !placing,
              child: Row(
                children: [
                  const PopIn(
                    delay: Duration(milliseconds: 70),
                    dy: -12,
                    child: _BrandChip(),
                  ),
                  const Spacer(),
                  PopIn(
                    delay: const Duration(milliseconds: 130),
                    dy: -12,
                    child: _CountChip(count: count, loading: loading),
                  ),
                  const SizedBox(width: 8),
                  PopIn(
                    delay: const Duration(milliseconds: 190),
                    dy: -12,
                    child: _AvatarChip(
                      profile: profile,
                      onTap: onProfileTap,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round chip showing the user's initial; taps open the profile editor.
class _AvatarChip extends StatelessWidget {
  const _AvatarChip({required this.profile, required this.onTap});
  final UserProfile? profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Squishy(
      onTap: onTap,
      scale: 0.88,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          shape: BoxShape.circle,
          border: Border.all(color: scheme.primary, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          profile?.avatarInitial ?? '?',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: scheme.onPrimaryContainer,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.onSubmit});
  final Future<void> Function(String) onSubmit;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  final _controller = TextEditingController();
  bool _busy = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final has = _controller.text.trim().isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    await widget.onSubmit(text);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.only(left: 16, right: 8),
      child: Row(
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: _busy
                ? Padding(
                    padding: const EdgeInsets.all(2),
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: scheme.primary,
                    ),
                  )
                : Icon(Icons.search_rounded, color: scheme.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _run(),
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 15),
                hintText: 'Search a place or address',
                hintStyle: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          if (_hasText)
            IconButton(
              icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
              onPressed: () {
                _controller.clear();
                FocusScope.of(context).unfocus();
              },
            ),
        ],
      ),
    );
  }
}

class _BrandChip extends StatelessWidget {
  const _BrandChip();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _Pill(
      color: scheme.primary,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wc_rounded, color: Colors.white, size: 18),
          const SizedBox(width: 6),
          Text(
            'Krapp',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.count, required this.loading});
  final int count;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = loading
        ? 'Loading…'
        : count == 0
            ? 'none in view'
            : count == 1
                ? '1 spot in view'
                : '$count spots in view';
    return _Pill(
      color: scheme.surfaceContainerLowest,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🧻', style: TextStyle(fontSize: 13)),
          const SizedBox(width: 6),
          // Bounces whenever the visible count changes, so the chip visibly
          // reacts to panning/zooming.
          SnappySwitcher(
            child: Text(
              label,
              key: ValueKey(label),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small rounded pill with a soft shadow, used for the brand and count chips.
class _Pill extends StatelessWidget {
  const _Pill({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// The main CTA: a round "+" button in the bottom-right, styled like the
/// locate button but filled with the brand color so it reads as primary.
/// Custom (not a FAB) so the [Squishy] press effect and the tap action are
/// driven by the same gesture.
class _AddRestroomButton extends StatelessWidget {
  const _AddRestroomButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopIn(
      from: 0.4,
      dy: 20,
      child: Squishy(
        onTap: onPressed,
        scale: 0.85,
        child: Semantics(
          button: true,
          label: 'Add a restroom',
          child: Container(
            // 50px — same diameter as _RoundIconButton (13px padding + 24px
            // icon), so the right-edge controls line up as one family.
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: scheme.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.42),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(Icons.add_rounded, color: scheme.onPrimary, size: 28),
          ),
        ),
      ),
    );
  }
}

class _PlacementBar extends StatelessWidget {
  const _PlacementBar({required this.onCancel, required this.onConfirm});
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Positioned(
      left: 16,
      right: 16,
      bottom: 32,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopIn(
            delay: const Duration(milliseconds: 60),
            dy: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: scheme.inverseSurface,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                'Drag or search to line up the pin 📍',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onInverseSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          PopIn(
            dy: 20,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onCancel,
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: onConfirm,
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('Place here'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Squishy(
      onTap: onPressed,
      scale: 0.88,
      child: Material(
        color: scheme.surfaceContainerLowest,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: scheme.primary.withValues(alpha: 0.3),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Icon(icon, color: scheme.primary),
        ),
      ),
    );
  }
}
