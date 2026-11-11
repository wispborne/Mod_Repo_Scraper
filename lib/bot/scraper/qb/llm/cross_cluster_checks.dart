import '../models/post_extraction.dart';
import '../plain_spaces.dart';

/// [mod] with the items taken out that another of its clusters rules out.
///
/// Each cluster's own checks run when its answer arrives, and what passes is
/// saved. These checks compare two clusters, so they run here, whenever a
/// saved answer is read, and never change what is saved:
/// - a conflict whose mod is also required or optional is dropped (listing
///   one as a conflict means the model misread the post);
/// - a conflict whose quote is in one of the mod's own changelog entries and
///   says the problem was fixed is dropped (Industrial Evolution's "Made it
///   stop crashing with Arthrs mod");
/// - a nickname, requirement or conflict that is the mod's own name is
///   dropped.
///
/// So when a later read takes a mod out of the requirements, its conflict
/// shows again with no call, and a renamed mod's lists are checked against
/// its new name. Returns [mod] itself when nothing is dropped.
LlmMod checkedAcrossClusters(LlmMod mod) {
  final ownName = mod.name.trim().toLowerCase();
  final ownKey = lettersAndDigits(mod.name);

  final nicknames = mod.nicknames;
  final keptNicknames = nicknames
      ?.where((n) => ownKey.isEmpty || lettersAndDigits(n) != ownKey)
      .toList();

  List<String>? notOwnName(List<String>? names) => names
      ?.where((n) => ownName.isEmpty || n.trim().toLowerCase() != ownName)
      .toList();
  final requirements = mod.requirements;
  final required = notOwnName(requirements?.required);
  final optional = notOwnName(requirements?.optional);

  final conflicts = mod.conflicts;
  List<LlmConflict>? keptConflicts;
  if (conflicts != null) {
    final needed = {
      for (final n in [...?required, ...?optional]) lettersAndDigits(n),
    };
    final changelog =
        mod.release?.changelog?.entries?.values ?? const <String>[];
    keptConflicts = [
      for (final c in conflicts)
        if (!(ownKey.isNotEmpty && lettersAndDigits(c.name) == ownKey) &&
            !needed.contains(lettersAndDigits(c.name)) &&
            !changelogSaysFixed(c.quote, changelog))
          c,
    ];
  }

  final sameNicknames = keptNicknames?.length == nicknames?.length;
  final sameRequired = required?.length == requirements?.required?.length;
  final sameOptional = optional?.length == requirements?.optional?.length;
  final sameConflicts = keptConflicts?.length == conflicts?.length;
  if (sameNicknames && sameRequired && sameOptional && sameConflicts) {
    return mod;
  }

  List<T>? orNull<T>(List<T>? list) =>
      list == null || list.isEmpty ? null : list;
  final checkedRequirements = requirements == null
      ? null
      : LlmRequirements(required: orNull(required), optional: orNull(optional));
  return LlmMod(
    name: mod.name,
    role: mod.role,
    parentMod: mod.parentMod,
    types: mod.types,
    downloads: mod.downloads,
    nicknames: orNull(keptNicknames),
    imageUrl: mod.imageUrl,
    release: mod.release,
    saveCompat: mod.saveCompat,
    requirements: checkedRequirements == null || checkedRequirements.isEmpty
        ? null
        : checkedRequirements,
    conflicts: orNull(keptConflicts),
    aiUse: mod.aiUse,
    sourceCode: mod.sourceCode,
    supportLinks: mod.supportLinks,
    description: mod.description,
  );
}

/// [mods], each checked by [checkedAcrossClusters]. Returns [mods] itself
/// when nothing changed.
List<LlmMod> checkedModsAcrossClusters(List<LlmMod> mods) {
  List<LlmMod>? changed;
  for (var i = 0; i < mods.length; i++) {
    final checked = checkedAcrossClusters(mods[i]);
    if (identical(checked, mods[i]) && changed == null) continue;
    changed ??= mods.sublist(0, i);
    changed.add(checked);
  }
  return changed ?? mods;
}

/// Returns true when [quote] is in one of the mod's [changelog] entries and
/// says the problem was fixed. A changelog lists changes already made, but it
/// can also warn of a problem that still exists — CJY's Toybox says "the new
/// Halo Dynamics 1.8.0 update ... conflicts with CJY" — so a quote from the
/// changelog alone is not enough.
bool changelogSaysFixed(String quote, Iterable<String> changelog) {
  if (!_fixedWords.hasMatch(quote) || _notFixedYet.hasMatch(quote)) {
    return false;
  }
  return changelog.any((notes) => wordsInText(quote, notes));
}

final _fixedWords = RegExp(
    r'\bfix(ed|es)?\b|\bresolved\b|\bstop(s|ped)? crashing\b|\bno longer crash',
    caseSensitive: false);
final _notFixedYet = RegExp(
    r"\b(will|to|not|never|hopefully|eventually)\s+(be\s+)?fix|"
    r"\b(isn'?t|hasn'?t been|haven'?t|not yet) fixed|\bfix (will|is coming)",
    caseSensitive: false);

final RegExp _notLetterOrDigit = RegExp(r'[^\p{L}\p{N}]', unicode: true);
final RegExp _whitespace = RegExp(r'\s+');

/// [s] in lower case with everything but letters and digits taken out.
String lettersAndDigits(String s) =>
    s.toLowerCase().replaceAll(_notLetterOrDigit, '');

/// True when [needle]'s words appear in [text] in the same order, as whole
/// words, with punctuation, list marks and line breaks ignored.
bool wordsInText(String needle, String text) {
  final words = wordsOnly(needle);
  return words.isNotEmpty && ' ${wordsOnly(text)} '.contains(' $words ');
}

/// [s] in lower case with every run of characters that are not letters or
/// digits turned into one space.
String wordsOnly(String s) => plainSpaces(s)
    .toLowerCase()
    .replaceAll(_notLetterOrDigit, ' ')
    .replaceAll(_whitespace, ' ')
    .trim();
