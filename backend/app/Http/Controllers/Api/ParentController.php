<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class ParentController extends Controller
{
    public function link(Request $request)
    {
        abort_unless($request->user()->role === 'parent', 403);

        $data = $request->validate([
            'code' => 'required|string',
            'relationship' => 'nullable|string|max:40',
        ]);

        $student = User::where('role', 'student')
            ->where('parent_link_code', strtoupper($data['code']))
            ->first();

        if (!$student) {
            throw ValidationException::withMessages([
                'code' => 'Kode penghubung tidak valid.',
            ]);
        }

        if ($request->user()->children()->where('student_id', $student->id)->exists()) {
            return response()->json(['message' => 'Anak sudah terhubung.']);
        }

        $request->user()->children()->attach($student->id, [
            'relationship' => $data['relationship'] ?? 'Orang Tua',
        ]);

        return response()->json([
            'message' => 'Anak berhasil dihubungkan.',
            'student' => $student->load('course'),
        ]);
    }

    public function children(Request $request)
    {
        abort_unless($request->user()->role === 'parent', 403);

        return $request->user()->children()
            ->with('course')
            ->orderBy('name')
            ->get()
            ->map(function (User $child) {
                $data = $child->toArray();
                $instructor = $child->instructor();
                $data['instructor'] = $instructor?->only(['id', 'name', 'email']);
                return $data;
            })
            ->values();
    }
}
