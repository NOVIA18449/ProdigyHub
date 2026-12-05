<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class Schedule extends Model {
  protected $fillable=['course_id','instructor_id','student_id','title','starts_at','ends_at','room','status','notes'];
}
