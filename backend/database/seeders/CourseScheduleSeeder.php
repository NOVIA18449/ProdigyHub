<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\Course;
use App\Models\User;
use App\Models\CourseSchedule;

class CourseScheduleSeeder extends Seeder
{
    public function run(): void
    {
        $schedules = [
            [
                'course' => 'Piano',
                'instructor' => 'clara@prodigyhub.app',
                'day' => 'monday',
                'start' => '09:00:00',
                'end' => '10:30:00',
                'room' => 'Music Room 01',
            ],
            [
                'course' => 'Guitar',
                'instructor' => 'daniel@prodigyhub.app',
                'day' => 'tuesday',
                'start' => '09:00:00',
                'end' => '10:30:00',
                'room' => 'Music Room 02',
            ],
            [
                'course' => 'Vocal',
                'instructor' => 'michelle@prodigyhub.app',
                'day' => 'wednesday',
                'start' => '09:00:00',
                'end' => '10:30:00',
                'room' => 'Vocal Room',
            ],
            [
                'course' => 'Violin',
                'instructor' => 'adrian@prodigyhub.app',
                'day' => 'thursday',
                'start' => '09:00:00',
                'end' => '10:30:00',
                'room' => 'Music Room 03',
            ],
            [
                'course' => 'Drum',
                'instructor' => 'kevin@prodigyhub.app',
                'day' => 'friday',
                'start' => '09:00:00',
                'end' => '10:30:00',
                'room' => 'Drum Room',
            ],
        ];

        foreach ($schedules as $item) {
            $course = Course::where('name', $item['course'])->first();
            $instructor = User::where('email', $item['instructor'])->first();

            if (!$course || !$instructor) {
                throw new \RuntimeException(
                    "Course atau instructor tidak ditemukan: {$item['course']}"
                );
            }

            CourseSchedule::updateOrCreate(
                [
                    'course_id' => $course->id,
                    'day_of_week' => $item['day'],
                ],
                [
                    'instructor_id' => $instructor->id,
                    'start_time' => $item['start'],
                    'end_time' => $item['end'],
                    'room' => $item['room'],
                    'is_active' => true,
                ]
            );
        }
    }
}
