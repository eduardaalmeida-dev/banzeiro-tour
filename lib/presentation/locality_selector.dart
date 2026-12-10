import 'package:flutter/material.dart';

import '../data/repositories/locality_repository.dart';
import '../domain/provider_catalog/locality.dart';
import 'offline_sync_scope.dart';

class LocalitySelection {
  const LocalitySelection(this.locality);
  final Locality? locality;
}

Future<LocalitySelection?> showLocalityPicker(
  BuildContext context,
  LocalityRepository repository, {
  bool allowAll = false,
}) async {
  await repository.initialize();
  if (!context.mounted) return null;
  return showModalBottomSheet<LocalitySelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _LocalityPicker(repository: repository, allowAll: allowAll),
  );
}

class _LocalityPicker extends StatefulWidget {
  const _LocalityPicker({required this.repository, required this.allowAll});
  final LocalityRepository repository;
  final bool allowAll;
  @override
  State<_LocalityPicker> createState() => _LocalityPickerState();
}

class _LocalityPickerState extends State<_LocalityPicker> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final items = widget.repository.items
        .where((item) => item.active && item.matches(_query))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Escolher localidade',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                key: const Key('locality-search'),
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  labelText: 'Buscar comunidade ou município',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            if (widget.allowAll && _query.isEmpty)
              ListTile(
                key: const Key('locality-all'),
                title: const Text('Todas as localidades'),
                onTap: () =>
                    Navigator.pop(context, const LocalitySelection(null)),
              ),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Text('Localidade não encontrada na base.'),
                    )
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return ListTile(
                          key: Key('locality-option-${item.id}'),
                          leading: Icon(
                            item.isMunicipality
                                ? Icons.location_city_outlined
                                : Icons.forest_outlined,
                          ),
                          title: Text(item.name),
                          subtitle: Text(
                            '${item.municipalityName}, AM • ${item.isMunicipality ? 'Município' : 'Comunidade'}',
                          ),
                          onTap: () =>
                              Navigator.pop(context, LocalitySelection(item)),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class LocalitySelectField extends StatefulWidget {
  const LocalitySelectField({
    super.key,
    this.value,
    required this.onChanged,
    this.repository,
    this.helperText,
  });
  final String? value;
  final ValueChanged<Locality> onChanged;
  final LocalityRepository? repository;
  final String? helperText;
  @override
  State<LocalitySelectField> createState() => _LocalitySelectFieldState();
}

class _LocalitySelectFieldState extends State<LocalitySelectField> {
  LocalityRepository? _repository;
  Future<void>? _ready;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final repository =
        widget.repository ??
        OfflineSyncScope.maybeOf(context)?.repositories.localities ??
        LocalityRepository.bundled;
    if (identical(repository, _repository)) return;
    _repository?.removeListener(_updated);
    _repository = repository;
    repository.addListener(_updated);
    _ready = repository.initialize();
  }

  void _updated() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _repository?.removeListener(_updated);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ready,
    builder: (context, snapshot) {
      final ready =
          snapshot.connectionState == ConnectionState.done &&
          !snapshot.hasError;
      return FormField<String>(
        initialValue: widget.value,
        validator: (value) => !ready || _repository!.find(value)?.active != true
            ? 'Selecione uma comunidade/localidade ativa.'
            : null,
        builder: (field) {
          final selected = _repository!.find(field.value);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                key: const Key('locality-select-open'),
                onTap: !ready
                    ? null
                    : () async {
                        final result = await showLocalityPicker(
                          context,
                          _repository!,
                        );
                        final locality = result?.locality;
                        if (locality == null || !mounted) return;
                        field.didChange(locality.id);
                        widget.onChanged(locality);
                      },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Comunidade/localidade',
                    helperText: widget.helperText,
                    errorText: field.errorText,
                    suffixIcon: const Icon(Icons.arrow_drop_down),
                  ),
                  child: Text(
                    selected == null
                        ? 'Selecione na base de localidades'
                        : '${selected.displayName}${selected.active ? '' : ' (indisponível)'}',
                  ),
                ),
              ),
              if (!ready && !snapshot.hasError) const LinearProgressIndicator(),
              if (snapshot.hasError)
                TextButton(
                  onPressed: () =>
                      setState(() => _ready = _repository!.initialize()),
                  child: const Text(
                    'Não foi possível carregar. Tentar novamente',
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}
