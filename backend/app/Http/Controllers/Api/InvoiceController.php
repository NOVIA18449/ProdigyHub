<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Invoice;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Support\Str;

class InvoiceController extends Controller
{
    private function visible(Request $request)
    {
        $user = $request->user();
        $query = Invoice::query()
            ->with(['student:id,name,email,course_id', 'course:id,name', 'payments'])
            ->latest();

        if ($user->role === 'student') {
            $query->where('student_id', $user->id);
        } elseif ($user->role === 'parent') {
            $query->whereIn('student_id', $user->children()->pluck('users.id'));
        } elseif ($user->role === 'instructor') {
            $studentIds = User::where('role', 'student')
                ->where('course_id', $user->course_id)
                ->pluck('id');
            $query->whereIn('student_id', $studentIds);
        } else {
            abort(403, 'Role pengguna tidak dikenali.');
        }

        return $query;
    }

    public function index(Request $request)
    {
        return $this->visible($request)->get();
    }

    public function show(Request $request, Invoice $invoice)
    {
        abort_unless($this->visible($request)->whereKey($invoice->id)->exists(), 403);
        return $this->visible($request)->whereKey($invoice->id)->firstOrFail();
    }

    public function simulatePayment(Request $request, Invoice $invoice)
    {
        abort_unless(
            $request->user()->role === 'parent' &&
            $request->user()->children()->where('student_id', $invoice->student_id)->exists(),
            403
        );

        if ($invoice->status === 'paid') {
            return response()->json([
                'message' => 'Invoice sudah lunas.',
                'invoice' => $invoice->load(['student', 'course', 'payments']),
            ]);
        }

        $payment = Payment::create([
            'invoice_id' => $invoice->id,
            'parent_id' => $request->user()->id,
            'method' => 'Simulasi',
            'reference' => 'SIM-' . Str::upper(Str::random(12)),
            'amount' => $invoice->amount,
            'status' => 'success',
            'paid_at' => now(),
        ]);

        $invoice->update(['status' => 'paid', 'paid_at' => now()]);

        return response()->json([
            'message' => 'Pembayaran simulasi berhasil.',
            'payment' => $payment,
            'invoice' => $invoice->fresh()->load(['student', 'course', 'payments']),
        ]);
    }
}
