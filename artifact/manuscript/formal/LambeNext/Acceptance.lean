import LambeProbability.Acceptance
import Mathlib.Data.Rat.BigOperators

/-! Exact rational exponential enclosures for the Appendix AL endpoints,
and the complete five-predicate failure partition. -/

namespace LambeNext

open Finset
open LambeProbability
open LambeProbability.AcceptanceTests

/-- Evaluate the degree-20 Taylor polynomial on the scaled input using
exact rational arithmetic. -/
def radialTaylor (x : ℚ) : ℚ :=
  ∑ i ∈ Finset.range 21, (x / 1024) ^ i / (i.factorial : ℚ)

/-- The real bounds are obtained by clamping at zero and raising the
scaled bounds to power 1024. The tail branch is the Appendix AL cutoff. -/
def radialBounds (x : ℚ) : ℚ × ℚ :=
  if x < -640 then (0, 1 / 2 ^ (900 : ℕ)) else
    let p := radialTaylor x
    let e : ℚ := 1 / 2 ^ (74 : ℕ)
    (max 0 (p - e) ^ (1024 : ℕ), max 0 (p + e) ^ (1024 : ℕ))

set_option maxRecDepth 20000 in
theorem radialBounds_sound (x : ℚ) (hx : x ≤ 8) :
    ((radialBounds x).1 : ℝ) ≤ Real.exp (x : ℝ) ∧
      Real.exp (x : ℝ) ≤ ((radialBounds x).2 : ℝ) := by
  unfold radialBounds
  by_cases ht : x < -640
  · rw [ite_eq_left ht]
    have h := radial_exp_tail (x := (x : ℝ)) (by exact_mod_cast ht.le)
    push_cast
    exact h
  · rw [ite_eq_right ht]
    dsimp only
    let p : ℝ := (radialTaylor x : ℝ)
    let e : ℝ := 1 / 2 ^ (74 : ℕ)
    have hp : p = ∑ i ∈ Finset.range 21, ((x : ℝ) / 1024) ^ i / (i.factorial : ℝ) := by
      unfold p radialTaylor
      simp only [Rat.cast_sum, Rat.cast_div, Rat.cast_pow, Rat.cast_ofNat, Rat.cast_natCast]
    have hr := radial_exp_taylor (x := (x : ℝ))
      (by exact_mod_cast le_of_not_gt ht) (by exact_mod_cast hx)
    rw [← hp] at hr
    have hlo : max 0 (p - e) ≤ Real.exp ((x : ℝ) / 1024) := by
      apply max_le (Real.exp_pos _).le
      have h := (abs_lt.mp hr).1
      unfold e
      linarith only [h]
    have hhi : Real.exp ((x : ℝ) / 1024) ≤ max 0 (p + e) := by
      apply le_trans _ (le_max_right _ _)
      have h := (abs_lt.mp hr).2
      unfold e
      linarith only [h]
    push_cast [Rat.cast_max]
    change max 0 (p - e) ^ (1024 : ℕ) ≤ Real.exp (x : ℝ) ∧
      Real.exp (x : ℝ) ≤ max 0 (p + e) ^ (1024 : ℕ)
    rw [radial_exp_scaling]
    exact ⟨pow_le_pow_left₀ (le_max_left _ _) hlo _,
      pow_le_pow_left₀ (Real.exp_pos _).le hhi _⟩

/-- One certified point evaluation per endpoint encloses the exponential
over an entire rational panel, including negative exponents. -/
theorem radialPanel_sound (a b : ℚ) (x : ℝ) (ha : (a : ℝ) ≤ x) (hb : x ≤ (b : ℝ))
    (hcap : b ≤ 8) :
    ((radialBounds a).1 : ℝ) ≤ Real.exp x ∧
      Real.exp x ≤ ((radialBounds b).2 : ℝ) := by
  have hab : a ≤ b := by exact_mod_cast ha.trans hb
  exact ⟨(radialBounds_sound a (hab.trans hcap)).1.trans (Real.exp_le_exp_of_le ha),
    (Real.exp_le_exp_of_le hb).trans (radialBounds_sound b hcap).2⟩

variable {Ω : Type*} [Fintype Ω]

def earlyFailure (T : AcceptanceTests Ω) (x : Ω) : Prop :=
  ¬ T.early x

theorem complete_five_predicate_partition (T : AcceptanceTests Ω) (w : Ω → ℝ) :
    mass w (fun _ => True) =
      mass w T.good + mass w T.rangeFailure +
        mass w T.coprimeFailure + mass w (earlyFailure T) := by
  classical
  unfold mass earlyFailure
  rw [← sum_add_distrib, ← sum_add_distrib, ← sum_add_distrib]
  apply sum_congr rfl
  intro x _
  by_cases hEarly : T.early x
  · by_cases hCoprime : T.coprime x
    · by_cases hRange : T.inRange x <;>
        simp [AcceptanceTests.good, AcceptanceTests.rangeFailure,
          AcceptanceTests.coprimeFailure, AcceptanceTests.four, hEarly,
          hCoprime, hRange]
    · simp [AcceptanceTests.good, AcceptanceTests.rangeFailure,
        AcceptanceTests.coprimeFailure, AcceptanceTests.four, hEarly,
        hCoprime]
  · simp [AcceptanceTests.good, AcceptanceTests.rangeFailure,
      AcceptanceTests.coprimeFailure, AcceptanceTests.four, hEarly]

theorem complete_partition_of_probability
    (T : AcceptanceTests Ω) (w : Ω → ℝ)
    (hTotal : mass w (fun _ => True) = 1) :
    mass w T.good + mass w T.rangeFailure +
        mass w T.coprimeFailure + mass w (earlyFailure T) = 1 := by
  rw [← complete_five_predicate_partition T w]
  exact hTotal

end LambeNext
