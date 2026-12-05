<?php
namespace Database\Seeders;
use Illuminate\Database\Seeder;
use App\Models\{User,Course};
class DatabaseSeeder extends Seeder {
 public function run(): void {
  $courses=[
   ['name'=>'Piano','monthly_price'=>450000,'duration'=>'50 menit','level_range'=>'Beginner – Advanced'],
   ['name'=>'Guitar','monthly_price'=>550000,'duration'=>'50 menit','level_range'=>'Beginner – Intermediate'],
   ['name'=>'Vocal','monthly_price'=>500000,'duration'=>'45 menit','level_range'=>'Beginner – Advanced'],
   ['name'=>'Violin','monthly_price'=>600000,'duration'=>'50 menit','level_range'=>'Beginner – Intermediate'],
   ['name'=>'Drum','monthly_price'=>550000,'duration'=>'50 menit','level_range'=>'Beginner – Advanced'],
  ];
  $instructors=[
   ['name'=>'Ms. Clara','email'=>'clara@prodigyhub.app','password'=>'Clara123!','course'=>'Piano'],
   ['name'=>'Mr. Daniel','email'=>'daniel@prodigyhub.app','password'=>'Daniel123!','course'=>'Guitar'],
   ['name'=>'Ms. Michelle','email'=>'michelle@prodigyhub.app','password'=>'Michelle123!','course'=>'Vocal'],
   ['name'=>'Mr. Adrian','email'=>'adrian@prodigyhub.app','password'=>'Adrian123!','course'=>'Violin'],
   ['name'=>'Mr. Kevin','email'=>'kevin@prodigyhub.app','password'=>'Kevin123!','course'=>'Drum'],
  ];
  foreach($courses as $c) Course::updateOrCreate(['name'=>$c['name']],$c);
  foreach($instructors as $i){$course=Course::where('name',$i['course'])->firstOrFail();User::updateOrCreate(['email'=>$i['email']],['name'=>$i['name'],'password'=>$i['password'],'role'=>'instructor','course_id'=>$course->id]);}
 }
}
