<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Attendance;
use App\Models\CourseSchedule;
use App\Models\Evaluation;
use App\Models\Invoice;
use App\Models\Material;
use App\Models\User;
use Illuminate\Http\Request;

class DashboardController extends Controller
{
    /**
     * Mengambil maksimal 5 jadwal aktif berikutnya.
     * Jadwal diurutkan berdasarkan hari terdekat dan jam mulai.
     */
    private function upcomingCourseSchedules($query, int $limit = 5)
    {
        $dayOrder = [
            'sunday',
            'monday',
            'tuesday',
            'wednesday',
            'thursday',
            'friday',
            'saturday',
        ];

        $todayIndex = now()->dayOfWeek;

        return $query
            ->with(['course', 'instructor'])
            ->where('is_active', true)
            ->get()
            ->sortBy(function ($schedule) use ($dayOrder, $todayIndex) {
                $scheduleDayIndex = array_search(
                    strtolower($schedule->day_of_week),
                    $dayOrder,
                    true
                );

                if ($scheduleDayIndex === false) {
                    $scheduleDayIndex = 7;
                }

                $dayOffset = ($scheduleDayIndex - $todayIndex + 7) % 7;

                return sprintf(
                    '%02d-%s',
                    $dayOffset,
                    $schedule->start_time
                );
            })
            ->take($limit)
            ->values();
    }

    public function __invoke(Request $request)
    {
        $user = $request->user();

        // ==========================================
        // INSTRUCTOR DASHBOARD
        // ==========================================
        if ($user->role === 'instructor') {
            $courseId = $user->course_id;

            $today = strtolower(now()->format('l'));

            $scheduleQuery = CourseSchedule::where(
                'instructor_id',
                $user->id
            );

            return response()->json([
                'role' => 'instructor',

                'summary' => [
                    'students' => User::where('role', 'student')
                        ->where('course_id', $courseId)
                        ->count(),

                    'schedules_today' => CourseSchedule::where(
                        'instructor_id',
                        $user->id
                    )
                        ->where('day_of_week', $today)
                        ->where('is_active', true)
                        ->count(),

                    'materials' => Material::where(
                        'instructor_id',
                        $user->id
                    )->count(),

                    'pending_evaluations' => Evaluation::where(
                        'instructor_id',
                        $user->id
                    )
                        ->whereNull('score')
                        ->count(),
                ],

                'upcoming_schedules' => $this->upcomingCourseSchedules(
                    $scheduleQuery
                ),
            ]);
        }

        // ==========================================
        // STUDENT DASHBOARD
        // ==========================================
        if ($user->role === 'student') {
            $scheduleQuery = CourseSchedule::where(
                'course_id',
                $user->course_id
            );

            return response()->json([
                'role' => 'student',

                'summary' => [
                    'schedules' => CourseSchedule::where(
                        'course_id',
                        $user->course_id
                    )
                        ->where('is_active', true)
                        ->count(),

                    'attendance' => Attendance::where(
                        'student_id',
                        $user->id
                    )->count(),

                    'evaluations' => Evaluation::where(
                        'student_id',
                        $user->id
                    )->count(),

                    'unpaid_invoices' => Invoice::where(
                        'student_id',
                        $user->id
                    )
                        ->where('status', '!=', 'paid')
                        ->count(),
                ],

                'upcoming_schedules' => $this->upcomingCourseSchedules(
                    $scheduleQuery
                ),
            ]);
        }

        // ==========================================
        // PARENT DASHBOARD
        // ==========================================
        if ($user->role === 'parent') {
            $childIds = $user->children()->pluck('users.id');

            $courseIds = User::whereIn('id', $childIds)
                ->whereNotNull('course_id')
                ->distinct()
                ->pluck('course_id');

            $scheduleQuery = CourseSchedule::whereIn(
                'course_id',
                $courseIds
            );

            return response()->json([
                'role' => 'parent',

                'summary' => [
                    'children' => $childIds->count(),

                    'unpaid_invoices' => Invoice::whereIn(
                        'student_id',
                        $childIds
                    )
                        ->where('status', '!=', 'paid')
                        ->count(),

                    'upcoming_schedules' => CourseSchedule::whereIn(
                        'course_id',
                        $courseIds
                    )
                        ->where('is_active', true)
                        ->count(),
                ],

                'upcoming_schedules' => $this->upcomingCourseSchedules(
                    $scheduleQuery
                ),
            ]);
        }

        return response()->json([
            'message' => 'Role pengguna tidak dikenali.',
        ], 403);
    }

    /**
     * Mengambil daftar siswa berdasarkan kursus Instructor.
     */
    public function students(Request $request)
    {
        $instructor = $request->user();

        if ($instructor->role !== 'instructor') {
            return response()->json([
                'message' => 'Akses hanya untuk Instructor.',
            ], 403);
        }

        $students = User::where('role', 'student')
            ->where('course_id', $instructor->course_id)
            ->with('course')
            ->orderBy('name')
            ->get([
                'id',
                'name',
                'email',
                'phone',
                'course_id',
            ]);

        return response()->json([
            'message' => 'Daftar siswa berhasil diambil.',
            'data' => $students,
        ]);
    }
}
