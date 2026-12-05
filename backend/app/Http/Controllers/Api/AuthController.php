<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Course;
use App\Models\Invoice;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class AuthController extends Controller
{
    public function register(Request $request)
    {
        $request->merge([
            'email' => strtolower(trim((string) $request->input('email'))),
            'parent_code' => strtoupper(trim((string) $request->input('parent_code'))),
        ]);

        $data = $request->validate([
            'name' => ['required', 'string', 'max:120'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'phone' => ['required', 'string', 'max:30'],
            'password' => ['required', 'string', 'min:8'],
            'role' => ['required', 'in:student,parent'],
            'course_id' => ['required_if:role,student', 'nullable', 'integer', 'exists:courses,id'],
            'parent_code' => ['required_if:role,parent', 'nullable', 'string', 'max:30'],
        ]);

        $user = DB::transaction(function () use ($data) {
            $student = null;

            if ($data['role'] === 'parent') {
                $student = User::query()
                    ->where('role', 'student')
                    ->where('parent_link_code', $data['parent_code'])
                    ->first();

                if (!$student) {
                    throw ValidationException::withMessages([
                        'parent_code' => 'Kode penghubung tidak ditemukan. Periksa kode dari akun siswa.',
                    ]);
                }
            }

            $linkCode = null;

            if ($data['role'] === 'student') {
                do {
                    $linkCode = 'PH-' . Str::upper(Str::random(8));
                } while (User::where('parent_link_code', $linkCode)->exists());
            }

            $user = User::create([
                'name' => trim($data['name']),
                'email' => $data['email'],
                'phone' => trim($data['phone']),
                'password' => $data['password'],
                'role' => $data['role'],
                'course_id' => $data['role'] === 'student' ? $data['course_id'] : null,
                'parent_link_code' => $linkCode,
            ]);

            if ($student) {
                $user->children()->syncWithoutDetaching([
                    $student->id => ['relationship' => 'Orang Tua'],
                ]);
            }

            if ($user->role === 'student') {
                $course = Course::findOrFail($user->course_id);

                Invoice::create([
                    'invoice_number' => 'PH-' . now()->format('ym') . '-' . Str::upper(Str::random(6)),
                    'student_id' => $user->id,
                    'course_id' => $course->id,
                    'amount' => $course->monthly_price,
                    'period' => now()->format('F Y'),
                    'due_date' => now()->addDays(7)->toDateString(),
                    'status' => 'pending',
                ]);
            }

            return $user;
        });

        $user->load(['course', 'children.course']);

        $userData = $user->toArray();

        if ($user->role === 'student') {
            $instructor = $user->instructor();
            $userData['instructor'] = $instructor?->only(['id', 'name', 'email']);
        }

        $token = $user->createToken('prodigyhub')->plainTextToken;

        return response()->json([
            'message' => 'Registrasi berhasil.',
            'user' => $userData,
            'token' => $token,
            'parent_link_code' => $user->parent_link_code,
        ], 201);
    }

    public function login(Request $request)
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);

        $user = User::query()
            ->where('email', strtolower(trim($data['email'])))
            ->first();

        if (!$user || !Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages([
                'email' => 'Email atau password tidak sesuai.',
            ]);
        }

        $user->load(['course', 'children.course']);
        $userData = $user->toArray();

        if ($user->role === 'student') {
            $instructor = $user->instructor();
            $userData['instructor'] = $instructor?->only(['id', 'name', 'email']);
        }

        if ($user->role === 'parent') {
            $children = $user->children;

            $userData['children'] = $children->map(function (User $child) {
                $data = $child->toArray();
                $instructor = $child->instructor();
                $data['instructor'] = $instructor?->only(['id', 'name', 'email']);

                return $data;
            })->values()->all();
        }

        return response()->json([
            'user' => $userData,
            'token' => $user->createToken('prodigyhub')->plainTextToken,
        ]);
    }

    public function me(Request $request)
    {
        $user = $request->user()->load(['course', 'children.course']);

        return response()->json($user);
    }

    public function logout(Request $request)
    {
        $request->user()->currentAccessToken()?->delete();

        return response()->json([
            'message' => 'Logout berhasil.',
        ]);
    }
}
