import LambeProbability.Sampling
import Mathlib.Data.Int.Basic

/-! Appendix K's signed scalar openings and the independent proposal
and blinder tapes feeding the capped honest recovery model. -/

namespace LambeNext

open Finset
open LambeProbability

def scalarOpening (a b : ℕ) (ab : ℤ × ℤ) : ℤ := ab.1 * (a : ℤ) + ab.2 * (b : ℤ)

/-- The public gcd of the absolute values of the opened combinations.
The empty list represents exhaustion, yielding zero. -/
def openedGcd (a b : ℕ) : List (ℤ × ℤ) → ℕ
  | [] => 0
  | xy :: xs => (scalarOpening a b xy).natAbs.gcd (openedGcd a b xs)

theorem gcd_dvd_openedGcd (a b : ℕ) (xs : List (ℤ × ℤ)) :
    a.gcd b ∣ openedGcd a b xs := by
  induction xs with
  | nil => exact dvd_zero _
  | cons xy xs ih =>
    apply Nat.dvd_gcd _ ih
    apply Int.natCast_dvd_natCast.mp
    apply Int.dvd_natAbs.mpr
    unfold scalarOpening
    apply dvd_add
    · exact dvd_mul_of_dvd_right (Int.natCast_dvd_natCast.mpr (Nat.gcd_dvd_left a b)) _
    · exact dvd_mul_of_dvd_right (Int.natCast_dvd_natCast.mpr (Nat.gcd_dvd_right a b)) _

/-- Recovery's public divisibility tests and private gcd fallback give the
exact coprimality decision for any list of signed scalar openings. -/
theorem scalar_decision_from_openings (a b : ℕ) (xs : List (ℤ × ℤ))
    (cofactor : Option ℕ) (hodd : ¬ 2 ∣ a) :
    recoveryCoprime a b (openedGcd a b xs) cofactor ↔ Nat.Coprime a b :=
  recoveryCoprime_iff _ _ _ _ hodd (gcd_dvd_openedGcd a b xs)

section Tape

variable {A Y K : Type} [Fintype A] [Fintype Y] [Fintype K] [DecidableEq K]

def gateWeight (gate : Y → Bool) (wy : Y → ℚ) : ℚ :=
  ∑ y, if gate y then wy y else 0

def acceptedWeight (complete : A → Option K) (wx : A → ℚ) : ℚ :=
  ∑ a, if (complete a).isSome then wx a else 0

def tapeKeyMass (complete : A → Option K) (gate : Y → Bool)
    (wx : A → ℚ) (wy : Y → ℚ) (k : K) : ℚ :=
  ∑ a, ∑ y, if complete a = some k ∧ gate y then wx a * wy y else 0

omit [Fintype K] in
theorem tapeKeyMass_factor (complete : A → Option K) (gate : Y → Bool)
    (wx : A → ℚ) (wy : Y → ℚ) (k : K) :
    tapeKeyMass complete gate wx wy k =
      gateWeight gate wy * proposalKeyMass wx complete k := by
  unfold tapeKeyMass proposalKeyMass gateWeight
  rw [mul_sum]
  apply sum_congr rfl
  intro a _
  by_cases h : complete a = some k
  · simp only [h, true_and, sum_mul]
    apply sum_congr rfl
    intro y _
    cases gate y <;> simp [mul_comm]
  · simp [h]

def tapeParent (complete : A → Option K) (wx : A → ℚ) (k : K) : ℚ :=
  proposalKeyMass wx complete k / acceptedWeight complete wx

/-- Capped recovery using the fresh one-attempt mass computed from the
independent tapes at every live node. `e` and `b` are the early and late
failure masses of one start. -/
def tapeRecovery (complete : A → Option K) (gate : Y → Bool)
    (wx : A → ℚ) (wy : Y → ℚ) (e b : ℚ) : ℕ → ℕ → ℕ → K → ℚ
  | fuel + 1, early + 1, late + 1, k =>
    tapeKeyMass complete gate wx wy k +
      (e * tapeRecovery complete gate wx wy e b fuel early (late + 1) k +
       b * tapeRecovery complete gate wx wy e b fuel (early + 1) late k)
  | _, _, _, _ => 0

omit [Fintype K] in
theorem tapeRecovery_refines (complete : A → Option K) (gate : Y → Bool)
    (wx : A → ℚ) (wy : Y → ℚ) (e b : ℚ) (haccept : acceptedWeight complete wx ≠ 0)
    (fuel early late : ℕ) (k : K) :
    tapeRecovery complete gate wx wy e b fuel early late k =
      recoveryKeyMass (tapeParent complete wx) e b
        (gateWeight gate wy * acceptedWeight complete wx) fuel early late k := by
  have hone : tapeKeyMass complete gate wx wy k =
      (gateWeight gate wy * acceptedWeight complete wx) * tapeParent complete wx k :=
    (tapeKeyMass_factor complete gate wx wy k).trans
      (fresh_key_factor wx complete _ _ haccept k)
  induction fuel generalizing early late with
  | zero => rfl
  | succ fuel ih =>
    cases early <;> cases late <;> simp [tapeRecovery, recoveryKeyMass, hone, ih]

/-- The independent-tape recovery experiment, conditional on delivery,
has the proposal law conditioned on its partial canonical completion. -/
theorem tapeRecovery_exact (complete : A → Option K) (gate : Y → Bool)
    (wx : A → ℚ) (wy : Y → ℚ) (e b : ℚ) (he : 0 ≤ e) (hb : 0 ≤ b)
    (haccept : 0 < acceptedWeight complete wx) (hgate : 0 < gateWeight gate wy)
    (hs : gateWeight gate wy * acceptedWeight complete wx + (e + b) ≤ 1)
    (fuel early late : ℕ) (k : K) :
    tapeRecovery complete gate wx wy e b (fuel + 1) (early + 1) (late + 1) k /
      (∑ j, tapeRecovery complete gate wx wy e b (fuel + 1) (early + 1) (late + 1) j) =
      tapeParent complete wx k := by
  simp_rw [tapeRecovery_refines complete gate wx wy e b haccept.ne']
  have hnorm : ∑ j, tapeParent complete wx j = 1 := by
    unfold tapeParent
    rw [← sum_div, proposalKeyMass_sum]
    exact div_self haccept.ne'
  exact (recovery_key_law (tapeParent complete wx) e b _ hnorm he hb
    (mul_pos hgate haccept) hs fuel early late).2 k

end Tape
end LambeNext
