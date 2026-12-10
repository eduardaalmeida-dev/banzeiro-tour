class Locality {
  const Locality({
    required this.id,
    required this.name,
    required this.kind,
    required this.municipalityId,
    required this.municipalityName,
    required this.active,
  });

  final String id;
  final String name;
  final String kind;
  final String municipalityId;
  final String municipalityName;
  final bool active;

  bool get isMunicipality => kind == 'municipality';
  String get displayName =>
      isMunicipality ? '$name, AM' : '$name — $municipalityName, AM';
  bool matches(String query) =>
      normalizeLocalityText(displayName).contains(normalizeLocalityText(query));
}

String normalizeLocalityText(String value) {
  const accented = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const plain = 'aaaaaeeeeiiiiooooouuuuc';
  final lower = value.toLowerCase();
  return lower
      .split('')
      .map((c) {
        final index = accented.indexOf(c);
        return index < 0 ? c : plain[index];
      })
      .join()
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
}

class LocalitySnapshot {
  LocalitySnapshot._(this.version, this.raw, this.items);
  final int version;
  final Map<String, dynamic> raw;
  final List<Locality> items;

  factory LocalitySnapshot.fromMap(Map<dynamic, dynamic> source) {
    final version = source['version'];
    final data = source['data'];
    if (version is! int || version < 1 || data is! List || data.isEmpty) {
      throw const FormatException('Base de localidades inválida.');
    }
    final rows = <String, Map<dynamic, dynamic>>{};
    for (final item in data) {
      if (item is! Map ||
          item['id'] is! String ||
          item['name'] is! String ||
          (item['name'] as String).trim().isEmpty ||
          item['state'] != 'AM' ||
          item['active'] is! bool ||
          !['municipality', 'community'].contains(item['kind']) ||
          item['catalog_version'] is! int ||
          item['catalog_version'] < 1 ||
          item['catalog_version'] > version ||
          item['sources'] is! List ||
          (item['sources'] as List).isEmpty ||
          rows.containsKey(item['id']) ||
          !RegExp(r'^am-[a-z0-9-]{1,117}$').hasMatch(item['id'] as String)) {
        throw const FormatException('Registro de localidade inválido.');
      }
      rows[item['id'] as String] = item;
    }
    final items = <Locality>[];
    for (final row in rows.values) {
      final community = row['kind'] == 'community';
      final parent = rows[row['parent_id']];
      if ((community && (parent == null || parent['kind'] != 'municipality')) ||
          (!community && row['parent_id'] != null)) {
        throw const FormatException('Hierarquia de localidades inválida.');
      }
      items.add(
        Locality(
          id: row['id'],
          name: row['name'],
          kind: row['kind'],
          municipalityId: community ? parent!['id'] : row['id'],
          municipalityName: community ? parent!['name'] : row['name'],
          active: row['active'],
        ),
      );
    }
    items.sort(
      (a, b) =>
          normalizeLocalityText(a.displayName)
              .compareTo(normalizeLocalityText(b.displayName)),
    );
    return LocalitySnapshot._(
      version,
      Map<String, dynamic>.from(source),
      List.unmodifiable(items),
    );
  }
}
