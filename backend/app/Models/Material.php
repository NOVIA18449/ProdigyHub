<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class Material extends Model {
  protected $fillable=['course_id','instructor_id','title','description','original_name','file_path','mime_type','file_size','status','published_at'];
}
