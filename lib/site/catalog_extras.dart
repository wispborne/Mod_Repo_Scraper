import 'models/catalog_extras.dart';
import 'public_data_builder.dart';

/// The file name used in the outputs folder beside `mod-catalog.json`.
const catalogExtrasFileName = 'mod-catalog-extras.json';

/// Copies mod details for TriOS from [PublicSiteData.details].
/// Creates one record per mod, using the values from the website build.
CatalogExtras buildCatalogExtras(PublicSiteData data) {
  List<T>? orNull<T>(List<T>? list) => list == null || list.isEmpty ? null : list;

  return CatalogExtras(
    generatedAt: data.list.generatedAt,
    mods: {
      for (final MapEntry(key: id, value: detail) in data.details.entries)
        id: CatalogExtrasMod(
          displayName: detail.listing.displayName,
          summary: detail.listing.summaryIsGenerated ? null : detail.listing.summary,
          categories: orNull(detail.listing.categories),
          rawCategories: orNull(detail.rawCategories),
          otherAuthorNames: detail.listing.otherAuthorNames.isEmpty ? null : detail.listing.otherAuthorNames,
          addedOn: detail.listing.addedOn,
          editedOn: detail.listing.editedOn,
          lastReleaseDate: detail.listing.lastReleaseDate,
          releases: orNull(detail.releases),
          requirements: detail.requirements,
          conflicts: orNull(detail.conflicts),
          types: data.types[id],
          saveCompat: detail.saveCompat,
          aiUse: detail.aiUse,
          sameNameMods: orNull(detail.sameNameMods),
          gallery: orNull(detail.gallery),
        ),
    },
  );
}
