// Which mod ids a row of the Mod ids page can offer. No DOM, so Node can
// test it (test/web/mod_id_choices_test.mjs).

/// The ids the fix buttons offer: every id the file holds, then the TriOS
/// link's id.
export function idsToOffer(row) {
  const ids = [];
  for (const id of row.idsFound || []) if (!ids.includes(id)) ids.push(id);
  if (row.triosId && !ids.includes(row.triosId)) ids.push(row.triosId);
  return ids;
}

/// Whether the mod is in review because its hand entry differs from the
/// checked id.
export function handDiffers(row) {
  return Boolean(row.status === 'review' && row.hand && row.checkedId && row.hand.gameModId !== row.checkedId);
}

/// The one id a mod to review can be given without a choice, or null: the
/// file holds exactly one id, and the mod has no hand entry in the way.
export function oneIdToUse(row) {
  if (row.status !== 'review' || row.hand) return null;
  const ids = idsToOffer(row);
  return ids.length === 1 ? ids[0] : null;
}
