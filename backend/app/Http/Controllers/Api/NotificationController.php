<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Services\Notification\NotificationService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;

class NotificationController extends Controller
{
    public function __construct(
        protected NotificationService $notificationService
    ) {}

    public function index(Request $request): JsonResponse
    {
        $currentUser = Auth::user();

        $unreadOnly = $request->boolean('unread_only', false);
        $perPage = min(max((int) $request->input('per_page', 20), 1), 100);

        $paginator = $this->notificationService->getUserNotifications($currentUser, $unreadOnly, $perPage);
        $unreadCount = $this->notificationService->getUnreadCount($currentUser);

        $notifications = collect($paginator->items())->map(function ($item) {
            return [
                'id_notifications' => (int) $item->id_notifications,
                'id_companies' => (int) $item->id_companies,
                'id_users' => (int) $item->id_users,
                'type' => $item->type,
                'title' => $item->title,
                'message' => $item->message,
                'data' => $item->data,
                'is_read' => (bool) $item->is_read,
                'read_at' => $item->read_at?->toIso8601String(),
                'created_at' => $item->created_at?->toIso8601String(),
                'time_ago' => $item->created_at?->locale('id')->diffForHumans(),
            ];
        });

        return $this->successResponse([
            'notifications' => $notifications,
            'unread_count' => $unreadCount,
            'pagination' => [
                'current_page' => $paginator->currentPage(),
                'per_page' => $paginator->perPage(),
                'total' => $paginator->total(),
                'last_page' => $paginator->lastPage(),
            ],
        ], 'Daftar notifikasi berhasil diambil.');
    }

    public function unreadCount(): JsonResponse
    {
        $count = $this->notificationService->getUnreadCount(Auth::user());

        return $this->successResponse([
            'unread_count' => $count,
        ], 'Jumlah notifikasi belum dibaca berhasil diambil.');
    }

    public function markAsRead(string|int $id): JsonResponse
    {
        $currentUser = Auth::user();

        $notification = $this->notificationService->markAsRead((int) $id, $currentUser);

        if (! $notification) {
            return $this->errorResponse('Notifikasi tidak ditemukan.', null, 404);
        }

        $unreadCount = $this->notificationService->getUnreadCount($currentUser);

        return $this->successResponse([
            'id_notifications' => $notification->id_notifications,
            'is_read' => true,
            'read_at' => $notification->read_at?->toIso8601String(),
            'unread_count' => $unreadCount,
        ], 'Notifikasi telah ditandai sebagai dibaca.');
    }

    public function markAllAsRead(): JsonResponse
    {
        $updatedCount = $this->notificationService->markAllAsRead(Auth::user());

        return $this->successResponse([
            'marked_count' => $updatedCount,
            'unread_count' => 0,
        ], 'Seluruh notifikasi telah berhasil ditandai sebagai dibaca.');
    }

    public function destroy(string|int $id): JsonResponse
    {
        $currentUser = Auth::user();

        $deleted = $this->notificationService->deleteNotification((int) $id, $currentUser);

        if (! $deleted) {
            return $this->errorResponse('Notifikasi tidak ditemukan.', null, 404);
        }

        $unreadCount = $this->notificationService->getUnreadCount($currentUser);

        return $this->successResponse([
            'deleted_id' => (int) $id,
            'unread_count' => $unreadCount,
        ], 'Notifikasi berhasil dihapus.');
    }
}
