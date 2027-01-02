# Database file

`messagesafe.sql` holds all tables of MessageSafe with everything that comes with the project. It works with
PostgreSQL 16 and newer.

**You do not need it to run MessageSafe.** The system creates its own database when it starts
([how to run it](../docs/RUN_GUIDE.md)). The file is for looking at the tables, or for loading them into another server.

## Load it

**With Docker**, into a new database named `copy`, next to the real one:

```bash
docker compose up -d --wait db
docker compose exec db createdb -U messagesafe copy
docker compose cp database/messagesafe.sql db:/tmp/messagesafe.sql
docker compose exec db psql -q -U messagesafe -d copy -f /tmp/messagesafe.sql
docker compose exec db psql -U messagesafe -d copy -c "select count(*) from messages"
```

The last command shows 1019. To remove the copy again, run `docker compose exec db dropdb -U messagesafe copy`.

**With pgAdmin:** create an empty database, open the Query Tool, open `messagesafe.sql` and run it.

## Tables

| Table | One row is | Rows in the file |
|---|---|---|
| `dataset_versions` | A version of the data, with its source and the result of the quality checks | 1 |
| `model_versions` | A version of the three models, with their thresholds and test results | 1 |
| `ruleset_revisions` | A version of the scam warning rules. Rules are never changed in place | 1 |
| `messages` | A message from the UCI validation set, for simulations. Personal details are masked | 1019 |
| `samples` | A prepared message for the demo. Made-up ones are marked | 16 |
| `users` | A demo account with its role | 3 |
| `runs` | A simulation: its settings, versions and result | 1, the demo run |
| `run_items` | One message in a simulation, and what the system decided | 160 |
| `cases` | A message that a user saved, with personal details masked | 0 |
| `sessions` | A signed-in browser or phone | 0 |
| `audit_log` | Who did what and when, without message text | 0 |
| `alembic_version` | The version of the table structure | 1 |

The accounts have no password in this file. When the system starts on such a database, it sets the password from
`.env`.

## Write it again

After a change to the tables, the data, the models or the rules, run `make dump`. `make test` fails while the file is
out of date.
