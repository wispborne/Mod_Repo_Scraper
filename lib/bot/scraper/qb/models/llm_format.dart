/// Converts the LLM's saved mods between the old answer format and the new
/// one.
///
/// The old format is the one every answer was saved in up to schema 6 of
/// `llm-extraction-cache.json`, and the one every bundle snapshot without
/// `meta.llmFormat` holds. `forum-data-bundle.json` stays in it, for the TriOS
/// installs that read it. The new format nests each cluster's fields in an
/// object of its own (`release`, `saveCompat`, `requirements`, `sourceCode`,
/// `description`) and renames the rest; see [modToNewFormat] for the table.
///
/// Both directions work on plain maps, so they need no model classes and can
/// read data no class would accept any more.
library;

/// The value of `meta.llmFormat` in a bundle written in the new format. A
/// bundle or snapshot without it is in the old format.
const int llmFormatVersion = 2;

/// Old mod keys that the new format does not have. A mod map with any of them
/// is in the old format.
const Set<String> _oldOnlyKeys = {
  'extras',
  'requires',
  'image',
  'isTool',
  'descriptionAnchors',
};

/// True when [mod] is in the old format: it has a key only the old format
/// has, or a download that names its type `kind`. A mod with neither, such
/// as one with a name, a role and no downloads, reads the same either way.
bool isOldFormatMod(Map<String, dynamic> mod) {
  if (mod.keys.any(_oldOnlyKeys.contains)) return true;
  final downloads = mod['downloads'];
  if (downloads is List) {
    for (final d in downloads) {
      if (d is Map && d.containsKey('kind') && !d.containsKey('type')) {
        return true;
      }
    }
  }
  return false;
}

/// One mod map in the new format, from one in the old.
///
/// | Old | New |
/// |---|---|
/// | `isTool` (yes/no) | `types` (`["mod"]` or `["tool"]`) |
/// | `requires` | `parentMod` |
/// | `downloads[].kind`, `conflicts[].kind` | `type` |
/// | `image` | `imageUrl` |
/// | `extras.version`, `extras.changelog` | `release.version`, `release.changelog` |
/// | `changelog.link` | `changelog.url` |
/// | `saveCompatibility`, `canAdd` | `saveCompat.adding.quote`, `.answer` |
/// | `removalCompatibility`, `canRemove` | `saveCompat.removing.quote`, `.answer` |
/// | `updateNotes` | `saveCompat.updateNotes` |
/// | `needs`, `optionalNeeds` | `requirements.required`, `requirements.optional` |
/// | `aiUse.uses[].optional` | `isOptional` |
/// | `license`, `sourceCode` | `sourceCode.license`, `sourceCode.url` |
/// | `descriptionAnchors`, `summary` | `description.startsWith`, `.endsWith`, `.summary` |
///
/// A mod already in the new format is returned unchanged. An empty `aiUse`
/// stays an empty `aiUse`: it means the post was read for it and says nothing.
Map<String, dynamic> modToNewFormat(Map<String, dynamic> mod) {
  if (!isOldFormatMod(mod)) return mod;
  final extras = _map(mod['extras']) ?? const <String, dynamic>{};
  final out = <String, dynamic>{};

  out['name'] = mod['name'] ?? '';
  out['role'] = mod['role'] ?? 'main';
  _put(out, 'parentMod', mod['requires']);
  out['types'] = mod['isTool'] == true ? ['tool'] : ['mod'];
  out['downloads'] = [
    for (final d in _list(mod['downloads']))
      if (d is Map) _renamed(_stringKeyed(d), 'kind', 'type'),
  ];
  _put(out, 'nicknames', mod['nicknames']);
  _put(out, 'imageUrl', mod['image']);

  final changelog = _map(extras['changelog']);
  final release = <String, dynamic>{};
  _put(release, 'version', extras['version']);
  if (changelog != null) {
    final cl = <String, dynamic>{};
    _put(cl, 'url', changelog['link']);
    _put(cl, 'entries', changelog['entries']);
    if (cl.isNotEmpty) release['changelog'] = cl;
  }
  _putObject(out, 'release', release);

  final saveCompat = <String, dynamic>{};
  if (extras['saveCompatibility'] != null) {
    saveCompat['adding'] = <String, dynamic>{
      'quote': extras['saveCompatibility'],
      if (extras['canAdd'] != null) 'answer': extras['canAdd'],
    };
  }
  if (extras['removalCompatibility'] != null) {
    saveCompat['removing'] = <String, dynamic>{
      'quote': extras['removalCompatibility'],
      if (extras['canRemove'] != null) 'answer': extras['canRemove'],
    };
  }
  _put(saveCompat, 'updateNotes', extras['updateNotes']);
  _putObject(out, 'saveCompat', saveCompat);

  final requirements = <String, dynamic>{};
  _put(requirements, 'required', extras['needs']);
  _put(requirements, 'optional', extras['optionalNeeds']);
  _putObject(out, 'requirements', requirements);

  if (extras['conflicts'] case final List conflicts) {
    out['conflicts'] = [
      for (final c in conflicts)
        if (c is Map) _renamed(_stringKeyed(c), 'kind', 'type'),
    ];
  }

  if (_map(extras['aiUse']) case final aiUse?) {
    out['aiUse'] = {
      for (final e in aiUse.entries)
        e.key: e.key == 'uses'
            ? [
                for (final u in _list(e.value))
                  if (u is Map) _renamed(_stringKeyed(u), 'optional', 'isOptional'),
              ]
            : e.value,
    };
  }

  final sourceCode = <String, dynamic>{};
  _put(sourceCode, 'url', extras['sourceCode']);
  _put(sourceCode, 'license', extras['license']);
  _putObject(out, 'sourceCode', sourceCode);

  _put(out, 'supportLinks', extras['supportLinks']);

  final anchors = _map(mod['descriptionAnchors']);
  final description = <String, dynamic>{};
  if (anchors != null) {
    _put(description, 'startsWith', anchors['startsWith']);
    _put(description, 'endsWith', anchors['endsWith']);
  }
  _put(description, 'summary', extras['summary']);
  _putObject(out, 'description', description);

  return out;
}

/// One mod map in the old format, from one in the new: [modToNewFormat] run
/// backwards, with the keys in the order the old format wrote them, so a file
/// written from it is the file the old code wrote.
///
/// `types` gives `isTool: true` only when it holds `tool` and not `mod`. A
/// mod in the old format is returned unchanged.
Map<String, dynamic> modToOldFormat(Map<String, dynamic> mod) {
  if (isOldFormatMod(mod)) return mod;
  final types = _list(mod['types']);
  final release = _map(mod['release']) ?? const <String, dynamic>{};
  final changelog = _map(release['changelog']);
  final saveCompat = _map(mod['saveCompat']) ?? const <String, dynamic>{};
  final adding = _map(saveCompat['adding']);
  final removing = _map(saveCompat['removing']);
  final requirements = _map(mod['requirements']) ?? const <String, dynamic>{};
  final sourceCode = _map(mod['sourceCode']) ?? const <String, dynamic>{};
  final description = _map(mod['description']) ?? const <String, dynamic>{};

  final extras = <String, dynamic>{};
  _put(extras, 'version', release['version']);
  if (changelog != null) {
    final cl = <String, dynamic>{};
    _put(cl, 'link', changelog['url']);
    _put(cl, 'entries', changelog['entries']);
    if (cl.isNotEmpty) extras['changelog'] = cl;
  }
  _put(extras, 'supportLinks', mod['supportLinks']);
  _put(extras, 'license', sourceCode['license']);
  _put(extras, 'sourceCode', sourceCode['url']);
  _put(extras, 'saveCompatibility', adding?['quote']);
  _put(extras, 'updateNotes', saveCompat['updateNotes']);
  _put(extras, 'removalCompatibility', removing?['quote']);
  _put(extras, 'canAdd', adding?['answer']);
  _put(extras, 'canRemove', removing?['answer']);
  _put(extras, 'summary', description['summary']);
  _put(extras, 'needs', requirements['required']);
  _put(extras, 'optionalNeeds', requirements['optional']);
  if (mod['conflicts'] case final List conflicts) {
    extras['conflicts'] = [
      for (final c in conflicts)
        if (c is Map) _renamed(_stringKeyed(c), 'type', 'kind'),
    ];
  }
  if (_map(mod['aiUse']) case final aiUse?) {
    extras['aiUse'] = {
      for (final e in aiUse.entries)
        e.key: e.key == 'uses'
            ? [
                for (final u in _list(e.value))
                  if (u is Map) _renamed(_stringKeyed(u), 'isOptional', 'optional'),
              ]
            : e.value,
    };
  }

  final out = <String, dynamic>{};
  out['name'] = mod['name'] ?? '';
  out['role'] = mod['role'] ?? 'main';
  if (types.contains('tool') && !types.contains('mod')) out['isTool'] = true;
  _put(out, 'nicknames', mod['nicknames']);
  _put(out, 'requires', mod['parentMod']);
  out['downloads'] = [
    for (final d in _list(mod['downloads']))
      if (d is Map) _renamed(_stringKeyed(d), 'type', 'kind'),
  ];
  _put(out, 'image', mod['imageUrl']);
  if (extras.isNotEmpty) out['extras'] = extras;
  if (description['startsWith'] != null || description['endsWith'] != null) {
    out['descriptionAnchors'] = {
      'startsWith': description['startsWith'] ?? '',
      'endsWith': description['endsWith'] ?? '',
    };
  }
  return out;
}

/// [bundle], a bundle or bundle snapshot as a map, with its LLM mods in the
/// new format. A bundle that already carries `meta.llmFormat` is returned as
/// it is. The maps inside are copied, never changed in place.
Map<String, dynamic> bundleToNewFormat(Map<String, dynamic> bundle) {
  final meta = _map(bundle['meta']);
  if (meta != null && meta['llmFormat'] != null) return bundle;
  return _withMods(bundle, _toNewUnconditionally);
}

/// True when [bundle] carries the format marker, so its mods are in the new
/// format.
bool isNewFormatBundle(Map<String, dynamic> bundle) =>
    _map(bundle['meta'])?['llmFormat'] != null;

/// One `index` row of a bundle with no format marker, with its LLM mods in
/// the new format. For reading one topic out of an old snapshot without
/// converting all of it.
Map<String, dynamic> indexRowToNewFormat(Map<String, dynamic> row) {
  final llm = _map(row['llm']);
  if (llm == null) return row;
  return {
    ...row,
    'llm': {
      ...llm,
      'mods': [
        for (final m in _list(llm['mods']))
          if (m is Map) _toNewUnconditionally(_stringKeyed(m)) else m,
      ],
    },
  };
}

/// [bundle] in the new format, written for old readers: every LLM mod back in
/// the old format, and no `meta.llmFormat`.
Map<String, dynamic> bundleToOldFormat(Map<String, dynamic> bundle) {
  final out = _withMods(bundle, modToOldFormat);
  final meta = _map(out['meta']);
  if (meta != null && meta.containsKey('llmFormat')) {
    out['meta'] = Map<String, dynamic>.of(meta)..remove('llmFormat');
  }
  return out;
}

/// Keys only the new format has.
const Set<String> _newOnlyKeys = {
  'parentMod',
  'types',
  'imageUrl',
  'release',
  'saveCompat',
  'requirements',
  'sourceCode',
  'description',
};

/// Inside a bundle with no format marker, a mod with nothing that says which
/// format it is in (a name, a role and no downloads) is read as old. A mod
/// with a key only the new format has is left as it is.
Map<String, dynamic> _toNewUnconditionally(Map<String, dynamic> mod) {
  final converted = modToNewFormat(mod);
  if (!identical(converted, mod) || mod.keys.any(_newOnlyKeys.contains)) {
    return converted;
  }
  final downloads = mod['downloads'];
  if (downloads is List &&
      downloads.any((d) => d is Map && d.containsKey('type'))) {
    return converted;
  }
  return modToNewFormat({...mod, 'extras': const <String, dynamic>{}});
}

Map<String, dynamic> _withMods(Map<String, dynamic> bundle,
    Map<String, dynamic> Function(Map<String, dynamic>) convert) {
  List<dynamic> mods(Object? raw) => [
        for (final m in _list(raw))
          if (m is Map) convert(_stringKeyed(m)) else m,
      ];

  final out = Map<String, dynamic>.of(bundle);
  if (bundle['index'] case final List index) {
    out['index'] = [
      for (final item in index)
        if (item is Map && _map(item['llm']) != null)
          {
            ..._stringKeyed(item),
            'llm': {
              ..._map(item['llm'])!,
              'mods': mods(_map(item['llm'])!['mods']),
            },
          }
        else
          item,
    ];
  }
  if (bundle['discordThreads'] case final List threads) {
    out['discordThreads'] = [
      for (final t in threads)
        if (t is Map) {..._stringKeyed(t), 'mods': mods(t['mods'])} else t,
    ];
  }
  return out;
}

Map<String, dynamic>? _map(Object? value) =>
    value is Map ? _stringKeyed(value) : null;

Map<String, dynamic> _stringKeyed(Map value) => value is Map<String, dynamic>
    ? value
    : {for (final e in value.entries) e.key.toString(): e.value};

List<dynamic> _list(Object? value) => value is List ? value : const [];

void _put(Map<String, dynamic> map, String key, Object? value) {
  if (value != null) map[key] = value;
}

void _putObject(
    Map<String, dynamic> map, String key, Map<String, dynamic> value) {
  if (value.isNotEmpty) map[key] = value;
}

/// [map] with [from] renamed to [to], in the same place among its keys. When
/// [to] is already there, [map] is returned as it is.
Map<String, dynamic> _renamed(Map<String, dynamic> map, String from, String to) {
  if (!map.containsKey(from) || map.containsKey(to)) return map;
  return {
    for (final e in map.entries)
      if (e.key == from) to: e.value else e.key: e.value,
  };
}
