<?php

namespace App\Services;

use App\Models\Cafe;
use App\Models\Category;
use Illuminate\Support\Facades\DB;

class CafeImporter
{
    /** A rough box around Bogor, used to catch swapped or mistyped coordinates. */
    public const LATITUDE_RANGE = [-6.75, -6.45];

    public const LONGITUDE_RANGE = [106.70, 106.90];

    private const REQUIRED_COLUMNS = [
        'source_type', 'source_id', 'name', 'category', 'latitude', 'longitude',
    ];

    private const SOURCE_TYPES = ['node', 'way', 'relation'];

    /**
     * Reads and validates a CSV file. Nothing is written to the database.
     *
     * @return array{rows: list<array<string, mixed>>, errors: list<array{line: int, message: string}>}
     */
    public function parse(string $path): array
    {
        if (! is_file($path) || ! is_readable($path)) {
            return ['rows' => [], 'errors' => [['line' => 0, 'message' => "File not found or not readable: {$path}"]]];
        }

        $handle = fopen($path, 'r');
        $header = fgetcsv($handle, null, ',', '"', '');

        if ($header === false || $header === [null]) {
            fclose($handle);

            return ['rows' => [], 'errors' => [['line' => 1, 'message' => 'The file is empty.']]];
        }

        // Strip a UTF-8 byte order mark, which spreadsheet apps sometimes add.
        $header[0] = preg_replace('/^\xEF\xBB\xBF/', '', (string) $header[0]);
        $header = array_map(fn ($name) => strtolower(trim((string) $name)), $header);

        $missing = array_diff(self::REQUIRED_COLUMNS, $header);

        if ($missing !== []) {
            fclose($handle);

            return ['rows' => [], 'errors' => [[
                'line' => 1,
                'message' => 'Missing column(s): '.implode(', ', $missing),
            ]]];
        }

        $categories = Category::pluck('id', 'name')
            ->mapWithKeys(fn ($id, $name) => [mb_strtolower($name) => $id])
            ->all();

        $rows = [];
        $errors = [];
        $seen = [];
        $line = 1;

        while (($data = fgetcsv($handle, null, ',', '"', '')) !== false) {
            $line++;

            if ($data === [null]) {
                continue; // blank line
            }

            if (count($data) !== count($header)) {
                $errors[] = [
                    'line' => $line,
                    'message' => sprintf('Expected %d columns but found %d.', count($header), count($data)),
                ];

                continue;
            }

            $raw = array_map(
                fn ($value) => ($value = trim((string) $value)) === '' ? null : $value,
                array_combine($header, $data),
            );

            [$row, $rowErrors] = $this->validate($raw, $categories);

            $key = ($row['source_type'] ?? '?').':'.($row['source_id'] ?? '?');
            if (isset($seen[$key]) && $row !== null) {
                $rowErrors[] = "Duplicate of line {$seen[$key]} (same source_type and source_id).";
            } elseif ($row !== null) {
                $seen[$key] = $line;
            }

            foreach ($rowErrors as $message) {
                $errors[] = ['line' => $line, 'message' => $message];
            }

            if ($rowErrors === [] && $row !== null) {
                $rows[] = $row;
            }
        }

        fclose($handle);

        return ['rows' => $rows, 'errors' => $errors];
    }

    /**
     * Writes validated rows to the database.
     *
     * By default only cafes that do not exist yet are created. With $update,
     * previously imported cafes are updated too. Cafes an admin deleted are
     * never restored.
     *
     * @param  list<array<string, mixed>>  $rows
     * @return array{created: int, updated: int, unchanged: int, skipped_deleted: int}
     */
    public function run(array $rows, bool $update = false, bool $dryRun = false): array
    {
        $stats = ['created' => 0, 'updated' => 0, 'unchanged' => 0, 'skipped_deleted' => 0];

        $work = function () use ($rows, $update, $dryRun, &$stats) {
            foreach ($rows as $row) {
                $existing = Cafe::withTrashed()
                    ->where('source_type', $row['source_type'])
                    ->where('source_id', $row['source_id'])
                    ->first();

                if ($existing === null) {
                    $stats['created']++;

                    if (! $dryRun) {
                        $cafe = new Cafe($this->attributes($row));
                        $cafe->forceFill([
                            'source_type' => $row['source_type'],
                            'source_id' => $row['source_id'],
                        ])->save();
                    }

                    continue;
                }

                if ($existing->trashed()) {
                    $stats['skipped_deleted']++;

                    continue;
                }

                if (! $update) {
                    $stats['unchanged']++;

                    continue;
                }

                $existing->fill($this->attributes($row));

                if ($existing->isDirty()) {
                    $stats['updated']++;

                    if (! $dryRun) {
                        $existing->save();
                    }
                } else {
                    $stats['unchanged']++;
                }
            }
        };

        if ($dryRun) {
            $work();
        } else {
            DB::transaction($work);
        }

        return $stats;
    }

    /**
     * @param  array<string, string|null>  $raw
     * @param  array<string, int>  $categories
     * @return array{0: array<string, mixed>|null, 1: list<string>}
     */
    private function validate(array $raw, array $categories): array
    {
        $errors = [];

        $sourceType = strtolower((string) ($raw['source_type'] ?? ''));
        if (! in_array($sourceType, self::SOURCE_TYPES, true)) {
            $errors[] = 'source_type must be one of: '.implode(', ', self::SOURCE_TYPES).'.';
        }

        $sourceId = $raw['source_id'] ?? '';
        if (! ctype_digit((string) $sourceId) || (int) $sourceId < 1) {
            $errors[] = "source_id must be a positive whole number (found \"{$sourceId}\").";
        }

        $name = $raw['name'] ?? null;
        if ($name === null) {
            $errors[] = 'name is required.';
        } elseif (mb_strlen($name) > 150) {
            $errors[] = 'name is longer than 150 characters.';
        }

        $categoryId = $categories[mb_strtolower((string) ($raw['category'] ?? ''))] ?? null;
        if ($categoryId === null) {
            $errors[] = sprintf(
                'Unknown category "%s" (use: %s).',
                $raw['category'] ?? '',
                implode(', ', Category::orderBy('sort_order')->pluck('name')->all()),
            );
        }

        $latitude = $this->coordinate($raw['latitude'] ?? null, 'latitude', self::LATITUDE_RANGE, $errors);
        $longitude = $this->coordinate($raw['longitude'] ?? null, 'longitude', self::LONGITUDE_RANGE, $errors);

        $phone = null;
        if (($raw['phone'] ?? null) !== null) {
            $phone = $this->normalizePhone($raw['phone']);

            if (! preg_match('/^\+\d{8,15}$/', $phone)) {
                $errors[] = "phone \"{$raw['phone']}\" does not look like a phone number.";
            }
        }

        $website = $raw['website'] ?? null;
        if ($website !== null && (! preg_match('#^https?://#i', $website) || ! filter_var($website, FILTER_VALIDATE_URL) || mb_strlen($website) > 500)) {
            $errors[] = "website \"{$website}\" is not a valid http(s) address.";
        }

        $isActive = true;
        if (($raw['is_active'] ?? null) !== null) {
            $parsed = $this->boolean($raw['is_active']);

            if ($parsed === null) {
                $errors[] = "is_active must be true or false (found \"{$raw['is_active']}\").";
            } else {
                $isActive = $parsed;
            }
        }

        if ($errors !== []) {
            return [['source_type' => $sourceType, 'source_id' => $sourceId], $errors];
        }

        return [[
            'source_type' => $sourceType,
            'source_id' => (int) $sourceId,
            'name' => $name,
            'category' => $raw['category'],
            'category_id' => $categoryId,
            'latitude' => $latitude,
            'longitude' => $longitude,
            'address' => $raw['address'] ?? null,
            'phone' => $phone,
            'website' => $website,
            'opening_hours' => $raw['opening_hours'] ?? null,
            'is_active' => $isActive,
        ], []];
    }

    /**
     * @param  array{0: float, 1: float}  $range
     * @param  list<string>  $errors
     */
    private function coordinate(?string $value, string $field, array $range, array &$errors): ?float
    {
        if ($value === null || ! is_numeric($value)) {
            $errors[] = "{$field} must be a number (found \"{$value}\").";

            return null;
        }

        $number = (float) $value;

        if ($number < $range[0] || $number > $range[1]) {
            $errors[] = sprintf(
                '%s %s is outside the Bogor area (%s to %s): swapped or mistyped?',
                $field, $value, $range[0], $range[1],
            );

            return null;
        }

        return $number;
    }

    private function normalizePhone(string $phone): string
    {
        $digits = preg_replace('/\D+/', '', $phone) ?? '';

        if ($digits === '') {
            return '';
        }

        if (str_starts_with($digits, '0')) {
            $digits = '62'.substr($digits, 1);
        }

        return '+'.$digits;
    }

    private function boolean(string $value): ?bool
    {
        return match (strtolower($value)) {
            'true', '1', 'yes', 'ya' => true,
            'false', '0', 'no', 'tidak' => false,
            default => null,
        };
    }

    /**
     * @param  array<string, mixed>  $row
     * @return array<string, mixed>
     */
    private function attributes(array $row): array
    {
        return [
            'category_id' => $row['category_id'],
            'name' => $row['name'],
            'address' => $row['address'],
            'phone' => $row['phone'],
            'website' => $row['website'],
            'opening_hours' => $row['opening_hours'],
            'latitude' => $row['latitude'],
            'longitude' => $row['longitude'],
            'is_active' => $row['is_active'],
        ];
    }
}
