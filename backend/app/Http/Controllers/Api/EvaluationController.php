<?php
namespace App\Http\Controllers\Api;
use App\Http\Controllers\Controller;
use App\Models\{Evaluation,User};
use Illuminate\Http\Request;
class EvaluationController extends Controller {
 public function index(Request $r){$u=$r->user();$q=Evaluation::query()->latest();if($u->role==='instructor')$q->where('instructor_id',$u->id);elseif($u->role==='student')$q->where('student_id',$u->id);else $q->whereIn('student_id',$u->children()->pluck('users.id'));return $q->get();}
 public function store(Request $r){$u=$r->user();abort_unless($u->role==='instructor',403);$d=$r->validate(['student_id'=>'required|exists:users,id','title'=>'required|string|max:150','score'=>'nullable|numeric|min:0|max:100','feedback'=>'nullable|string','evaluated_at'=>'required|date','skill_level'=>'nullable|string|max:60']);$student=User::where('id',$d['student_id'])->where('role','student')->where('course_id',$u->course_id)->firstOrFail();return Evaluation::create($d+['instructor_id'=>$u->id,'course_id'=>$student->course_id]);}
}
