<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration {
    public function up(): void {
        Schema::create('courses', function (Blueprint $t) {
            $t->id(); $t->string('name')->unique(); $t->unsignedInteger('monthly_price');
            $t->string('duration')->default('50 menit'); $t->string('level_range')->nullable();
            $t->boolean('is_active')->default(true); $t->timestamps();
        });
        // Laravel already creates the users table in its default migration.
        // Add Prodigy Hub-specific columns instead of creating users twice.
        Schema::table('users', function (Blueprint $t) {
            $t->string('phone')->nullable()->after('email');
            $t->enum('role', ['instructor', 'student', 'parent'])->default('student')->after('password');
            $t->foreignId('course_id')->nullable()->after('role')->constrained('courses')->nullOnDelete();
            $t->string('parent_link_code')->nullable()->unique()->after('course_id');
        });
        Schema::create('parent_student', function (Blueprint $t) {
            $t->id(); $t->foreignId('parent_id')->constrained('users')->cascadeOnDelete();
            $t->foreignId('student_id')->constrained('users')->cascadeOnDelete();
            $t->string('relationship')->default('Orang Tua'); $t->timestamps();
            $t->unique(['parent_id','student_id']);
        });
        Schema::create('schedules', function (Blueprint $t) {
            $t->id(); $t->foreignId('course_id')->constrained(); $t->foreignId('instructor_id')->constrained('users');
            $t->foreignId('student_id')->constrained('users'); $t->string('title');
            $t->dateTime('starts_at'); $t->dateTime('ends_at'); $t->string('room')->nullable();
            $t->enum('status',['pending','confirmed','completed','cancelled','rescheduled'])->default('confirmed');
            $t->text('notes')->nullable(); $t->timestamps(); $t->index(['instructor_id','starts_at']);
        });
        Schema::create('attendance', function (Blueprint $t) {
            $t->id(); $t->foreignId('schedule_id')->constrained()->cascadeOnDelete();
            $t->foreignId('student_id')->constrained('users')->cascadeOnDelete();
            $t->foreignId('instructor_id')->constrained('users'); $t->enum('status',['present','late','absent','excused']);
            $t->text('notes')->nullable(); $t->timestamp('recorded_at')->nullable(); $t->timestamps();
            $t->unique(['schedule_id','student_id']);
        });
        Schema::create('materials', function (Blueprint $t) {
            $t->id(); $t->foreignId('course_id')->constrained(); $t->foreignId('instructor_id')->constrained('users');
            $t->string('title'); $t->text('description')->nullable(); $t->string('original_name');
            $t->string('file_path'); $t->string('mime_type'); $t->unsignedBigInteger('file_size');
            $t->enum('status',['draft','published'])->default('draft'); $t->timestamp('published_at')->nullable(); $t->timestamps();
        });
        Schema::create('evaluations', function (Blueprint $t) {
            $t->id(); $t->foreignId('student_id')->constrained('users')->cascadeOnDelete();
            $t->foreignId('instructor_id')->constrained('users'); $t->foreignId('course_id')->constrained();
            $t->string('title'); $t->decimal('score',5,2)->nullable(); $t->text('feedback')->nullable();
            $t->date('evaluated_at'); $t->string('skill_level')->nullable(); $t->timestamps();
        });
        Schema::create('skill_histories', function (Blueprint $t) {
            $t->id(); $t->foreignId('student_id')->constrained('users')->cascadeOnDelete();
            $t->foreignId('instructor_id')->constrained('users'); $t->string('from_level')->nullable();
            $t->string('to_level'); $t->text('reason')->nullable(); $t->timestamp('changed_at'); $t->timestamps();
        });
        Schema::create('invoices', function (Blueprint $t) {
            $t->id(); $t->string('invoice_number')->unique(); $t->foreignId('student_id')->constrained('users');
            $t->foreignId('course_id')->constrained(); $t->unsignedInteger('amount'); $t->string('period');
            $t->date('due_date'); $t->enum('status',['pending','paid','overdue'])->default('pending');
            $t->timestamp('paid_at')->nullable(); $t->timestamps();
        });
        Schema::create('payments', function (Blueprint $t) {
            $t->id(); $t->foreignId('invoice_id')->constrained()->cascadeOnDelete();
            $t->foreignId('parent_id')->constrained('users'); $t->string('method')->default('Simulasi');
            $t->string('reference')->unique(); $t->unsignedInteger('amount'); $t->enum('status',['success','failed'])->default('success');
            $t->timestamp('paid_at'); $t->timestamps();
        });
        Schema::create('conversations', function (Blueprint $t) {
            $t->id(); $t->foreignId('student_id')->constrained('users')->cascadeOnDelete();
            $t->foreignId('instructor_id')->constrained('users')->cascadeOnDelete(); $t->timestamps();
            $t->unique(['student_id','instructor_id']);
        });
        Schema::create('messages', function (Blueprint $t) {
            $t->id(); $t->foreignId('conversation_id')->constrained()->cascadeOnDelete();
            $t->foreignId('sender_id')->constrained('users'); $t->text('body')->nullable();
            $t->string('attachment_path')->nullable(); $t->string('attachment_name')->nullable();
            $t->string('attachment_mime')->nullable(); $t->timestamp('read_at')->nullable(); $t->timestamps();
        });
        Schema::create('notifications', function (Blueprint $t) {
            $t->uuid('id')->primary(); $t->string('type'); $t->morphs('notifiable');
            $t->text('data'); $t->timestamp('read_at')->nullable(); $t->timestamps();
        });
    }
    public function down(): void {
        foreach (['notifications','messages','conversations','payments','invoices','skill_histories','evaluations','materials','attendance','schedules','parent_student'] as $table) {
            Schema::dropIfExists($table);
        }
        Schema::table('users', function (Blueprint $t) {
            $t->dropForeign(['course_id']);
            $t->dropUnique(['parent_link_code']);
            $t->dropColumn(['phone', 'role', 'course_id', 'parent_link_code']);
        });
        Schema::dropIfExists('courses');
    }
};
