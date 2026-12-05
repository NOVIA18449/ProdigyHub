<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\CourseSchedule;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;

class CourseScheduleController extends Controller
{
    // Menampilkan semua jadwal kursus
    public function index()
    {
        return CourseSchedule::with(['course', 'instructor'])
            ->where('is_active', true)
            ->orderByRaw("
                CASE day_of_week
                    WHEN 'monday' THEN 1
                    WHEN 'tuesday' THEN 2
                    WHEN 'wednesday' THEN 3
                    WHEN 'thursday' THEN 4
                    WHEN 'friday' THEN 5
                    WHEN 'saturday' THEN 6
                    WHEN 'sunday' THEN 7
                END
            ")
            ->orderBy('start_time')
            ->get();
    }

    // Menambahkan jadwal kursus
    public function store(Request $request)
    {
        $user = $request->user();

        abort_unless($user->role === 'instructor', 403);

        $data = $request->validate([
            'day_of_week' => 'required|in:monday,tuesday,wednesday,thursday,friday,saturday,sunday',
            'start_time' => 'required|date_format:H:i',
            'end_time' => 'required|date_format:H:i|after:start_time',
            'room' => 'nullable|string|max:80',
        ]);

        $conflict = CourseSchedule::where('is_active', true)
            ->where('day_of_week', $data['day_of_week'])
            ->where('start_time', '<', $data['end_time'])
            ->where('end_time', '>', $data['start_time'])
            ->exists();

        if ($conflict) {
            throw ValidationException::withMessages([
                'start_time' => 'Jadwal bertabrakan dengan kursus lain. Silakan pilih waktu berbeda.',
            ]);
        }

        return CourseSchedule::create([
            'course_id' => $user->course_id,
            'instructor_id' => $user->id,
            'day_of_week' => $data['day_of_week'],
            'start_time' => $data['start_time'],
            'end_time' => $data['end_time'],
            'room' => $data['room'] ?? null,
            'is_active' => true,
        ]);
    }

    // Mengubah jadwal kursus
    public function update(Request $request, CourseSchedule $courseSchedule)
    {
        $user = $request->user();

        abort_unless(
            $user->role === 'instructor'
            && $courseSchedule->instructor_id == $user->id,
            403
        );

        $data = $request->validate([
            'day_of_week' => 'sometimes|in:monday,tuesday,wednesday,thursday,friday,saturday,sunday',
            'start_time' => 'sometimes|date_format:H:i',
            'end_time' => 'sometimes|date_format:H:i',
            'room' => 'nullable|string|max:80',
            'is_active' => 'sometimes|boolean',
        ]);

        $day = $data['day_of_week'] ?? $courseSchedule->day_of_week;
        $start = $data['start_time'] ?? $courseSchedule->start_time;
        $end = $data['end_time'] ?? $courseSchedule->end_time;

        if ($start >= $end) {
            throw ValidationException::withMessages([
                'end_time' => 'Jam selesai harus lebih besar dari jam mulai.',
            ]);
        }

        $active = $data['is_active'] ?? $courseSchedule->is_active;

        if ($active) {
            $conflict = CourseSchedule::where('is_active', true)
                ->where('day_of_week', $day)
                ->where('id', '!=', $courseSchedule->id)
                ->where('start_time', '<', $end)
                ->where('end_time', '>', $start)
                ->exists();

            if ($conflict) {
                throw ValidationException::withMessages([
                    'start_time' => 'Jadwal bertabrakan dengan kursus lain.',
                ]);
            }
        }

        $courseSchedule->update($data);

        return $courseSchedule->refresh()->load(['course', 'instructor']);
    }

    // Menghapus jadwal kursus
    public function destroy(Request $request, CourseSchedule $courseSchedule)
    {
        $user = $request->user();

        abort_unless(
            $user->role === 'instructor'
            && $courseSchedule->instructor_id == $user->id,
            403
        );

        $courseSchedule->delete();

        return response()->json([
            'message' => 'Jadwal kursus berhasil dihapus.'
        ]);
    }
}
