<?php

namespace App\Services\CheckIns;

use App\Events\CheckInCompleted;
use App\Exceptions\ApiException;
use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\PointTransaction;
use App\Models\User;
use App\Services\Badges\BadgeService;
use App\Services\Leaderboard\LeaderboardService;
use App\Services\Notifications\NotificationService;
use App\Support\CheckInDate;
use Carbon\CarbonInterface;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

class CheckInService
{
    public function __construct(
        private readonly LeaderboardService $leaderboard,
        private readonly BadgeService $badges,
        private readonly NotificationService $notifications,
    ) {
        //
    }

    /**
     * Records a check-in if every rule passes, awards the points and any badges
     * they unlock, and reports how the user's rank changed.
     *
     * Nothing the phone says about distance is trusted: the distance and the
     * radius test are calculated by PostGIS from the submitted position.
     */
    public function checkIn(
        User $user,
        int $cafeId,
        float $latitude,
        float $longitude,
        ?float $accuracy,
        CarbonInterface $capturedAt,
        bool $isMock,
    ): CheckInOutcome {
        $radius = (int) config('checkin.radius_m');
        $points = (int) config('checkin.points');
        $now = now();
        $date = CheckInDate::today();

        // 1. The cafe exists and is active; PostGIS measures how far it is.
        $cafe = Cafe::query()
            ->active()
            ->select(['cafes.id', 'cafes.name'])
            ->withDistanceFrom($latitude, $longitude)
            ->withRadiusCheck($latitude, $longitude, $radius)
            ->where('cafes.id', $cafeId)
            ->firstOrFail();

        // 2. Only one check-in per cafe per day. The unique index below is the
        //    real guard against races; this check just gives a friendlier answer.
        $alreadyCheckedIn = CheckIn::query()
            ->where('user_id', $user->id)
            ->where('cafe_id', $cafe->id)
            ->where('check_in_date', $date)
            ->exists();

        if ($alreadyCheckedIn) {
            throw $this->alreadyCheckedIn($date);
        }

        // 3. The reading must be recent, accurate enough and not flagged as fake.
        $maxAge = (int) config('checkin.max_age_seconds');
        $maxFuture = (int) config('checkin.max_future_seconds');

        if ($capturedAt->lt($now->copy()->subSeconds($maxAge)) || $capturedAt->gt($now->copy()->addSeconds($maxFuture))) {
            throw new ApiException(
                'Your location reading is out of date. Please try again.',
                'CHECKIN_STALE_LOCATION',
                422,
                ['max_age_seconds' => $maxAge],
            );
        }

        $maxAccuracy = (int) config('checkin.max_accuracy_m');

        if ($accuracy !== null && $accuracy > $maxAccuracy) {
            throw new ApiException(
                'Your GPS signal is too weak to confirm where you are. Move to an open area and try again.',
                'CHECKIN_ACCURACY_TOO_LOW',
                422,
                ['accuracy_m' => round($accuracy), 'max_accuracy_m' => $maxAccuracy],
            );
        }

        if ($isMock && config('checkin.reject_mock_locations')) {
            throw new ApiException(
                'A mock location was detected. Turn it off to check in.',
                'CHECKIN_MOCK_LOCATION',
                422,
            );
        }

        // 4. Close enough to the cafe?
        if ((int) $cafe->within_radius !== 1) {
            throw new ApiException(
                'You are too far from this place to check in.',
                'CHECKIN_OUT_OF_RANGE',
                422,
                ['distance_m' => (int) round((float) $cafe->distance_m), 'radius_m' => $radius],
            );
        }

        // Where the user stands on the leaderboard before the points are added.
        $rankBefore = $this->leaderboard->rankOf($user);

        // 5. Save the check-in, the points entry and the user's totals together.
        try {
            $checkIn = DB::transaction(function () use ($user, $cafe, $latitude, $longitude, $accuracy, $isMock, $points, $now, $date) {
                $checkIn = new CheckIn;
                $checkIn->forceFill([
                    'user_id' => $user->id,
                    'cafe_id' => $cafe->id,
                    'checked_in_at' => $now,
                    'check_in_date' => $date,
                    'user_latitude' => $latitude,
                    'user_longitude' => $longitude,
                    'distance_m' => round((float) $cafe->distance_m, 2),
                    'accuracy_m' => $accuracy,
                    'is_mock_location' => $isMock,
                    'points_awarded' => $points,
                ])->save();

                PointTransaction::create([
                    'user_id' => $user->id,
                    'points' => $points,
                    'reason' => 'check_in',
                    'reference_type' => CheckIn::class,
                    'reference_id' => $checkIn->id,
                ]);

                // Atomic updates: two check-ins at the same moment cannot lose points.
                $user->newQuery()->whereKey($user->getKey())
                    ->increment('total_points', $points, ['points_reached_at' => $now]);
                $user->newQuery()->whereKey($user->getKey())->increment('total_checkins');

                return $checkIn;
            });
        } catch (UniqueConstraintViolationException) {
            // Two requests raced; the database let only one through.
            throw $this->alreadyCheckedIn($date);
        }

        $user->refresh();

        // The board changed: forget the remembered one, then see where we landed.
        $this->leaderboard->forget();
        $rankAfter = $this->leaderboard->rankOf($user);

        // The inbox, in the order things happened. The badges are added when they are awarded.
        $this->notifications->checkedIn($user, $cafe->id, $cafe->name, $points);
        $this->notifications->rankChanged($user, $rankBefore, $rankAfter);
        $newBadges = $this->badges->evaluate($user);

        CheckInCompleted::dispatch($checkIn);

        return new CheckInOutcome($checkIn, $rankBefore, $rankAfter, $newBadges);
    }

    private function alreadyCheckedIn(string $date): ApiException
    {
        return new ApiException(
            'You already checked in here today.',
            'ALREADY_CHECKED_IN',
            409,
            ['check_in_date' => $date],
        );
    }
}
