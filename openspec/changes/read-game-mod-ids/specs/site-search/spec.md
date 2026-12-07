## ADDED Requirements

### Requirement: Mod ids can be searched
A mod's mod id, when it has one, SHALL be one of its search terms, cleaned up like every other term. A search for the whole mod id SHALL rank the mod like a search for its whole name. `id` SHALL be a field key that matches the mod id alone. It SHALL be offered in the search term suggestions, and SHALL suggest no values, because any text is allowed.

#### Scenario: Typing an id from a crash log
- **WHEN** a reader types `lw_lazylib`
- **THEN** LazyLib is listed first

#### Scenario: The id term
- **WHEN** a reader types `id:magiclib`
- **THEN** only mods whose mod id holds "magiclib" are listed, and not mods that merely mention MagicLib
