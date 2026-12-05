<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Attendance;
use App\Models\CourseSchedule;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class AttendanceController extends Controller
{
    /**
     * Mengambil riwayat kehadiran berdasarkan role pengguna.
     */
    public function index(Request $request)
    {
        $user = $request->user();

        $query = Attendance::with([
            'courseSchedule.course',
            'student',
            'instructor',
        ]);

        if ($user->role === 'instructor') {
            $query->where('instructor_id', $user->id);
        } elseif ($user->role === 'student') {
            $query->where('student_id', $user->id);
        } elseif ($user->role === 'parent') {
            $studentIds = $user->children()->pluck('users.id');

            $query->whereIn('student_id', $studentIds);
        } else {
            abort(403, 'Role pengguna tidak dikenali.');
        }

        return response()->json(
            $query
                ->orderByDesc('session_date')
                ->orderByDesc('created_at')
                ->get()
        );
    }

    /**
     * Mencatat atau memperbarui kehadiran siswa.
     */
    public function store(Request $request)
    {
        $instructor = $request->user();

        abort_unless(
            $instructor->role === 'instructor',
            403,
            'Hanya Instructor yang dapat mencatat kehadiran.'
        );

        $data = $request->validate([
            'course_schedule_id' => 'required|exists:course_schedules,id',
            'student_id' => 'required|exists:users,id',
            'session_date' => 'required|date',
            'status' => 'required|in:present,late,absent,excused',
            'notes' => 'nullable|string|max:1000',
        ]);

        // Pastikan jadwal merupakan milik instructor yang login.
        $courseSchedule = CourseSchedule::where(
            'id',
            $data['course_schedule_id']
        )
            ->where('instructor_id', $instructor->id)
            ->where('course_id', $instructor->course_id)
            ->where('is_active', true)
            ->firstOrFail();

        // Pastikan siswa terdaftar pada kursus yang sama.
        $student = User::where('id', $data['student_id'])
            ->where('role', 'student')
            ->where('course_id', $courseSchedule->course_id)
            ->firstOrFail();

        // Pastikan tanggal sesuai dengan hari jadwal rutin.
        $dayNames = [
            1 => 'monday',
            2 => 'tuesday',
            3 => 'wednesday',
            4 => 'thursday',
            5 => 'friday',
            6 => 'saturday',
            7 => 'sunday',
        ];

        $sessionDay = strtolower(
            \Carbon\Carbon::parse($data['session_date'])->format('l')
        );

        if ($sessionDay !== $courseSchedule->day_of_week) {
            throw ValidationException::withMessages([
                'session_date' => [
                    'Tanggal pertemuan tidak sesuai dengan hari jadwal kursus.',
                ],
            ]);
        }

        // Satu siswa hanya memiliki satu catatan
        // untuk jadwal dan tanggal pertemuan yang sama.
        $attendance = Attendance::updateOrCreate(
            [
                'course_schedule_id' => $courseSchedule->id,
                'student_id' => $student->id,
                'session_date' => $data['session_date'],
            ],
            [
                'instructor_id' => $instructor->id,
                'status' => $data['status'],
                'notes' => $data['notes'] ?? null,
                'recorded_at' => now(),
            ]
        );

        return response()->json([
            'message' => 'Kehadiran berhasil disimpan.',
            'data' => $attendance->load([
                'courseSchedule.course',
                'student',
                'instructor',
            ]),
        ], 200);
    }
}
