import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../core/constants/restroom_taxonomy.dart';
import '../../data/models/restroom.dart';
import '../../providers/providers.dart';

/// Form for creating a restroom at a location the user already picked on the
/// map. Returns the new restroom id via `Navigator.pop` on success.
class AddRestroomScreen extends ConsumerStatefulWidget {
  const AddRestroomScreen({super.key, required this.location});

  final LatLng location;

  @override
  ConsumerState<AddRestroomScreen> createState() => _AddRestroomScreenState();
}

class _AddRestroomScreenState extends ConsumerState<AddRestroomScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();

  RestroomCategory _category = RestroomCategory.publicRestroom;
  final Set<Amenity> _amenities = {};
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      // Guarantee a UID even if the anonymous sign-in in main() was slow.
      final uid = await ref.read(authServiceProvider).ensureSignedIn();

      final draft = Restroom.draft(
        name: _nameController.text,
        latitude: widget.location.latitude,
        longitude: widget.location.longitude,
        category: _category,
        amenities: _amenities,
        description: _descriptionController.text,
        createdBy: uid,
      );

      final id = await ref.read(restroomRepositoryProvider).create(draft);
      if (!mounted) return;
      Navigator.of(context).pop(id);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add a restroom')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        children: [
          _LocationCard(location: widget.location),
          const SizedBox(height: 24),
          _SectionLabel('Name', hint: 'optional'),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              hintText: 'e.g. Blue Bottle on Mint St',
              prefixIcon: Icon(Icons.badge_outlined),
            ),
          ),
          const SizedBox(height: 24),
          _SectionLabel('Category'),
          const SizedBox(height: 8),
          _CategoryPicker(
            selected: _category,
            onSelected: (c) {
              HapticFeedback.selectionClick();
              setState(() => _category = c);
            },
          ),
          const SizedBox(height: 24),
          _SectionLabel('Amenities'),
          const SizedBox(height: 8),
          _AmenityPicker(
            selected: _amenities,
            onToggle: (amenity, isOn) {
              HapticFeedback.selectionClick();
              setState(() {
                isOn ? _amenities.add(amenity) : _amenities.remove(amenity);
              });
            },
          ),
          const SizedBox(height: 24),
          _SectionLabel('Notes', hint: 'optional'),
          const SizedBox(height: 8),
          TextField(
            controller: _descriptionController,
            maxLines: 4,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'How to find it, access codes, cleanliness tips…',
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text('Save restroom'),
          ),
        ),
      ),
    );
  }
}

/// Read-only map thumbnail confirming where the pin will drop.
class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.location});
  final LatLng location;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 150,
        child: IgnorePointer(
          child: GoogleMap(
            initialCameraPosition: CameraPosition(target: location, zoom: 16.5),
            markers: {
              Marker(
                markerId: const MarkerId('new'),
                position: location,
              ),
            },
            liteModeEnabled: true, // Android; harmless no-op on iOS.
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: false,
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.hint});
  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          text,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (hint != null) ...[
          const SizedBox(width: 6),
          Text(
            hint!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({required this.selected, required this.onSelected});
  final RestroomCategory selected;
  final ValueChanged<RestroomCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: RestroomCategory.values.map((category) {
        final isSelected = category == selected;
        return ChoiceChip(
          selected: isSelected,
          onSelected: (_) => onSelected(category),
          avatar: Icon(
            category.icon,
            size: 18,
            color: isSelected
                ? Theme.of(context).colorScheme.onSecondaryContainer
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          label: Text(category.label),
        );
      }).toList(),
    );
  }
}

class _AmenityPicker extends StatelessWidget {
  const _AmenityPicker({required this.selected, required this.onToggle});
  final Set<Amenity> selected;
  final void Function(Amenity amenity, bool isOn) onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: Amenity.values.map((amenity) {
        final isSelected = selected.contains(amenity);
        return FilterChip(
          selected: isSelected,
          onSelected: (isOn) => onToggle(amenity, isOn),
          avatar: Icon(
            amenity.icon,
            size: 18,
            color: isSelected
                ? Theme.of(context).colorScheme.onSecondaryContainer
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          label: Text(amenity.label),
        );
      }).toList(),
    );
  }
}
