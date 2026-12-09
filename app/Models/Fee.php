<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Factories\HasFactory;

class Fee extends Model
{
    use HasFactory;
    protected $fillable = [
        'course_id', 'fee_type', 'amount', 'academic_year', 'semester', 'due_date', 'description', 'status'
    ];
    protected $casts = ['due_date' => 'date', 'amount' => 'decimal:2'];
    public function course()   { return $this->belongsTo(Course::class); }
    public function payments() { return $this->hasMany(FeePayment::class); }
}
