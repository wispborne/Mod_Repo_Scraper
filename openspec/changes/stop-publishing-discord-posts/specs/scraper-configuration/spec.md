## REMOVED Requirements

### Requirement: How many merge snapshots to keep is a config key
**Reason**: Only the newest merge snapshot may be kept, so that only the latest copy of a Discord mod stays on disk. A setting could turn the history back on.
**Migration**: Delete `modrepo_merges_to_keep` from `config.properties`. Until it is deleted, startup warns that the key is not recognized and ignores it.
