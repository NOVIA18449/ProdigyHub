<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Attendance extends Model
{
    protected $table = 'attendance';

    protected $fillable = [
        'course_schedule_id',
        'student_id',
        'instructor_id',
        'session_date',
        'status',
        'notes',
        'recorded_at',
    ];

    protected $casts = [
        'session_date' => 'date',
        'recorded_at' => 'datetime',
    ];

    public function courseSchedule(): BelongsTo
    {
        return $this->belongsTo(
            CourseSchedule::class,
            'course_schedule_id'
        );
    }

    public function student(): BelongsTo
    {
        return $this->belongsTo(User::class, 'student_id');
    }

    public function instructor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'instructor_id');
    }
}
