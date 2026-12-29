def allB : (Nat → Bool) → Nat → Bool
  | _, 0 => true
  | f, n + 1 => f n && allB f n

def withV (m : Nat) (f : Nat → Bool) : Bool :=
  match m with
  | 0 => f 0
  | j + 1 => f (j + 1)

theorem t_diff : allB (fun i => allB (fun j => withV ((i * 250 + j + 1) * 2 ^ 64 + (i * 250 + j) + 1) (fun n => decide (0 < n))) 250) 160 = true := by
  decide +kernel
