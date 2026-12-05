<?php
namespace App\Http\Controllers\Api;
use App\Http\Controllers\Controller;
use App\Models\{Schedule,User};
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Carbon\Carbon;
class ScheduleController extends Controller {
 public function index(Request $r) {
  $u=$r->user(); $q=Schedule::query()->orderBy('starts_at');
  if($u->role==='instructor') $q->where('instructor_id',$u->id);
  elseif($u->role==='student') $q->where('student_id',$u->id);
  else $q->whereIn('student_id',$u->children()->pluck('users.id'));
  return $q->get();
 }
 public function store(Request $r) {
  $u=$r->user(); abort_unless($u->role==='instructor',403);
  $d=$r->validate(['student_id'=>'required|exists:users,id','starts_at'=>'required|date','ends_at'=>'required|date|after:starts_at','room'=>'nullable|string|max:80','title'=>'nullable|string|max:150','notes'=>'nullable|string']);
  $student=User::where('id',$d['student_id'])->where('role','student')->where('course_id',$u->course_id)->firstOrFail();
  $start=Carbon::parse($d['starts_at']); $end=Carbon::parse($d['ends_at']);
  $conflict=Schedule::whereIn('status',['pending','confirmed'])->where(function($q)use($u,$student,$start,$end){$q->where('instructor_id',$u->id)->orWhere('student_id',$student->id);})->where('starts_at','<',$end)->where('ends_at','>',$start)->exists();
  if($conflict) throw ValidationException::withMessages(['starts_at'=>'Jadwal bertabrakan dengan jadwal Instructor atau murid.']);
  return Schedule::create(['course_id'=>$u->course_id,'instructor_id'=>$u->id,'student_id'=>$student->id,'title'=>$d['title']??$u->course->name.' Class','starts_at'=>$start,'ends_at'=>$end,'room'=>$d['room']??null,'notes'=>$d['notes']??null,'status'=>'confirmed']);
 }
 public function show(Request $r,Schedule $schedule){$this->authorizeView($r,$schedule);return $schedule;}
 public function update(Request $r,Schedule $schedule) {
  abort_unless($r->user()->role==='instructor' && $schedule->instructor_id===$r->user()->id,403);
  $d=$r->validate(['starts_at'=>'sometimes|date','ends_at'=>'sometimes|date|after:starts_at','room'=>'nullable|string|max:80','status'=>'sometimes|in:confirmed,completed,cancelled,rescheduled','notes'=>'nullable|string']);
  $schedule->update($d); return $schedule->refresh();
 }
 public function destroy(Request $r,Schedule $schedule){abort_unless($r->user()->role==='instructor'&&$schedule->instructor_id===$r->user()->id,403);$schedule->delete();return response()->noContent();}
 private function authorizeView($r,$s){$u=$r->user();$ok=($u->role==='instructor'&&$s->instructor_id===$u->id)||($u->role==='student'&&$s->student_id===$u->id)||($u->role==='parent'&&$u->children()->where('student_id',$s->student_id)->exists());abort_unless($ok,403);}
}
