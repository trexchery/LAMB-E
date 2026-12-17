import Init.Data.Nat.PowMod

/-! The integer certificate for the Proth witness used in the correction field. -/

namespace LambeFormal

set_option maxRecDepth 8192

def correctionCofactor : Nat := 2 ^ 228 - 31

def correctionModulus : Nat := correctionCofactor * 2 ^ 228 + 1

theorem correctionModulus_pos : 0 < correctionModulus := by decide +kernel

/-- Modular exponentiation with an explicit recursion bound. All intermediate
products are reduced before they enter the next recursive call. -/
private def boundedPowMod (m : Nat) : Nat → Nat → Nat → Nat
  | 0, _, _ => 1 % m
  | k + 1, b, e =>
    let r := boundedPowMod m k (b * b % m) (e / 2)
    if e % 2 = 1 then r * b % m else r

private theorem boundedPowMod_eq (m k b e : Nat) (h : e < 2 ^ k) :
    boundedPowMod m k b e = Nat.powMod b e m := by
  induction k generalizing b e with
  | zero =>
    have he : e = 0 := by simp only [Nat.pow_zero] at h; omega
    subst e
    exact (Nat.powMod_zero _ _).symm
  | succ k ih =>
    have hh : e / 2 < 2 ^ k := (Nat.div_lt_iff_lt_mul (by decide)).mpr
      (by rwa [← Nat.pow_succ])
    rw [boundedPowMod, ih _ _ hh]
    by_cases he : e = 0
    · subst e
      simp [Nat.powMod_zero]
    · rw [Nat.powMod.eq_def b e m, ite_eq_right he]

theorem correction_proth_certificate :
    Nat.powMod 7 (correctionCofactor * 2 ^ 227) correctionModulus = correctionModulus - 1 := by
  exact (boundedPowMod_eq correctionModulus 455 7 (correctionCofactor * 2 ^ 227)
    (by decide +kernel)).symm.trans (by decide +kernel)

end LambeFormal
