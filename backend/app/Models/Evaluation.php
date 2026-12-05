<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class Evaluation extends Model {
  protected $fillable=['student_id','instructor_id','course_id','title','score','feedback','evaluated_at','skill_level'];
}
