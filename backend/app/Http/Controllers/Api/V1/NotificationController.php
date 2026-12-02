<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Notifications\NotificationIndexRequest;
use App\Http\Resources\NotificationResource;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

/**
 * @group Notifications
 *
 * @authenticated
 */
class NotificationController extends Controller
{
    /**
     * Get my inbox
     *
     * The signed-in user's notifications, newest first, 20 per page by default. `unread_count` is the number of unread notifications in the whole inbox, not only on this page. `kind` is `check_in`, `rank`, `badge` or `announcement`; `params` holds what the app needs to open the right screen (`cafe_id` for a check-in, `badge_code` for a badge, `rank` for a rank, `announcement_id` for an announcement, which opens no screen).
     *
     * @queryParam page integer The page number. Example: 1
     * @queryParam per_page integer How many per page, from 1 to 50. Example: 20
     *
     * @response 200 {"data":[{"id":"9d3f6c1e-6c1a-4b1e-9d0a-2f6d8f0c7a11","kind":"badge","title":"Badge baru: Pengulas","body":"3 ulasan","params":{"badge_code":"reviewer","badge_icon":"pen"},"read":false,"read_at":null,"created_at":"2026-11-29T10:00:00+00:00"}],"links":{"first":"...","last":"...","prev":null,"next":null},"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1},"unread_count":1}
     */
    public function index(NotificationIndexRequest $request): AnonymousResourceCollection
    {
        $user = $request->user();
        $perPage = (int) ($request->validated('per_page') ?? config('inbox.per_page.default'));

        $notifications = $user->notifications()->paginate($perPage)->withQueryString();

        return NotificationResource::collection($notifications)
            ->additional(['unread_count' => $user->unreadNotifications()->count()]);
    }

    /**
     * Count my unread notifications
     *
     * A light call for the dot on the bell, so the app does not have to load the inbox.
     *
     * @response 200 {"data":{"count":3}}
     */
    public function unreadCount(Request $request): JsonResponse
    {
        return response()->json(['data' => ['count' => $request->user()->unreadNotifications()->count()]]);
    }

    /**
     * Mark one notification as read
     *
     * Reading a notification that is already read changes nothing. Someone else's notification, or one that does not exist, answers `404`.
     *
     * @urlParam id string required The notification id. Example: 9d3f6c1e-6c1a-4b1e-9d0a-2f6d8f0c7a11
     *
     * @response 200 {"data":{"id":"9d3f6c1e-6c1a-4b1e-9d0a-2f6d8f0c7a11","kind":"badge","title":"Badge baru: Pengulas","body":"3 ulasan","params":{"badge_code":"reviewer","badge_icon":"pen"},"read":true,"read_at":"2026-11-29T10:05:00+00:00","created_at":"2026-11-29T10:00:00+00:00"}}
     * @response 404 {"message":"Data tidak ditemukan.","code":"NOT_FOUND"}
     */
    public function read(Request $request, string $id): NotificationResource
    {
        $notification = $request->user()->notifications()->whereKey($id)->firstOrFail();

        $notification->markAsRead();

        return NotificationResource::make($notification->refresh());
    }

    /**
     * Mark all notifications as read
     *
     * Returns `204 No Content`.
     */
    public function readAll(Request $request): Response
    {
        $request->user()->unreadNotifications()->update(['read_at' => now()]);

        return response()->noContent();
    }
}
