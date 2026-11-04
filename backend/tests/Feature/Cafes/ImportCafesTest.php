<?php

namespace Tests\Feature\Cafes;

use App\Models\Cafe;
use App\Models\Category;
use App\Services\CafeImporter;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class ImportCafesTest extends TestCase
{
    use RefreshDatabase;

    /** @var list<string> */
    private array $files = [];

    protected function tearDown(): void
    {
        foreach ($this->files as $file) {
            @unlink($file);
        }

        parent::tearDown();
    }

    /**
     * @param  array<string, mixed>  $overrides
     * @return array<string, mixed>
     */
    private function row(array $overrides = []): array
    {
        return array_merge([
            'source_type' => 'node',
            'source_id' => '1001',
            'name' => 'Kopi Satu',
            'category' => 'Kafe',
            'latitude' => '-6.5950000',
            'longitude' => '106.7942000',
            'address' => '',
            'phone' => '',
            'website' => '',
            'opening_hours' => '',
            'is_active' => 'true',
        ], $overrides);
    }

    /**
     * Writes a temporary CSV. The header comes from the first row's keys.
     *
     * @param  list<array<string, mixed>>  $rows
     */
    private function csv(array $rows, string $prefix = ''): string
    {
        $path = tempnam(sys_get_temp_dir(), 'cafes_');
        $this->files[] = $path;

        $handle = fopen($path, 'w');
        fwrite($handle, $prefix);
        fputcsv($handle, array_keys($rows[0]), ',', '"', '');

        foreach ($rows as $row) {
            fputcsv($handle, array_values($row), ',', '"', '');
        }

        fclose($handle);

        return $path;
    }

    public function test_it_imports_valid_rows(): void
    {
        $path = $this->csv([
            $this->row(),
            $this->row(['source_id' => '1002', 'name' => 'Warkop Mas Ge', 'category' => 'Warkop', 'is_active' => 'false']),
        ]);

        $this->artisan('cafes:import', ['--file' => $path])->assertSuccessful();

        $this->assertSame(4, Category::count());
        $this->assertSame(2, Cafe::count());

        $cafe = Cafe::where('source_id', 1001)->firstOrFail();
        $this->assertSame('node', $cafe->source_type);
        $this->assertSame('Kafe', $cafe->category->name);
        $this->assertTrue($cafe->is_active);

        $hidden = Cafe::where('source_id', 1002)->firstOrFail();
        $this->assertSame('Warkop', $hidden->category->name);
        $this->assertFalse($hidden->is_active);

        // The PostGIS location was generated from the coordinates.
        $point = DB::selectOne(
            'select ST_Y(location::geometry) as lat, ST_X(location::geometry) as lng from cafes where id = ?',
            [$cafe->id],
        );
        $this->assertEqualsWithDelta(-6.5950, (float) $point->lat, 0.000001);
        $this->assertEqualsWithDelta(106.7942, (float) $point->lng, 0.000001);
    }

    public function test_a_dry_run_writes_no_cafes(): void
    {
        $path = $this->csv([$this->row()]);

        $this->artisan('cafes:import', ['--file' => $path, '--dry-run' => true])->assertSuccessful();

        $this->assertSame(0, Cafe::count());
    }

    public function test_importing_twice_does_not_duplicate_cafes(): void
    {
        $path = $this->csv([$this->row()]);

        $this->artisan('cafes:import', ['--file' => $path])->assertSuccessful();
        $this->artisan('cafes:import', ['--file' => $path])->assertSuccessful();

        $this->assertSame(1, Cafe::count());
    }

    public function test_existing_cafes_are_only_updated_with_the_update_flag(): void
    {
        $this->artisan('cafes:import', ['--file' => $this->csv([$this->row()])])->assertSuccessful();

        $renamed = $this->csv([$this->row(['name' => 'Kopi Dua'])]);

        $this->artisan('cafes:import', ['--file' => $renamed])->assertSuccessful();
        $this->assertSame('Kopi Satu', Cafe::firstOrFail()->name);

        $this->artisan('cafes:import', ['--file' => $renamed, '--update' => true])->assertSuccessful();
        $this->assertSame('Kopi Dua', Cafe::firstOrFail()->name);
    }

    public function test_cafes_deleted_by_an_admin_are_not_brought_back(): void
    {
        $path = $this->csv([$this->row()]);
        $this->artisan('cafes:import', ['--file' => $path])->assertSuccessful();

        Cafe::firstOrFail()->delete();

        $this->artisan('cafes:import', ['--file' => $path, '--update' => true])->assertSuccessful();

        $this->assertSame(0, Cafe::count());
        $this->assertSame(1, Cafe::withTrashed()->count());
    }

    public function test_a_file_with_problems_imports_nothing(): void
    {
        $path = $this->csv([
            $this->row(['source_id' => '1']),
            $this->row(['source_id' => '2', 'category' => 'Bar']),
        ]);

        $this->artisan('cafes:import', ['--file' => $path])->assertFailed();

        $this->assertSame(0, Cafe::count());
    }

    public function test_every_problem_is_reported_with_its_line_number(): void
    {
        $path = $this->csv([
            $this->row(['source_id' => '1']),                                          // line 2: fine
            $this->row(['source_id' => '2', 'category' => 'Bar']),                     // line 3
            $this->row(['source_id' => '3', 'latitude' => '0', 'longitude' => '0']),   // line 4
            $this->row(['source_id' => '4', 'name' => '']),                            // line 5
            $this->row(['source_id' => '1']),                                          // line 6: duplicate
            $this->row(['source_id' => '6', 'website' => 'not a url']),                // line 7
            $this->row(['source_id' => '7', 'phone' => '12']),                         // line 8
            $this->row(['source_id' => 'abc']),                                        // line 9
        ]);

        $this->artisan('cafes:import')->run(); // makes sure the categories exist
        $result = app(CafeImporter::class)->parse($path);

        $lines = collect($result['errors'])->pluck('line')->unique()->sort()->values()->all();
        $text = collect($result['errors'])->pluck('message')->implode("\n");

        $this->assertSame([3, 4, 5, 6, 7, 8, 9], $lines);
        $this->assertSame(1, count($result['rows']));
        $this->assertStringContainsString('Unknown category "Bar"', $text);
        $this->assertStringContainsString('outside the Bogor area', $text);
        $this->assertStringContainsString('name is required', $text);
        $this->assertStringContainsString('Duplicate of line 2', $text);
        $this->assertStringContainsString('not a valid http(s) address', $text);
        $this->assertStringContainsString('does not look like a phone number', $text);
        $this->assertStringContainsString('source_id must be a positive whole number', $text);
    }

    public function test_missing_columns_are_reported(): void
    {
        $row = $this->row();
        unset($row['latitude']);

        $result = app(CafeImporter::class)->parse($this->csv([$row]));

        $this->assertSame(1, $result['errors'][0]['line']);
        $this->assertStringContainsString('latitude', $result['errors'][0]['message']);
    }

    public function test_commas_and_quotes_inside_fields_are_kept(): void
    {
        $path = $this->csv([$this->row([
            'name' => 'Kopi "Satu", Bogor',
            'address' => 'Jalan Raya Pajajaran, Kota Bogor',
        ])]);

        $this->artisan('cafes:import', ['--file' => $path])->assertSuccessful();

        $cafe = Cafe::firstOrFail();
        $this->assertSame('Kopi "Satu", Bogor', $cafe->name);
        $this->assertSame('Jalan Raya Pajajaran, Kota Bogor', $cafe->address);
    }

    public function test_phone_numbers_are_normalized(): void
    {
        $path = $this->csv([
            $this->row(['source_id' => '1', 'phone' => '0812-3456-7890']),
            $this->row(['source_id' => '2', 'phone' => '+62 821-7777-3686']),
        ]);

        $this->artisan('cafes:import', ['--file' => $path])->assertSuccessful();

        $this->assertSame('+6281234567890', Cafe::where('source_id', 1)->firstOrFail()->phone);
        $this->assertSame('+6282177773686', Cafe::where('source_id', 2)->firstOrFail()->phone);
    }

    public function test_a_byte_order_mark_from_a_spreadsheet_is_ignored(): void
    {
        $path = $this->csv([$this->row()], prefix: "\xEF\xBB\xBF");

        $this->artisan('cafes:import', ['--file' => $path])->assertSuccessful();

        $this->assertSame(1, Cafe::count());
    }
}
