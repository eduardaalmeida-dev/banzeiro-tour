import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../domain/provider_catalog/models.dart';
import '../../../../domain/offline_sync/offline_models.dart';
import '../../state/provider_catalog_controller.dart';
import '../../state/provider_catalog_scope.dart';
import 'provider_form_widgets.dart';
import '../../../locality_selector.dart';

abstract interface class OfferPhotoPicker {
  Future<Uint8List?> pick(ImageSource source);
  Future<Uint8List?> recoverLostImage();
}

class DeviceOfferPhotoPicker implements OfferPhotoPicker {
  DeviceOfferPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;
  @override
  Future<Uint8List?> pick(ImageSource source) async => (await _picker.pickImage(
    source: source,
    maxWidth: 1400,
    imageQuality: 82,
  ))?.readAsBytes();
  @override
  Future<Uint8List?> recoverLostImage() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final result = await _picker.retrieveLostData();
    if (result.file != null) return result.file!.readAsBytes();
    if (result.exception != null) throw result.exception!;
    return null;
  }
}

typedef CraftPhotoPicker = OfferPhotoPicker;
typedef DeviceCraftPhotoPicker = DeviceOfferPhotoPicker;

Widget? inaccessibleOfferForm(
  BuildContext context,
  ProviderCatalogController? controller,
  CatalogSyncMetadata? metadata,
) {
  if (metadata == null) return null;
  final current = controller ?? ProviderCatalogScope.of(context);
  if (!metadata.legacyUnowned &&
      (metadata.ownerUserId == null ||
          metadata.ownerUserId == current.profile?.id)) {
    return null;
  }
  return Scaffold(
    appBar: AppBar(title: const Text('Oferta indisponível')),
    body: const Center(
      child: Text('Esta oferta não pode ser editada por esta conta.'),
    ),
  );
}

class OfferFormState {
  OfferFormState({OfferPresentation? initial, String? id})
    : original = initial ?? const OfferPresentation(),
      id = id ?? createCatalogId('offer'),
      title = TextEditingController(text: initial?.title),
      description = TextEditingController(text: initial?.description),
      community = TextEditingController(text: initial?.community),
      localityId = initial?.localityId,
      editing = id != null;
  final OfferPresentation original;
  final bool editing;
  String id;
  String? ownerUserId;
  final TextEditingController title;
  final TextEditingController description;
  final TextEditingController community;
  String? localityId;
  Uint8List? imageBytes;
  bool isPicking = false;

  void suggestTitle(String value) {
    if (title.text.trim().isEmpty) title.text = value;
  }

  OfferPresentation presentation(String unit) => OfferPresentation(
    title: title.text.trim(),
    description: description.text.trim(),
    community: community.text.trim(),
    localityId: localityId,
    locationVersion: 1,
    priceUnit: unit,
    version: 1,
    localCoverPath: original.localCoverPath,
    coverMediaUuid: original.coverMediaUuid,
    coverUrl: original.coverUrl,
  );
  void assertOwner(ProviderCatalogController controller) {
    if (ownerUserId != null && controller.profile?.id != ownerUserId) {
      throw StateError('A conta mudou. Reabra o formulário.');
    }
  }

  void dispose() {
    title.dispose();
    description.dispose();
    community.dispose();
  }
}

class OfferPresentationFields extends StatefulWidget {
  const OfferPresentationFields({
    super.key,
    required this.state,
    required this.unitLabel,
    required this.type,
    this.controller,
    this.photoPicker,
  });
  final OfferFormState state;
  final String unitLabel;
  final CatalogResourceType type;
  final ProviderCatalogController? controller;
  final OfferPhotoPicker? photoPicker;
  @override
  State<OfferPresentationFields> createState() =>
      _OfferPresentationFieldsState();
}

class _OfferPresentationFieldsState extends State<OfferPresentationFields> {
  late final OfferPhotoPicker _picker =
      widget.photoPicker ?? DeviceOfferPhotoPicker();
  bool _busy = false;
  bool _initialized = false;
  ProviderCatalogController get _controller =>
      widget.controller ?? ProviderCatalogScope.of(context);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    widget.state.ownerUserId = _controller.profile?.id;
    _recover();
  }

  Future<void> _accept(Uint8List bytes) async {
    if (bytes.length > 5 * 1024 * 1024) {
      throw StateError('A imagem deve ter até 5 MiB.');
    }
    final validSignature =
        (bytes.length >= 3 &&
            bytes[0] == 255 &&
            bytes[1] == 216 &&
            bytes[2] == 255) ||
        (bytes.length >= 8 &&
            listEquals(bytes.take(8).toList(), [
              137,
              80,
              78,
              71,
              13,
              10,
              26,
              10,
            ])) ||
        (bytes.length >= 12 &&
            String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
            String.fromCharCodes(bytes.skip(8).take(4)) == 'WEBP');
    if (!validSignature) {
      throw StateError('Escolha uma imagem JPEG, PNG ou WebP.');
    }
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
    } finally {
      codec.dispose();
    }
    if (!mounted) return;
    widget.state.assertOwner(_controller);
    setState(() => widget.state.imageBytes = bytes);
  }

  Future<void> _pick(ImageSource source) async {
    widget.state.isPicking = true;
    setState(() => _busy = true);
    try {
      widget.state.assertOwner(_controller);
      await _controller.rememberPhotoSelection(widget.type, widget.state.id);
      final bytes = await _picker.pick(source);
      if (bytes != null) await _accept(bytes);
    } catch (error) {
      if (mounted) {
        showCatalogMessage(
          context,
          error is StateError ? error.message.toString() : 'Não foi possível abrir a câmera ou selecionar a imagem. Tente a galeria.',
        );
      }
    } finally {
      widget.state.isPicking = false;
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recover() async {
    try {
      final selection = await _controller.pendingPhotoSelection(widget.type);
      if (selection == null ||
          (widget.state.editing && selection['item_id'] != widget.state.id)) {
        return;
      }
      final bytes = await _picker.recoverLostImage();
      if (bytes == null || !mounted) return;
      widget.state.assertOwner(_controller);
      final accept = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Fotografia recuperada'),
          content: const Text('Usar a fotografia recuperada nesta oferta?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Descartar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Usar nesta oferta'),
            ),
          ],
        ),
      );
      if (accept == true) {
        widget.state.isPicking = true;
        setState(() => _busy = true);
        try {
          widget.state.id = selection['item_id'] as String;
          await _accept(bytes);
        } finally {
          widget.state.isPicking = false;
          if (mounted) setState(() => _busy = false);
        }
      }
    } catch (_) {
      if (mounted) {
        showCatalogMessage(
          context,
          'Não foi possível recuperar a fotografia anterior.',
        );
      }
    }
  }

  String? _required(String? value, String label, int max) {
    if (value == null || value.trim().isEmpty) return 'Informe $label.';
    if (value.trim().runes.length > max) return 'Use até $max caracteres.';
    return null;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextFormField(
        key: const Key('offer-title'),
        controller: widget.state.title,
        validator: (value) => _required(value, 'o título público', 255),
        decoration: const InputDecoration(labelText: 'Título público'),
      ),
      const SizedBox(height: 16),
      TextFormField(
        key: const Key('offer-description'),
        controller: widget.state.description,
        minLines: 3,
        maxLines: 8,
        validator: (value) => _required(value, 'a descrição da oferta', 10000),
        decoration: const InputDecoration(labelText: 'Descrição da oferta'),
      ),
      const SizedBox(height: 16),
      if (widget.state.original.localityId == null &&
          widget.state.original.community != null)
        Text(
          'Localidade anterior: ${widget.state.original.community}. Selecione na base para confirmar.',
        ),
      LocalitySelectField(
        key: const Key('offer-community'),
        helperText: widget.type == CatalogResourceType.boatTrips
            ? 'Local principal de embarque.'
            : 'Local de prestação ou retirada do serviço.',
        value: widget.state.localityId,
        onChanged: (locality) {
          widget.state.localityId = locality.id;
          widget.state.community.text = locality.displayName;
        },
      ),
      const SizedBox(height: 16),
      Text('Unidade de cobrança: ${widget.unitLabel}'),
      const SizedBox(height: 16),
      const CatalogFieldLabel(text: 'Imagem de capa (opcional)'),
      if (_busy) const LinearProgressIndicator(),
      if (widget.state.imageBytes != null)
        Image.memory(
          widget.state.imageBytes!,
          height: 150,
          fit: BoxFit.cover,
          semanticLabel: 'Prévia da capa',
        ),
      if (widget.state.imageBytes == null &&
          widget.state.original.localCoverPath != null)
        FutureBuilder<Uint8List?>(
          future: _controller.craftImage(widget.state.original.localCoverPath!),
          builder: (_, snapshot) => snapshot.data == null
              ? const Icon(Icons.image_outlined, size: 60)
              : Image.memory(snapshot.data!, height: 150, fit: BoxFit.cover),
        ),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            key: const Key('offer-camera'),
            onPressed: _busy ? null : () => _pick(ImageSource.camera),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Fotografar capa'),
          ),
          TextButton.icon(
            key: const Key('offer-gallery'),
            onPressed: _busy ? null : () => _pick(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Escolher da galeria'),
          ),
        ],
      ),
      const SizedBox(height: 24),
    ],
  );
}
