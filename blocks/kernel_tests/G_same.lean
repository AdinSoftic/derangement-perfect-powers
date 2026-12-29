def allB : (Nat → Bool) → Nat → Bool
  | _, 0 => true
  | f, n + 1 => f n && allB f n

theorem t_same : allB (fun i => allB (fun j => decide ((i * 250 + j + 1) * 2 ^ 64 + 1 ≠ 0)) 250) 160 = true := by decide +kernel
