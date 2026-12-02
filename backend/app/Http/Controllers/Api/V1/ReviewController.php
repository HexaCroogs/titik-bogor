<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Reviews\ReviewIndexRequest;
use App\Http\Requests\Reviews\SaveReviewRequest;
use App\Http\Resources\BadgeResource;
use App\Http\Resources\ReviewResource;
use App\Models\Cafe;
use App\Models\Review;
use App\Services\Reviews\ReviewOutcome;
use App\Services\Reviews\ReviewService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Gate;

/**
 * @group Reviews
 *
 * @authenticated
 */
class ReviewController extends Controller
{
    /**
     * List a cafe's reviews
     *
     * Newest first, 20 per page by default. Hidden and deleted reviews are left out. Only the username of the author is shown. `is_mine` marks the signed-in user's own review. Unknown and switched-off cafes answer `404`.
     *
     * @urlParam id integer required The cafe id. Example: 12
     *
     * @queryParam page integer The page number. Example: 1
     * @queryParam per_page integer How many reviews per page, from 1 to 50. Example: 20
     *
     * @response 200 {"data":[{"id":7,"cafe_id":12,"rating":5,"comment":"Enak dan nyaman untuk kerja","user":{"username":"fauzan_ngopi"},"is_mine":false,"created_at":"2026-11-10T03:00:00+00:00","updated_at":"2026-11-10T03:00:00+00:00"}],"links":{"first":"...","last":"...","prev":null,"next":null},"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}
     * @response 404 {"message":"Data tidak ditemukan.","code":"NOT_FOUND"}
     */
    public function index(ReviewIndexRequest $request, int $id): AnonymousResourceCollection
    {
        Cafe::query()->active()->select(['cafes.id'])->where('cafes.id', $id)->firstOrFail();

        $perPage = (int) ($request->validated('per_page') ?? config('reviews.per_page.default'));

        $reviews = Review::query()
            ->visible()
            ->where('cafe_id', $id)
            ->with('user:id,username')
            ->orderByDesc('created_at')
            ->orderByDesc('id')
            ->paginate($perPage)
            ->withQueryString();

        return ReviewResource::collection($reviews);
    }

    /**
     * Write a review
     *
     * Only people who have checked in at the cafe can review it, and only once: to change a review, edit it. The rating is a whole number from 1 to 5. The text is optional, up to 500 characters. The answer holds the cafe's new rating, so the app can update itself, and lists any badges this review unlocked.
     *
     * @urlParam id integer required The cafe id. Example: 12
     *
     * @bodyParam rating integer required From 1 to 5. Example: 5
     * @bodyParam comment string Up to 500 characters. Optional. Example: Enak dan nyaman untuk kerja
     *
     * @response 201 {"data":{"id":7,"cafe_id":12,"rating":5,"comment":"Enak dan nyaman untuk kerja","user":{"username":"fauzan_ngopi"},"is_mine":true,"created_at":"2026-11-10T03:00:00+00:00","updated_at":"2026-11-10T03:00:00+00:00","cafe":{"id":12,"rating_avg":4.5,"rating_count":2},"new_badges":[{"id":11,"code":"reviewer","name":"Pengulas","description":"3 ulasan","icon":"pen"}]}}
     * @response 403 {"message":"Check-in dulu di tempat ini sebelum menulis ulasan.","code":"REVIEW_REQUIRES_CHECK_IN"}
     * @response 404 {"message":"Data tidak ditemukan.","code":"NOT_FOUND"}
     * @response 409 {"message":"Kamu sudah mengulas tempat ini. Ubah ulasanmu saja.","code":"REVIEW_ALREADY_EXISTS","details":{"review_id":7}}
     * @response 422 {"message":"Data yang dikirim tidak valid.","code":"VALIDATION_FAILED","errors":{"rating":["The rating field must be between 1 and 5."]}}
     * @response 429 {"message":"Terlalu banyak percobaan. Coba lagi nanti.","code":"TOO_MANY_REQUESTS"}
     */
    public function store(SaveReviewRequest $request, ReviewService $reviews, int $id): JsonResponse
    {
        $outcome = $reviews->create(
            $request->user(),
            $id,
            (int) $request->validated('rating'),
            $request->validated('comment'),
        );

        return response()->json(['data' => $this->payload($outcome)], 201);
    }

    /**
     * Edit my review
     *
     * Replaces the rating and the text of the signed-in user's own review. Someone else's review answers `403`.
     *
     * @urlParam id integer required The review id. Example: 7
     *
     * @bodyParam rating integer required From 1 to 5. Example: 4
     * @bodyParam comment string Up to 500 characters. Leave it out or send null to remove the text. Example: Masih enak, tapi agak ramai
     *
     * @response 200 {"data":{"id":7,"cafe_id":12,"rating":4,"comment":"Masih enak, tapi agak ramai","user":{"username":"fauzan_ngopi"},"is_mine":true,"created_at":"2026-11-10T03:00:00+00:00","updated_at":"2026-11-12T08:30:00+00:00","cafe":{"id":12,"rating_avg":4,"rating_count":2},"new_badges":[]}}
     * @response 403 {"message":"This action is unauthorized.","code":"FORBIDDEN"}
     * @response 404 {"message":"Data tidak ditemukan.","code":"NOT_FOUND"}
     * @response 422 {"message":"Data yang dikirim tidak valid.","code":"VALIDATION_FAILED","errors":{"rating":["The rating field is required."]}}
     * @response 429 {"message":"Terlalu banyak percobaan. Coba lagi nanti.","code":"TOO_MANY_REQUESTS"}
     */
    public function update(SaveReviewRequest $request, ReviewService $reviews, int $id): JsonResponse
    {
        $review = Review::query()->findOrFail($id);

        Gate::authorize('update', $review);

        $outcome = $reviews->update(
            $review,
            (int) $request->validated('rating'),
            $request->validated('comment'),
        );

        return response()->json(['data' => $this->payload($outcome)]);
    }

    /**
     * Delete a review
     *
     * The author can delete their own review, and an admin can delete any. The cafe's rating is recalculated. After deleting, the author can write a new review. Returns `204 No Content`.
     *
     * @urlParam id integer required The review id. Example: 7
     *
     * @response 403 {"message":"This action is unauthorized.","code":"FORBIDDEN"}
     * @response 404 {"message":"Data tidak ditemukan.","code":"NOT_FOUND"}
     * @response 429 {"message":"Terlalu banyak percobaan. Coba lagi nanti.","code":"TOO_MANY_REQUESTS"}
     */
    public function destroy(ReviewService $reviews, int $id): Response
    {
        $review = Review::query()->findOrFail($id);

        Gate::authorize('delete', $review);

        $reviews->delete($review);

        return response()->noContent();
    }

    /**
     * @return array<string, mixed>
     */
    private function payload(ReviewOutcome $outcome): array
    {
        return [
            ...ReviewResource::make($outcome->review)->resolve(),
            // The cafe's new numbers, so the app can update itself.
            'cafe' => [
                'id' => $outcome->review->cafe_id,
                'rating_avg' => $outcome->ratingAvg,
                'rating_count' => $outcome->ratingCount,
            ],
            'new_badges' => BadgeResource::collection($outcome->newBadges)->resolve(),
        ];
    }
}
