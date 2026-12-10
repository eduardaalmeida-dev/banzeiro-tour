import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../data/repositories/catalog_image_repositories.dart';
import '../../../domain/offline_sync/offline_models.dart';
import '../../offline_sync_scope.dart';

class PublicExperienceImage extends StatefulWidget {
  const PublicExperienceImage({
    super.key,
    required this.experience,
    this.repository,
    this.height = 176,
  });
  final PublicExperience experience;
  final PublicExperienceImageRepository? repository;
  final double height;
  @override
  State<PublicExperienceImage> createState() => _PublicExperienceImageState();
}

class _PublicExperienceImageState extends State<PublicExperienceImage> {
  Future<Uint8List?>? _bytes;
  PublicExperienceImageRepository? _repository;
  StreamSubscription<void>? _subscription;
  void _load() {
    final repository =
        widget.repository ??
        OfflineSyncScope.maybeOf(context)?.repositories.publicImages;
    if (repository != _repository) {
      _subscription?.cancel();
      _repository = repository;
      _subscription = repository?.changes.listen((_) {
        if (!mounted) return;
        setState(() {
          _bytes = repository.read(
            widget.experience.id,
            widget.experience.imageRevision,
          );
        });
      });
    }
    _bytes = repository?.read(
      widget.experience.id,
      widget.experience.imageRevision,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  @override
  void didUpdateWidget(covariant PublicExperienceImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.experience.id != widget.experience.id ||
        oldWidget.experience.imageRevision != widget.experience.imageRevision ||
        oldWidget.experience.cachedAt != widget.experience.cachedAt ||
        oldWidget.repository != widget.repository) {
      _load();
    }
  }

  Widget _fallback() => Semantics(
    label: 'Imagem de ${widget.experience.title} indisponível',
    image: true,
    child: Container(
      color: const Color(0xFFE5EEE7),
      alignment: Alignment.center,
      child: const Icon(
        Icons.landscape_outlined,
        size: 54,
        color: Color(0xFF39704C),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    width: double.infinity,
    child: FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (_, snapshot) => snapshot.data == null
          ? _fallback()
          : Image.memory(
              snapshot.data!,
              fit: BoxFit.cover,
              semanticLabel: 'Imagem de ${widget.experience.title}',
              errorBuilder: (_, _, _) => _fallback(),
            ),
    ),
  );
}
