<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Support\Facades\Storage;
use Symfony\Component\HttpFoundation\StreamedResponse;

class MediaController extends Controller
{
    /**
     * Serve public storage files via the CORS-enabled API middleware pipeline.
     */
    public function show(string $path): StreamedResponse
    {
        $normalized = str_replace('\\', '/', ltrim($path, '/'));
        if ($normalized === '' || str_contains($normalized, '..') || str_contains($normalized, "\0")) {
            abort(404);
        }

        $disk = Storage::disk('public');
        if (! $disk->exists($normalized)) {
            abort(404);
        }

        return $disk->response($normalized, null, [
            'Cache-Control' => 'public, max-age=0, must-revalidate',
        ]);
    }
}
