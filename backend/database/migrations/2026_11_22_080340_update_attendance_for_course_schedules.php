
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('attendance', function (Blueprint $table) {
            $table->dropForeign(['schedule_id']);
            $table->dropUnique(['schedule_id', 'student_id']);
            $table->dropColumn('schedule_id');
        });

        Schema::table('attendance', function (Blueprint $table) {
            $table->foreignId('course_schedule_id')
                ->after('id')
                ->constrained('course_schedules')
                ->cascadeOnDelete();

            $table->date('session_date')
                ->after('student_id');

            $table->unique(
                ['course_schedule_id', 'student_id', 'session_date'],
                'attendance_course_student_date_unique'
            );
        });
    }

    public function down(): void
    {
        Schema::table('attendance', function (Blueprint $table) {
            $table->dropUnique(
                'attendance_course_student_date_unique'
            );

            $table->dropForeign(['course_schedule_id']);
            $table->dropColumn([
                'course_schedule_id',
                'session_date',
            ]);
        });

        Schema::table('attendance', function (Blueprint $table) {
            $table->foreignId('schedule_id')
                ->constrained('schedules')
                ->cascadeOnDelete();

            $table->unique(['schedule_id', 'student_id']);
        });
    }
};
