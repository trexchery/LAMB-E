import LambeTent
import LambeProbability.RadialExp
import Mathlib.Basic.Real.Basic

/-! The finite event partition in §2 and the two transfer bounds in
Appendix AG. The three-test and four-test estimates and the supported
Gaussian range measure are inputs from the analytic appendices. -/

namespace LambeProbability

open Finset

structure AcceptanceTests (Ω : Type*) where
  short : Ω → Prop
  orthogonal : Ω → Prop
  invertible : Ω → Prop
  coprime : Ω → Prop
  inRange : Ω → Prop

namespace AcceptanceTests

variable {Ω : Type*}

def early (T : AcceptanceTests Ω) (x : Ω) : Prop :=
  T.short x ∧ T.orthogonal x ∧ T.invertible x

def four (T : AcceptanceTests Ω) (x : Ω) : Prop := T.early x ∧ T.coprime x

def good (T : AcceptanceTests Ω) (x : Ω) : Prop := T.four x ∧ T.inRange x

def rangeFailure (T : AcceptanceTests Ω) (x : Ω) : Prop := T.four x ∧ ¬ T.inRange x

def coprimeFailure (T : AcceptanceTests Ω) (x : Ω) : Prop := T.early x ∧ ¬ T.coprime x

def lateBad (T : AcceptanceTests Ω) (x : Ω) : Prop := T.early x ∧ ¬ T.good x

variable [Fintype Ω]

noncomputable def mass (w : Ω → ℝ) (P : Ω → Prop) : ℝ := by
  classical
  exact ∑ x, if P x then w x else 0

/-- The fifth predicate removes exactly the range failures on the
four-test set. -/
theorem four_mass_partition (T : AcceptanceTests Ω) (w : Ω → ℝ) :
    mass w T.four = mass w T.good + mass w T.rangeFailure := by
  classical
  unfold mass
  rw [← sum_add_distrib]
  apply sum_congr rfl
  intro x _
  by_cases hFour : T.four x <;> by_cases hRange : T.inRange x <;>
    simp [good, rangeFailure, hFour, hRange]

/-- After the three early tests, the bad mass is the disjoint sum of two
events, failure of coprimality and subsequent failure of range. -/
theorem late_bad_partition (T : AcceptanceTests Ω) (w : Ω → ℝ) :
    mass w T.lateBad = mass w T.rangeFailure + mass w T.coprimeFailure := by
  classical
  unfold mass
  rw [← sum_add_distrib]
  apply sum_congr rfl
  intro x _
  by_cases hEarly : T.early x <;> by_cases hCoprime : T.coprime x <;>
    by_cases hRange : T.inRange x <;>
      simp [lateBad, rangeFailure, coprimeFailure, good, four, hEarly, hCoprime, hRange]

/-- The grant event partitions into good proposals and late-bad proposals. -/
theorem early_mass_partition (T : AcceptanceTests Ω) (w : Ω → ℝ) :
    mass w T.early = mass w T.good + mass w T.lateBad := by
  classical
  unfold mass
  rw [← sum_add_distrib]
  apply sum_congr rfl
  intro x _
  by_cases hEarly : T.early x
  · by_cases hGood : T.good x <;> simp [lateBad, hEarly, hGood]
  · have hGood : ¬ T.good x := fun h => hEarly h.1.1
    simp [lateBad, hEarly, hGood]

/-- Theorem 57's finite conclusion from the stated Gaussian-to-table
comparisons and four-test estimates. `D` is the unnormalised Gaussian mass of
supported four-test proposals failing canonical range, distinct from the
table-law range failure mass. -/
theorem finite_acceptance_transfer (T : AcceptanceTests Ω) (w : Ω → ℝ) (D : ℝ)
    (hw : ∀ x, 0 ≤ w x)
    (hFour : mass w T.four < 9912 / 10^5)
    (hDNonneg : 0 ≤ D)
    (hD : D < 20261 / 10^6)
    (hGood : 8675 / 10^5 - 1075 / 1000 * D - 957314 / 10^9 < mass w T.good)
    (hRange : mass w T.rangeFailure ≤ Real.exp (8 / 100) * D + (772378 + 367276) / 10^9)
    (hCoprime : mass w T.coprimeFailure ≤ 647 / 10^6) :
    (6401 / 10^5 < mass w T.good ∧ mass w T.good < 9912 / 10^5) ∧
      mass w T.rangeFailure < 23089 / 10^6 ∧ mass w T.lateBad < 23736 / 10^6 := by
  have hLate : mass w T.lateBad ≤ mass w T.rangeFailure + 647 / 10^6 := by
    rw [T.late_bad_partition]
    exact add_le_add le_rfl hCoprime
  have hRangeNumeric : mass w T.rangeFailure ≤
      1083287068 / 10^9 * D + (772378 + 367276) / 10^9 := by
    exact hRange.trans (add_le_add (mul_le_mul_of_nonneg_right range_transfer_exp.le hDNonneg)
      le_rfl)
  obtain ⟨hLower, _, hLoss, hBad⟩ := LambeTent.range_thresholds
    D (mass w T.good) (mass w T.rangeFailure) (mass w T.lateBad) hD hGood hRangeNumeric hLate
  have hLossNonneg : 0 ≤ mass w T.rangeFailure := by
    classical
    unfold mass
    apply sum_nonneg
    intro x _
    split
    · exact hw x
    · exact le_rfl
  have hUpper : mass w T.good < 9912 / 10^5 := by
    linarith only [hFour, T.four_mass_partition w, hLossNonneg]
  exact ⟨⟨hLower, hUpper⟩, hLoss, hBad⟩

end AcceptanceTests
end LambeProbability
