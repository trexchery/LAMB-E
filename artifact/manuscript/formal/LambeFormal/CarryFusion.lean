import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Ring
import Mathlib.Tactic.Positivity

/-!
# Fused carry comparison

Manuscript `LAMB-E.typ` at `8fde8a8`, “Fusing the carry with the comparison”.

After Euclidean division `X = B^n q + r` with `0 ≤ r < B^n` and `B > 0`, the quotient is
negative exactly when `X` is negative. The arithmetic-hybrid prime

`P = (2^228 - 31) 2^228 + 1`

is odd, and `2^141 < (P - 1) / 2`, so a quotient whose absolute value is `< 2^141`
is unchanged by the centred residue in `[-(P-1)/2, (P-1)/2]`. The manuscript’s bound
`|q| < 2^141` is conditional on `H < 2^3594` from the arithmetic-geometric mean; that
estimate is not proved here. The comparison itself is.

`Wings.ExactTruncation.exact_modp_wrap_eq` reconstructs an unsigned sum from a mod-`p`
opening. Theorem 2’s comparison is a signed floor quotient, so that Nat identity is not
an assumption of these proofs.
-/

namespace LambeFormal

theorem floor_div_neg_iff {a b : ℤ} (hb : 0 < b) : a / b < 0 ↔ a < 0 := by
  constructor
  · intro h
    by_contra hnn
    have ha : 0 ≤ a := by omega
    have hquot : 0 ≤ a / b := Int.ediv_nonneg ha (Int.le_of_lt hb)
    omega
  · intro h
    exact Int.ediv_neg_of_neg_of_pos h hb

theorem high_digit_sign (B : ℤ) (n : ℕ) (X q r : ℤ) (hB : 0 < B) (_hn : 0 < n)
    (hX : X = B ^ n * q + r) (hr0 : 0 ≤ r) (hr : r < B ^ n) : q < 0 ↔ X < 0 := by
  have hpow : 0 < B ^ n := pow_pos hB n
  have hq : q = X / B ^ n := by
    have hrepr :=
      (Int.ediv_emod_unique (a := X) (b := B ^ n) (r := r) (q := q) hpow).mpr ?_
    · exact hrepr.1.symm
    refine ⟨?_, hr0, hr⟩
    rw [hX]
    ring
  have hr' : r = X % B ^ n := by
    have hrepr :=
      (Int.ediv_emod_unique (a := X) (b := B ^ n) (r := r) (q := q) hpow).mpr ?_
    · exact hrepr.2.symm
    refine ⟨?_, hr0, hr⟩
    rw [hX]
    ring
  rw [hq]
  exact floor_div_neg_iff hpow

def manuscriptPrime : ℤ := (2 ^ 228 - 31) * 2 ^ 228 + 1

theorem manuscriptPrime_half :
    (manuscriptPrime - 1) / 2 = (2 ^ 228 - 31) * 2 ^ 227 := by
  have hsub : manuscriptPrime - 1 = (2 ^ 228 - 31) * 2 ^ 228 := by
    unfold manuscriptPrime
    ring
  have hpow : (2 : ℤ) ^ 228 = 2 * 2 ^ 227 := by
    rw [show (228 : ℕ) = 227 + 1 by decide, pow_succ]
    ring
  rw [hsub, hpow, ← mul_assoc]
  exact Int.ediv_eq_of_eq_mul_right (by decide) rfl

theorem manuscript_pow141_lt_half :
    (2 : ℤ) ^ 141 < (manuscriptPrime - 1) / 2 := by
  rw [manuscriptPrime_half]
  norm_num

/-- Centred residue in `[-(P-1)/2, (P-1)/2]` for odd positive `P`. -/
def centeredMod (P x : ℤ) : ℤ :=
  let r := x % P
  if r ≤ (P - 1) / 2 then r else r - P

theorem centeredMod_eq_of_mem (P x : ℤ) (hP : 0 < P)
    (hodd : 2 * ((P - 1) / 2) = P - 1)
    (hx0 : -((P - 1) / 2) ≤ x) (hx1 : x ≤ (P - 1) / 2) :
    centeredMod P x = x := by
  set M : ℤ := (P - 1) / 2
  have hM : 2 * M = P - 1 := by simpa [M] using hodd
  have hP' : P = 2 * M + 1 := by omega
  unfold centeredMod
  by_cases hx : 0 ≤ x
  · have hxP : x < P := by omega
    have hmod : x % P = x := (Int.ediv_emod_unique (a := x) (b := P) (r := x) (q := 0) hP).mpr
      ⟨by ring, hx, hxP⟩ |>.2
    change (if x % P ≤ M then x % P else x % P - P) = x
    rw [hmod, if_pos hx1]
  · have hxneg : x < 0 := by omega
    have hr0 : 0 ≤ x + P := by omega
    have hrP : x + P < P := by omega
    have huniq :=
      (Int.ediv_emod_unique (a := x) (b := P) (r := x + P) (q := -1) hP).mpr
        ⟨by ring, hr0, hrP⟩
    have hgt : ¬ x + P ≤ M := by
      have : M + 1 ≤ x + P := by omega
      omega
    simp [huniq.2, hgt, M]

theorem manuscriptPrime_odd : 2 * ((manuscriptPrime - 1) / 2) = manuscriptPrime - 1 := by
  rw [manuscriptPrime_half]
  have hpow : (2 : ℤ) ^ 228 = 2 * 2 ^ 227 := by
    rw [show (228 : ℕ) = 227 + 1 by decide, pow_succ]
    ring
  have hsub : manuscriptPrime - 1 = (2 ^ 228 - 31) * 2 ^ 228 := by
    unfold manuscriptPrime
    ring
  rw [hsub, hpow]
  ring

theorem centered_high_digit_of_pow141 (B X : ℤ) (hB : 0 < B)
    (hq : |X / B| < (2 : ℤ) ^ 141) :
    centeredMod manuscriptPrime (X / B) = X / B ∧
      (centeredMod manuscriptPrime (X / B) < 0 ↔ X < 0) := by
  have hP : 0 < manuscriptPrime := by
    unfold manuscriptPrime
    positivity
  have habs : |X / B| ≤ (manuscriptPrime - 1) / 2 := by
    have hlt : (2 : ℤ) ^ 141 ≤ (manuscriptPrime - 1) / 2 :=
      le_of_lt manuscript_pow141_lt_half
    have hq' : |X / B| ≤ (2 : ℤ) ^ 141 - 1 := by omega
    omega
  have hx0 : -((manuscriptPrime - 1) / 2) ≤ X / B := by
    have := neg_le_of_abs_le habs
    simpa using this
  have hx1 : X / B ≤ (manuscriptPrime - 1) / 2 := le_of_abs_le habs
  have heq := centeredMod_eq_of_mem manuscriptPrime (X / B) hP manuscriptPrime_odd hx0 hx1
  refine ⟨heq, ?_⟩
  rw [heq]
  exact floor_div_neg_iff hB

end LambeFormal
