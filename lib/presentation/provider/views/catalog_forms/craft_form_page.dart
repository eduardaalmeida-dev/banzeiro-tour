import 'package:flutter/material.dart';

import '../../../../domain/provider_catalog/catalog_validation.dart';
import '../../../../domain/provider_catalog/models.dart';
import '../../state/provider_catalog_controller.dart';
import '../../state/provider_catalog_scope.dart';
import 'provider_form_widgets.dart';

export 'offer_presentation_fields.dart'
    show CraftPhotoPicker, DeviceCraftPhotoPicker;
import 'offer_presentation_fields.dart';
import '../../../../domain/offline_sync/offline_models.dart';

class CraftFormPage extends StatefulWidget {
  CraftFormPage({
    super.key,
    this.controller,
    this.initial,
    CraftPhotoPicker? photoPicker,
  }) : photoPicker = photoPicker ?? DeviceCraftPhotoPicker();

  final ProviderCatalogController? controller;
  final Craft? initial;
  final CraftPhotoPicker photoPicker;

  @override
  State<CraftFormPage> createState() => _CraftFormPageState();
}

class _CraftFormPageState extends State<CraftFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  CraftMaterial? _material;
  late final _offer = OfferFormState(
    initial: widget.initial?.presentation,
    id: widget.initial?.id,
  );
  var _quantity = 1;
  var _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _nameController.text = initial.name;
      _priceController.text = initial.price.toString();
      _material = initial.rawMaterial;
      _quantity = initial.quantity;
    }
    _nameController.addListener(
      () => _offer.suggestTitle(_nameController.text),
    );
    _offer.suggestTitle(_nameController.text);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _offer.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final materialError = _material == null
        ? 'Selecione a matéria-prima.'
        : null;
    if (_isSubmitting ||
        _offer.isPicking ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    if (materialError != null) {
      showCatalogMessage(context, materialError);
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final id = _offer.id;
      _offer.assertOwner(widget.controller ?? ProviderCatalogScope.of(context));
      await (widget.controller ?? ProviderCatalogScope.of(context)).createCraft(
        Craft(
          id: id,
          photoPath: widget.initial?.photoPath ?? CraftImagePath.placeholder,
          presentation: _offer.presentation('piece'),
          syncMetadata:
              widget.initial?.syncMetadata ?? const CatalogSyncMetadata(),
          name: _nameController.text.trim(),
          rawMaterial: _material!,
          quantity: _quantity,
          price: double.parse(_priceController.text.replaceAll(',', '.')),
        ),
        imageBytes: _offer.imageBytes,
      );
      if (!mounted) {
        return;
      }
      showCatalogMessage(
        context,
        'Salvo localmente. Pendente de sincronização.',
      );
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        showCatalogMessage(
          context,
          'Não foi possível salvar a peça. Tente novamente.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      inaccessibleOfferForm(
        context,
        widget.controller,
        widget.initial?.syncMetadata,
      ) ??
      ProviderFormScaffold(
        title: widget.initial == null
            ? 'Nova Peça de Artesanato'
            : 'Editar Artesanato',
        submitLabel: 'COLOCAR NA VITRINE COMUNITÁRIA',
        onSubmit: _isSubmitting ? null : _submit,
        isSubmitting: _isSubmitting,
        body: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OfferPresentationFields(
                state: _offer,
                unitLabel: 'por peça',
                type: CatalogResourceType.crafts,
                controller: widget.controller,
                photoPicker: widget.photoPicker,
              ),
              CatalogTextField(
                controller: _nameController,
                label: 'Nome da Peça',
                icon: Icons.diamond_outlined,
                hint: 'ex: Colar de Jarina',
                validator: (value) =>
                    CatalogValidation.requiredText(value, 'o nome da peça'),
              ),
              const SizedBox(height: 20),
              CatalogChoicePills<CraftMaterial>(
                label: 'Matéria-prima',
                value: _material,
                onChanged: (value) => setState(() => _material = value),
                choices: CraftMaterial.values
                    .map(
                      (material) =>
                          CatalogChoice(value: material, label: material.label),
                    )
                    .toList(growable: false),
              ),
              const SizedBox(height: 20),
              CatalogStepper(
                label: 'Quantidade',
                value: _quantity,
                suffix: 'peças',
                onDecrease: _quantity <= (widget.initial == null ? 1 : 0)
                    ? null
                    : () => setState(() => _quantity--),
                onIncrease: _quantity == 99
                    ? null
                    : () => setState(() => _quantity++),
              ),
              const SizedBox(height: 20),
              CatalogTextField(
                controller: _priceController,
                label: 'Preço (R\$)',
                icon: Icons.attach_money_rounded,
                hint: '0,00',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: CatalogValidation.positivePrice,
              ),
            ],
          ),
        ),
      );
}
