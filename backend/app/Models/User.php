<?php
namespace App\Models;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;
use Illuminate\Notifications\Notifiable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
class User extends Authenticatable {
    use HasApiTokens, HasFactory, Notifiable;
    protected $fillable=['name','email','phone','password','role','course_id','parent_link_code'];
    protected $hidden=['password','remember_token'];
    protected function casts(): array { return ['password'=>'hashed']; }
    public function course(): BelongsTo { return $this->belongsTo(Course::class); }
    public function children(): BelongsToMany { return $this->belongsToMany(self::class,'parent_student','parent_id','student_id')->withPivot('relationship')->withTimestamps(); }
    public function parents(): BelongsToMany { return $this->belongsToMany(self::class,'parent_student','student_id','parent_id')->withTimestamps(); }
    public function instructor() { return self::where('role','instructor')->where('course_id',$this->course_id)->first(); }
}
