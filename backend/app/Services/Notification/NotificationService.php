<?php

namespace App\Services\Notification;

use App\Models\Notification;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Pagination\LengthAwarePaginator;

class NotificationService
{
    public function send(
        int $companyId,
        int $userId,
        string $type,
        string $title,
        string $message,
        ?array $data = null
    ): Notification {
        return Notification::create([
            'id_companies' => $companyId,
            'id_users' => $userId,
            'type' => $type,
            'title' => $title,
            'message' => $message,
            'data' => $data,
            'is_read' => false,
            'read_at' => null,
        ]);
    }

    public function notifyAdmins(
        int $companyId,
        string $type,
        string $title,
        string $message,
        ?array $data = null,
        ?int $exceptUserId = null
    ): int {
        return $this->notifyUsers(
            $companyId,
            $type,
            $title,
            $message,
            $data,
            $exceptUserId,
            ['owner', 'superadmin', 'super_admin', 'hr', 'manager']
        );
    }

    public function notifyCompanyUsers(
        int $companyId,
        string $type,
        string $title,
        string $message,
        ?array $data = null,
        ?int $exceptUserId = null
    ): int {
        return $this->notifyUsers($companyId, $type, $title, $message, $data, $exceptUserId);
    }

    protected function notifyUsers(
        int $companyId,
        string $type,
        string $title,
        string $message,
        ?array $data = null,
        ?int $exceptUserId = null,
        ?array $roles = null
    ): int {
        $users = User::where('id_companies', $companyId)
            ->where('is_active', true)
            ->when($roles, fn ($q) => $q->whereIn('role', $roles))
            ->when($exceptUserId, fn ($q) => $q->where('id_users', '!=', $exceptUserId))
            ->get();

        foreach ($users as $user) {
            $this->send($companyId, $user->id_users, $type, $title, $message, $data);
        }

        return $users->count();
    }

    public function getUserNotifications(User $user, ?bool $unreadOnly = false, int $perPage = 20): LengthAwarePaginator
    {
        $query = Notification::where('id_companies', $user->id_companies)
            ->where('id_users', $user->id_users)
            ->orderBy('created_at', 'desc')
            ->orderBy('id_notifications', 'desc');

        if ($unreadOnly) {
            $query->where('is_read', false);
        }

        return $query->paginate($perPage);
    }

    public function getUnreadCount(User $user): int
    {
        return Notification::where('id_companies', $user->id_companies)
            ->where('id_users', $user->id_users)
            ->where('is_read', false)
            ->count();
    }

    public function markAsRead(int $idNotification, User $user): ?Notification
    {
        $notification = Notification::where('id_companies', $user->id_companies)
            ->where('id_users', $user->id_users)
            ->find($idNotification);

        if (! $notification) {
            return null;
        }

        if (! $notification->is_read) {
            $notification->update([
                'is_read' => true,
                'read_at' => Carbon::now(),
            ]);
        }

        return $notification;
    }

    public function markAllAsRead(User $user): int
    {
        return Notification::where('id_companies', $user->id_companies)
            ->where('id_users', $user->id_users)
            ->where('is_read', false)
            ->update([
                'is_read' => true,
                'read_at' => Carbon::now(),
            ]);
    }

    public function deleteNotification(int $idNotification, User $user): bool
    {
        $notification = Notification::where('id_companies', $user->id_companies)
            ->where('id_users', $user->id_users)
            ->find($idNotification);

        if (! $notification) {
            return false;
        }

        return (bool) $notification->delete();
    }
}
