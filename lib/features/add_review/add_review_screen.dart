import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/models/review.dart';
import '../../providers/providers.dart';
import '../common/star_rating.dart';

/// Form for writing a 1–5 star review with optional text and photos.
class AddReviewScreen extends ConsumerStatefulWidget {
  const AddReviewScreen({super.key, required this.restroomId});

  final String restroomId;

  @override
  ConsumerState<AddReviewScreen> createState() => _AddReviewScreenState();
}

class _AddReviewScreenState extends ConsumerState<AddReviewScreen> {
  static const _maxImages = 5;

  final _picker = ImagePicker();
  final _textController = TextEditingController();

  int _rating = 0;
  final List<XFile> _images = [];
  bool _submitting = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickFromGallery() async {
    final picked = await _picker.pickMultiImage(limit: _maxImages);
    if (picked.isEmpty) return;
    setState(() {
      for (final image in picked) {
        if (_images.length < _maxImages) _images.add(image);
      }
    });
  }

  Future<void> _pickFromCamera() async {
    final image = await _picker.pickImage(source: ImageSource.camera);
    if (image == null) return;
    setState(() {
      if (_images.length < _maxImages) _images.add(image);
    });
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick a star rating first.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final uid = await ref.read(authServiceProvider).ensureSignedIn();
      // Reviews are signed with the local profile's display name ("Aaron C."),
      // denormalised onto the review record (ADR-0012).
      final profile = ref.read(profileProvider);
      final draft = Review.draft(
        restroomId: widget.restroomId,
        rating: _rating,
        text: _textController.text,
        authorId: uid,
        authorLabel: profile?.displayName ?? 'Anonymous',
      );

      await ref.read(reviewRepositoryProvider).addReview(
            draft: draft,
            images: _images,
          );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('💖 Review posted — you\'re the best!')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not submit review: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Write a review')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
        children: [
          Text(
            'How was it?',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          StarRatingInput(
            value: _rating,
            onChanged: (value) => setState(() => _rating = value),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              _ratingLabel(_rating),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 28),
          TextField(
            controller: _textController,
            maxLines: 5,
            maxLength: 800,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Cleanliness, smell, supplies, accessibility…',
            ),
          ),
          const SizedBox(height: 16),
          _PhotoPicker(
            images: _images,
            maxImages: _maxImages,
            onGallery: _pickFromGallery,
            onCamera: _pickFromCamera,
            onRemove: (index) => setState(() => _images.removeAt(index)),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text('Submit review'),
          ),
        ),
      ),
    );
  }

  String _ratingLabel(int rating) {
    return switch (rating) {
      1 => 'Avoid if you can',
      2 => 'Not great',
      3 => 'Gets the job done',
      4 => 'Clean and solid',
      5 => 'Spotless — a gem',
      _ => 'Tap a star to rate',
    };
  }
}

class _PhotoPicker extends StatelessWidget {
  const _PhotoPicker({
    required this.images,
    required this.maxImages,
    required this.onGallery,
    required this.onCamera,
    required this.onRemove,
  });

  final List<XFile> images;
  final int maxImages;
  final VoidCallback onGallery;
  final VoidCallback onCamera;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final canAddMore = images.length < maxImages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Photos',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${images.length}/$maxImages',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (images.isNotEmpty)
          SizedBox(
            height: 96,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) => _Thumbnail(
                file: File(images[index].path),
                onRemove: () => onRemove(index),
              ),
            ),
          ),
        if (images.isNotEmpty) const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: canAddMore ? onGallery : null,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Photos'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: canAddMore ? onCamera : null,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Camera'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.file, required this.onRemove});
  final File file;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(file, width: 96, height: 96, fit: BoxFit.cover),
        ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 16, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }
}
