
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('course_schedules', function (Blueprint $table) {
            $table->id();

            $table->foreignId('course_id')
                ->constrained('courses')
                ->cascadeOnDelete();

            $table->foreignId('instructor_id')
                ->constrained('users')
                ->cascadeOnDelete();

            $table->enum('day_of_week', [
                'monday',
                'tuesday',
                'wednesday',
                'thursday',
                'friday',
                'saturday',
                'sunday'
            ]);

            $table->time('start_time');
            $table->time('end_time');

            $table->string('room', 80)->nullable();
            $table->boolean('is_active')->default(true);

            $table->timestamps();

            $table->index(['day_of_week', 'start_time']);
            $table->index(['course_id', 'day_of_week']);
            $table->index(['instructor_id', 'day_of_week']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('course_schedules');
    }
};
