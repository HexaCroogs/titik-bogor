<?php

namespace App\Console\Commands;

use App\Services\Leaderboard\LeaderboardService;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

class PointsCheck extends Command
{
    protected $signature = 'points:check {--fix : Set the totals on users to what the ledger and the check-ins say}';

    protected $description = 'Check that every user\'s points and check-in counts match the points ledger and the check-ins table';

    public function handle(LeaderboardService $leaderboard): int
    {
        $rows = DB::select(<<<'SQL'
            SELECT u.id, u.username,
                   u.total_points, COALESCE(p.points, 0) AS ledger_points,
                   u.total_checkins, COALESCE(c.visits, 0) AS real_checkins
            FROM users u
            LEFT JOIN (SELECT user_id, SUM(points) AS points FROM point_transactions GROUP BY user_id) p ON p.user_id = u.id
            LEFT JOIN (SELECT user_id, COUNT(*) AS visits FROM check_ins GROUP BY user_id) c ON c.user_id = u.id
            WHERE u.total_points <> COALESCE(p.points, 0) OR u.total_checkins <> COALESCE(c.visits, 0)
            ORDER BY u.id
        SQL);

        if ($rows === []) {
            $this->info('All totals match the ledger and the check-ins.');

            return self::SUCCESS;
        }

        $this->table(
            ['id', 'username', 'points', 'ledger', 'check-ins', 'real'],
            array_map(fn ($row) => [
                $row->id,
                $row->username,
                $row->total_points,
                (int) $row->ledger_points,
                $row->total_checkins,
                (int) $row->real_checkins,
            ], $rows),
        );

        if (! $this->option('fix')) {
            Log::warning('Points do not match the ledger', ['users' => count($rows)]);
            $this->error(count($rows).' user(s) do not match. Run with --fix to correct them.');

            return self::FAILURE;
        }

        foreach ($rows as $row) {
            DB::table('users')->where('id', $row->id)->update([
                'total_points' => (int) $row->ledger_points,
                'total_checkins' => (int) $row->real_checkins,
                'points_reached_at' => DB::raw('(SELECT MAX(checked_in_at) FROM check_ins WHERE check_ins.user_id = users.id)'),
            ]);
        }

        $leaderboard->forget();
        Log::warning('Points were corrected from the ledger', ['users' => count($rows)]);
        $this->info(count($rows).' user(s) corrected.');

        return self::SUCCESS;
    }
}
