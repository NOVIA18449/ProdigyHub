<?php
namespace App\Models;
use Illuminate\Database\Eloquent\Model;
class Course extends Model {
 protected $fillable=['name','monthly_price','duration','level_range','is_active'];
 protected function casts(): array { return ['monthly_price'=>'integer','is_active'=>'boolean']; }
 public function students(){ return $this->hasMany(User::class); }
}
