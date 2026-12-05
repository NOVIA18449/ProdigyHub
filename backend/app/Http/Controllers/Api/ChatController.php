<?php
namespace App\Http\Controllers\Api;
use App\Http\Controllers\Controller;
use App\Models\{User};
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
class ChatController extends Controller {
 private function pair(Request $r,$studentId){$u=$r->user();$student=User::where('id',$studentId)->where('role','student')->firstOrFail();$instructor=$student->instructor();abort_unless($instructor,404);$allowed=($u->id===$student->id)||($u->id===$instructor->id);abort_unless($allowed,403);return [$student,$instructor];}
 public function index(Request $r,$student){[$s,$i]=$this->pair($r,$student);$c=DB::table('conversations')->where('student_id',$s->id)->where('instructor_id',$i->id)->first();if(!$c)return [];return DB::table('messages')->where('conversation_id',$c->id)->orderBy('created_at')->get();}
 public function store(Request $r,$student){[$s,$i]=$this->pair($r,$student);$d=$r->validate(['body'=>'nullable|string|max:5000','file'=>'nullable|file|max:20480']);if(empty($d['body'])&&!$r->hasFile('file'))abort(422,'Pesan atau lampiran wajib diisi.');$cid=DB::table('conversations')->where('student_id',$s->id)->where('instructor_id',$i->id)->value('id');if(!$cid)$cid=DB::table('conversations')->insertGetId(['student_id'=>$s->id,'instructor_id'=>$i->id,'created_at'=>now(),'updated_at'=>now()]);$path=$r->file('file')?->store('chat','public');$id=DB::table('messages')->insertGetId(['conversation_id'=>$cid,'sender_id'=>$r->user()->id,'body'=>$d['body']??null,'attachment_path'=>$path,'attachment_name'=>$r->file('file')?->getClientOriginalName(),'attachment_mime'=>$r->file('file')?->getMimeType(),'created_at'=>now(),'updated_at'=>now()]);return DB::table('messages')->find($id);}
}
