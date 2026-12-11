# db/AGENTS.md

These rules add to the ones in the top-level `AGENTS.md` (see "Database and migrations").

## Creating a migration

Always create a new migration with the Rails generator, for example:

```bash
bin/rails generate migration AddNoteToTags note:string
```

Then edit the file it creates. Don't write a migration from scratch, and don't copy an adjacent
migration and change it. The generator gives the file a fresh timestamp and the right
`ActiveRecord::Migration[x.y]` version. A hand-made or copied file can reuse a version that's
already taken, which Rails refuses to run. This happened when two branches each added a
`20261128120000` migration.
