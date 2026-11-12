import 'package:html/dom.dart';

/// How the mod index (topic 177) lays out a category since the forum's boxed
/// tables, which reached today's index and the 0.98a post in November 2026.
/// Each category is a table of its own: a row holding nothing but the bold
/// heading, then a row holding a sentence about the category, a line, and the
/// list of mods.
///
/// ```html
/// <tr><td><b>Standalone Utilities</b></td></tr>
/// <tr><td>These are clients…<br><hr><ul class="bbc_list">…</ul></td></tr>
/// ```
///
/// The older posts write the heading straight above the list in the same cell,
/// and both index parsers still read that first. These two functions are the
/// fallback for the boxed layout, one for each direction the parsers look.

/// The list of mods in the rows below [heading], when [heading] is the only
/// thing in its row. Null when it is not, or when another heading row comes
/// first.
Element? listBelowHeadingRow(Element heading) {
  final row = _rowHeadedBy(heading);
  if (row == null) return null;
  for (var next = row.nextElementSibling; next != null; next = next.nextElementSibling) {
    if (_headingOfRow(next) != null) return null;
    final list = _topList(next);
    if (list != null) return list;
  }
  return null;
}

/// The bold heading in the row above the one holding [list], with any rows
/// between them holding no list of their own. Null when there is none.
Element? headingRowAbove(Element list) {
  final row = _rowOf(list);
  if (row == null) return null;
  for (var previous = row.previousElementSibling; previous != null; previous = previous.previousElementSibling) {
    final heading = _headingOfRow(previous);
    if (heading != null) return heading;
    if (_topList(previous) != null) return null;
  }
  return null;
}

/// The row [heading] heads: the table row whose only content is [heading].
Element? _rowHeadedBy(Element heading) {
  final row = _rowOf(heading);
  return row != null && _headingOfRow(row) == heading ? row : null;
}

/// The table row [element] sits in, when its cell is its parent.
Element? _rowOf(Element element) {
  final cell = element.parent;
  if (cell == null || cell.localName != 'td') return null;
  final row = cell.parent;
  return row != null && row.localName == 'tr' ? row : null;
}

/// The bold heading of a row that holds one cell with nothing in it but bold
/// text. Null for any other row.
Element? _headingOfRow(Element row) {
  final cells = row.children.where((c) => c.localName == 'td').toList();
  if (cells.length != 1) return null;
  final cell = cells.single;
  final children = cell.children;
  if (children.length != 1) return null;
  final bold = children.single;
  if (bold.localName != 'b' && bold.localName != 'strong') return null;
  final text = bold.text.trim();
  if (text.isEmpty || cell.text.trim() != text) return null;
  return bold;
}

/// The first list of mods directly in one of [row]'s cells.
Element? _topList(Element row) {
  for (final cell in row.children.where((c) => c.localName == 'td')) {
    for (final child in cell.children) {
      if (child.localName == 'ul' && child.classes.contains('bbc_list')) return child;
    }
  }
  return null;
}
