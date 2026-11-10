## MODIFIED Requirements

### Requirement: Each AI use is sorted into fixed fields
The system SHALL record the AI uses described in the quoted statement as a list. Each use SHALL have an `area`, one of `portraits`, `illustrations`, `sprites`, `icons`, `music`, `voice`, `writing`, `translation`, `code` or `other`. Each use MAY have:
- `how`, one of `generated`, `edited` or `assisted`;
- `extent`, one of `all`, `most` or `some`;
- an `isOptional` flag, written only when `true`.

A value outside these lists SHALL be dropped. A use with an unknown `area` SHALL be dropped. Fields the quote does not support SHALL be left out. An answer saved with the flag under its old name `optional` SHALL be read as `isOptional`.

#### Scenario: Several areas in one statement
- **WHEN** a post says the portraits "were generated with DALL·E 3 and edited by hand" and "LLMs were used for grammar and syntax passes on written text, and code assistance"
- **THEN** that mod's uses SHALL include `portraits` with `how: edited`, `writing` with `how: assisted`, and `code` with `how: assisted`

#### Scenario: An optional AI part
- **WHEN** a post says its AI-generated portraits are an optional extra the player can install
- **THEN** the `portraits` use SHALL have `isOptional: true`

#### Scenario: The amount is not stated
- **WHEN** a post says AI was used for music and gives no amount
- **THEN** the `music` use SHALL have no `extent`

#### Scenario: An unknown area
- **WHEN** the model returns a use whose `area` is not one of the listed values
- **THEN** that use SHALL be dropped

#### Scenario: An answer saved under the old name
- **WHEN** a saved use has `optional: true`
- **THEN** it is read as `isOptional: true`
