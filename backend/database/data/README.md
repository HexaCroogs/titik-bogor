# Cafe data

`cafes.csv` is the list of Bogor places loaded by `php artisan cafes:import`.

The data comes from OpenStreetMap and is licensed under the
[Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/).
The app must credit **"© OpenStreetMap contributors"**.

| Column | Notes |
|---|---|
| `source_type`, `source_id` | Where the row came from (e.g. `node`, `854228464`). Together they identify a cafe, so importing twice never duplicates it |
| `name` | Required, up to 150 characters |
| `category` | `Kafe`, `Warkop`, `Warmindo` or `Lainnya` |
| `latitude`, `longitude` | Decimal degrees, inside the Bogor area |
| `address`, `phone`, `website`, `opening_hours` | Optional |
| `is_active` | `false` hides the place from the app |
| `needs_review`, `review_note` | For humans only; the importer ignores them |

Commands (from the `backend` folder):

```bash
php artisan cafes:import --dry-run   # check the file, write nothing
php artisan cafes:import             # create cafes that do not exist yet
php artisan cafes:import --update    # also update earlier imports (overwrites later admin edits)
```

The importer checks every row first and writes nothing if any row has a problem.
