<?php

namespace App\Console\Commands;

use App\Services\CafeImporter;
use Database\Seeders\CategorySeeder;
use Illuminate\Console\Command;

class ImportCafes extends Command
{
    protected $signature = 'cafes:import
        {--file= : Path to the CSV (default: database/data/cafes.csv)}
        {--update : Also update cafes imported earlier (this overwrites edits made since)}
        {--dry-run : Check the file and show the report without writing any cafes}';

    protected $description = 'Import cafes from the CSV file (repeatable; validates everything before writing)';

    public function handle(CafeImporter $importer): int
    {
        $path = $this->option('file') ?: database_path('data/cafes.csv');
        $dryRun = (bool) $this->option('dry-run');

        // The four categories are reference data; creating them is always safe.
        app(CategorySeeder::class)->run();

        $this->line("Reading {$path}");
        ['rows' => $rows, 'errors' => $errors] = $importer->parse($path);

        if ($errors !== []) {
            $this->error(sprintf('The file has %d problem(s). Nothing was imported.', count($errors)));

            $this->table(
                ['Line', 'Problem'],
                array_map(fn ($e) => [$e['line'], $e['message']], array_slice($errors, 0, 50)),
            );

            if (count($errors) > 50) {
                $this->line('...and '.(count($errors) - 50).' more.');
            }

            return self::FAILURE;
        }

        $stats = $importer->run($rows, (bool) $this->option('update'), $dryRun);

        $this->info(($dryRun ? 'Dry run, nothing was written. ' : '').count($rows).' rows are valid.');

        $this->table(['Result', 'Cafes'], [
            [$dryRun ? 'Would be created' : 'Created', $stats['created']],
            [$dryRun ? 'Would be updated' : 'Updated', $stats['updated']],
            ['Unchanged (already imported)', $stats['unchanged']],
            ['Skipped (deleted by an admin)', $stats['skipped_deleted']],
        ]);

        $byCategory = collect($rows)->countBy('category')->sortDesc();
        $this->table(['Category', 'Rows in file'], $byCategory->map(fn ($n, $name) => [$name, $n])->values()->all());

        $inactive = collect($rows)->where('is_active', false)->count();
        $this->line("Hidden from the app (is_active = false): {$inactive}");

        return self::SUCCESS;
    }
}
