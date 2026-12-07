## MODIFIED Requirements

### Requirement: Config keys follow one naming scheme
Every key in `config.properties` SHALL be snake_case and SHALL start with the prefix of the group it belongs to — `modrepo_` for the ModRepo pipeline (including the Discord and Nexus auth tokens, which only ModRepo uses), `qb_` for the QB pipeline, `llm_` for QB LLM extraction, and `modfiles_` for reading mod files — except `log_level`, which is global. Pipeline and source on/off switches SHALL end in `_enabled` (`modrepo_enabled`, `modrepo_forums_enabled`, `qb_enabled`, `llm_enabled`, `modfiles_enabled`). The per-board page limits SHALL share one word order: `qb_max_pages_main`, `qb_max_pages_lesser`, `qb_max_pages_libraries`.

#### Scenario: Renamed keys are read
- **WHEN** a config file uses the new key names (for example `modrepo_enabled`, `modrepo_discord_auth_token`, `qb_enabled`, `qb_max_pages_lesser`, `llm_enabled`, `llm_reprocess_only`)
- **THEN** each value loads into the matching `BotConfig` field and drives the same behavior its old-named key drove before

#### Scenario: Old key names no longer work
- **WHEN** a config file uses an old key name (for example `enable_mod_repo`, `use_cached`, `discord_serverId`, `qb_lesser_board_max_pages`, `enable_llm`, or the aliases `generate_debug_html` / `openrouter_api_token`)
- **THEN** the value is not loaded, the built-in default applies, and the key is reported as unknown at startup

## ADDED Requirements

### Requirement: Mod file reading keys
The config SHALL recognise these keys, each listed in `config.example.properties` with a plain note and in the Settings page's catalogue:
- `modfiles_enabled` (command line and cron only, default `false`): the scheduled run reads mod files after its other steps.
- `modfiles_max_file_mb` (limit, default `1024`, minimum 1): the largest file downloaded whole.
- `modfiles_max_download_mb` (limit, default `3000`, minimum 0, where 0 means no whole downloads): the most whole-file data one run downloads.
- `modfiles_delay_ms` (limit, default `500`, minimum 0): the wait between two requests to one host.
- `modfiles_seven_zip_path` (environment, default `7z`): the 7-Zip program.
- `modfiles_github_token` (secret, default empty): a GitHub token sent to GitHub's API when a release page has no saved file. Blank reads as not set. The Settings page SHALL show only whether it is set.

#### Scenario: Defaults
- **WHEN** none of the keys is set
- **THEN** the scheduled run does not read mod files, and a read started from the viewer uses 1024 MB, 3000 MB, 500 ms and `7z`, with no GitHub token

#### Scenario: A misspelt key
- **WHEN** the config holds `modfile_enabled`
- **THEN** it is reported as unknown at startup
