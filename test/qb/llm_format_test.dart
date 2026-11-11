import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:mod_repo_scraper/bot/scraper/qb/models/llm_format.dart';
import 'package:test/test.dart';

/// Set this to a copy of `llm-extraction-cache.json` in the old format (schema
/// 6) to run the checks over every saved answer.
const _realStoreVariable = 'LLM_STORE_COPY';

Map<String, dynamic> _old({
  Map<String, dynamic> mod = const {},
  Map<String, dynamic>? extras,
}) =>
    {
      'name': 'Industrial.Evolution',
      'role': 'main',
      ...mod,
      'downloads': mod['downloads'] ?? const [],
      if (extras != null) 'extras': extras,
    };

void main() {
  group('Old to new, one row of the table at a time', () {
    test('isTool becomes types', () {
      expect(modToNewFormat(_old(mod: {'isTool': true}))['types'], ['tool']);
      expect(modToNewFormat(_old(extras: {'version': '1'}))['types'], ['mod']);
    });

    test('requires becomes parentMod', () {
      final m = modToNewFormat(_old(mod: {'role': 'addon', 'requires': 'Base'}));
      expect(m['parentMod'], 'Base');
      expect(m.containsKey('requires'), isFalse);
    });

    test('a download kind becomes type', () {
      final m = modToNewFormat(_old(mod: {
        'downloads': [
          {'url': 'https://a/x.zip', 'label': 'x', 'kind': 'mirror'}
        ]
      }));
      expect(m['downloads'], [
        {'url': 'https://a/x.zip', 'label': 'x', 'type': 'mirror'}
      ]);
    });

    test('a conflict kind becomes type', () {
      final m = modToNewFormat(_old(extras: {
        'conflicts': [
          {'name': 'X', 'quote': 'Not compatible with X', 'kind': 'technical'}
        ]
      }));
      expect(m['conflicts'], [
        {'name': 'X', 'quote': 'Not compatible with X', 'type': 'technical'}
      ]);
    });

    test('image becomes imageUrl', () {
      final m = modToNewFormat(_old(mod: {'image': 'ext:https://i/x.png'}));
      expect(m['imageUrl'], 'ext:https://i/x.png');
    });

    test('version and changelog move into release, and link becomes url', () {
      final m = modToNewFormat(_old(extras: {
        'version': '4.1.b',
        'changelog': {
          'link': 'https://g/releases',
          'entries': {'4.1.b': 'Fixed a crash.'}
        },
      }));
      expect(m['release'], {
        'version': '4.1.b',
        'changelog': {
          'url': 'https://g/releases',
          'entries': {'4.1.b': 'Fixed a crash.'}
        },
      });
    });

    test('adding and removing hold their words and answers', () {
      final m = modToNewFormat(_old(extras: {
        'saveCompatibility': 'Needs a new game',
        'canAdd': 'no',
        'removalCompatibility': 'Safe to remove',
        'canRemove': 'yes',
      }));
      expect(m['saveCompat'], {
        'adding': {'quote': 'Needs a new game', 'answer': 'no'},
        'removing': {'quote': 'Safe to remove', 'answer': 'yes'},
      });
    });

    test('update notes move into saveCompat', () {
      final notes = [
        {'version': '1.0.1', 'quote': 'It is save-compatible.', 'answer': 'yes'}
      ];
      final m = modToNewFormat(_old(extras: {'updateNotes': notes}));
      expect(m['saveCompat'], {'updateNotes': notes});
    });

    test('needs and optionalNeeds become requirements', () {
      final m = modToNewFormat(_old(extras: {
        'needs': ['LazyLib'],
        'optionalNeeds': ['Nexerelin'],
      }));
      expect(m['requirements'], {
        'required': ['LazyLib'],
        'optional': ['Nexerelin'],
      });
    });

    test('an AI use flag optional becomes isOptional', () {
      final m = modToNewFormat(_old(extras: {
        'aiUse': {
          'quote': 'AI portraits are optional',
          'usesAi': true,
          'uses': [
            {'area': 'portraits', 'how': 'generated', 'optional': true}
          ],
        }
      }));
      expect((m['aiUse'] as Map)['uses'], [
        {'area': 'portraits', 'how': 'generated', 'isOptional': true}
      ]);
    });

    test('an empty aiUse stays empty', () {
      final m = modToNewFormat(_old(extras: {'aiUse': <String, dynamic>{}}));
      expect(m['aiUse'], <String, dynamic>{});
    });

    test('license and sourceCode become sourceCode', () {
      final m = modToNewFormat(_old(extras: {
        'license': 'MIT',
        'sourceCode': 'https://github.com/a/b',
      }));
      expect(m['sourceCode'], {'url': 'https://github.com/a/b', 'license': 'MIT'});
    });

    test('descriptionAnchors and summary become description', () {
      final m = modToNewFormat(_old(
        mod: {
          'descriptionAnchors': {'startsWith': 'This mod', 'endsWith': 'all.'}
        },
        extras: {
          'summary': {'sentence': 'Adds ships.'}
        },
      ));
      expect(m['description'], {
        'startsWith': 'This mod',
        'endsWith': 'all.',
        'summary': {'sentence': 'Adds ships.'},
      });
    });
  });

  test('an old entry that fills every field keeps every piece of it', () {
    final old = _fullOldMod();
    final m = modToNewFormat(old);
    expect(m, {
      'name': 'Industrial.Evolution',
      'role': 'addon',
      'parentMod': 'Base',
      'types': ['tool'],
      'downloads': [
        {
          'url': 'https://a/x.zip',
          'label': 'Download',
          'type': 'direct',
          'resolvedDirectUrl': 'https://a/x.zip',
          'sourceHost': 'a',
          'fileName': 'x.zip',
          'confidence': 'high',
          'requiresManualStep': false,
        }
      ],
      'nicknames': ['IndEvo'],
      'imageUrl': 'ext:https://i/x.png',
      'release': {
        'version': '4.1.b',
        'changelog': {
          'url': 'https://g/r',
          'entries': {'4.1.b': 'Fixed a crash.'}
        },
      },
      'saveCompat': {
        'adding': {'quote': 'Needs a new game', 'answer': 'no'},
        'removing': {'quote': 'Breaks saves if removed', 'answer': 'no'},
        'updateNotes': [
          {'version': '4.1.b', 'quote': 'Save compatible', 'answer': 'yes'}
        ],
      },
      'requirements': {
        'required': ['LazyLib'],
        'optional': ['Nexerelin'],
      },
      'conflicts': [
        {'name': 'X', 'quote': 'Limited compatibility with X', 'type': 'withNotes'}
      ],
      'aiUse': {
        'quote': 'Portraits by Midjourney',
        'usesAi': true,
        'uses': [
          {'area': 'portraits', 'how': 'generated', 'extent': 'some', 'isOptional': true}
        ],
        'tools': ['Midjourney'],
      },
      'sourceCode': {'url': 'https://github.com/a/b', 'license': 'MIT'},
      'supportLinks': [
        {'url': 'https://ko-fi.com/a', 'type': 'kofi', 'label': 'Ko-fi'}
      ],
      'description': {
        'startsWith': 'This mod is',
        'endsWith': 'everything!',
        'summary': {'sentence': 'Adds…', 'paragraph': 'Introduces…'},
      },
    });
  });

  test('a mod already in the new format is left as it is', () {
    final m = modToNewFormat(_fullOldMod());
    expect(modToNewFormat(m), same(m));
    final bare = {'name': 'A', 'role': 'main', 'downloads': []};
    expect(modToNewFormat(bare), same(bare));
  });

  test('new to old and back gives the same mod', () {
    final old = _fullOldMod();
    expect(modToOldFormat(modToNewFormat(old)), old);
    // The keys come back in the old order, so a file written from it is the
    // same file.
    expect(jsonEncode(modToOldFormat(modToNewFormat(old))), jsonEncode(old));
  });

  test('a mod that is also a tool gives no isTool in the old format', () {
    final m = {
      'name': 'A',
      'role': 'main',
      'types': ['mod', 'tool'],
      'downloads': [],
    };
    expect(modToOldFormat(m).containsKey('isTool'), isFalse);
  });

  group('Bundles', () {
    test('an old snapshot is converted, even a mod with no extras', () {
      final bundle = {
        'meta': {'generatedAt': '2026-08-01T00:00:00Z'},
        'index': [
          {
            'topicId': 1,
            'llm': {
              'mods': [
                {
                  'name': 'A',
                  'role': 'main',
                  'downloads': [
                    {'url': 'https://a', 'label': '', 'kind': 'direct'}
                  ],
                },
                {'name': 'B', 'role': 'main', 'downloads': []},
              ]
            }
          }
        ],
      };
      final out = bundleToNewFormat(bundle);
      final mods = ((out['index'] as List).first['llm'] as Map)['mods'] as List;
      expect((mods[0]['downloads'] as List).first['type'], 'direct');
      expect(mods[1]['types'], ['mod']);
    });

    test('a bundle with the format marker is left alone', () {
      final bundle = {
        'meta': {'llmFormat': llmFormatVersion},
        'index': [],
      };
      expect(bundleToNewFormat(bundle), same(bundle));
    });

    test('the old bundle loses the marker and gets the old names back', () {
      final newMod = modToNewFormat(_fullOldMod());
      final bundle = {
        'meta': {'generatedAt': 'x', 'llmFormat': llmFormatVersion},
        'index': [
          {
            'topicId': 1,
            'llm': {
              'mods': [newMod]
            }
          }
        ],
      };
      final old = bundleToOldFormat(bundle);
      expect((old['meta'] as Map).containsKey('llmFormat'), isFalse);
      expect(((old['index'] as List).first['llm'] as Map)['mods'],
          [_fullOldMod()]);
    });
  });

  final realStore = Platform.environment[_realStoreVariable];
  group('A copy of the real saved answers', () {
    late Map<String, dynamic> store;
    setUpAll(() {
      store = jsonDecode(File(realStore!).readAsStringSync())
          as Map<String, dynamic>;
    });

    test('converting old to new and back gives every entry back', () {
      var mods = 0;
      for (final entry in store.entries) {
        for (final mod in (entry.value['mods'] as List)) {
          final old = mod as Map<String, dynamic>;
          final back = modToOldFormat(modToNewFormat(old));
          expect(const DeepCollectionEquality().equals(back, old), isTrue,
              reason: '${entry.key} ${old['name']}');
          expect(jsonEncode(back), jsonEncode(old),
              reason: 'key order of ${entry.key} ${old['name']}');
          mods++;
        }
      }
      expect(mods, greaterThan(0));
    });

    test('no extracted info is lost', () {
      final before = <String, int>{};
      final after = <String, int>{};
      void count(Map<String, int> into, String key, Object? value) {
        if (value == null) return;
        if (value is List && value.isEmpty) return;
        into[key] = (into[key] ?? 0) + 1;
      }

      for (final entry in store.values) {
        for (final mod in (entry['mods'] as List)) {
          final old = mod as Map<String, dynamic>;
          final x = (old['extras'] as Map?) ?? const {};
          final n = modToNewFormat(old);
          Map at(String k) => (n[k] as Map?) ?? const {};
          final pairs = <String, (Object?, Object?)>{
            'tool': (old['isTool'], (n['types'] as List).contains('tool') ? true : null),
            'parent': (old['requires'], n['parentMod']),
            'image': (old['image'], n['imageUrl']),
            'nicknames': (old['nicknames'], n['nicknames']),
            'downloads': (old['downloads'], n['downloads']),
            'version': (x['version'], at('release')['version']),
            'changelog link': ((x['changelog'] as Map?)?['link'],
                (at('release')['changelog'] as Map?)?['url']),
            'changelog entries': ((x['changelog'] as Map?)?['entries'],
                (at('release')['changelog'] as Map?)?['entries']),
            'adding': (x['saveCompatibility'],
                (at('saveCompat')['adding'] as Map?)?['quote']),
            'canAdd': (x['canAdd'], (at('saveCompat')['adding'] as Map?)?['answer']),
            'removing': (x['removalCompatibility'],
                (at('saveCompat')['removing'] as Map?)?['quote']),
            'canRemove':
                (x['canRemove'], (at('saveCompat')['removing'] as Map?)?['answer']),
            'updateNotes': (x['updateNotes'], at('saveCompat')['updateNotes']),
            'needs': (x['needs'], at('requirements')['required']),
            'optionalNeeds': (x['optionalNeeds'], at('requirements')['optional']),
            'conflicts': (x['conflicts'], n['conflicts']),
            'aiUse': (x['aiUse'], n['aiUse']),
            'sourceCode': (x['sourceCode'], at('sourceCode')['url']),
            'license': (x['license'], at('sourceCode')['license']),
            'supportLinks': (x['supportLinks'], n['supportLinks']),
            'summary': (x['summary'], at('description')['summary']),
            'anchors': ((old['descriptionAnchors'] as Map?)?['startsWith'],
                at('description')['startsWith']),
          };
          for (final p in pairs.entries) {
            count(before, p.key, p.value.$1);
            count(after, p.key, p.value.$2);
          }
        }
      }
      // ignore: avoid_print
      print('Fields before and after: $before');
      expect(after, before);
    });
  }, skip: realStore == null ? 'Set $_realStoreVariable to run' : false);
}

Map<String, dynamic> _fullOldMod() => {
      'name': 'Industrial.Evolution',
      'role': 'addon',
      'isTool': true,
      'nicknames': ['IndEvo'],
      'requires': 'Base',
      'downloads': [
        {
          'url': 'https://a/x.zip',
          'label': 'Download',
          'kind': 'direct',
          'resolvedDirectUrl': 'https://a/x.zip',
          'sourceHost': 'a',
          'fileName': 'x.zip',
          'confidence': 'high',
          'requiresManualStep': false,
        }
      ],
      'image': 'ext:https://i/x.png',
      'extras': {
        'version': '4.1.b',
        'changelog': {
          'link': 'https://g/r',
          'entries': {'4.1.b': 'Fixed a crash.'}
        },
        'supportLinks': [
          {'url': 'https://ko-fi.com/a', 'type': 'kofi', 'label': 'Ko-fi'}
        ],
        'license': 'MIT',
        'sourceCode': 'https://github.com/a/b',
        'saveCompatibility': 'Needs a new game',
        'updateNotes': [
          {'version': '4.1.b', 'quote': 'Save compatible', 'answer': 'yes'}
        ],
        'removalCompatibility': 'Breaks saves if removed',
        'canAdd': 'no',
        'canRemove': 'no',
        'summary': {'sentence': 'Adds…', 'paragraph': 'Introduces…'},
        'needs': ['LazyLib'],
        'optionalNeeds': ['Nexerelin'],
        'conflicts': [
          {'name': 'X', 'quote': 'Limited compatibility with X', 'kind': 'withNotes'}
        ],
        'aiUse': {
          'quote': 'Portraits by Midjourney',
          'usesAi': true,
          'uses': [
            {'area': 'portraits', 'how': 'generated', 'extent': 'some', 'optional': true}
          ],
          'tools': ['Midjourney'],
        },
      },
      'descriptionAnchors': {'startsWith': 'This mod is', 'endsWith': 'everything!'},
    };
