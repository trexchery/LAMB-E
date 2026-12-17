import LambeNext.Acceptance
import Mathlib.Data.Fintype.BigOperators

/-! Finite panel aggregation and the final numerical comparison in Appendix AN. -/

namespace LambeClosure

open Finset LambeProbability LambeNext

variable {ι : Type*} [Fintype ι]

structure RangePanelCertificate (x : ι → ℝ) where
  left : ι → ℚ
  right : ι → ℚ
  upper : ι → ℚ
  left_le : ∀ i, (left i : ℝ) ≤ x i
  right_le : ∀ i, x i ≤ (right i : ℝ)
  right_cap : ∀ i, right i ≤ 8
  upper_spec : ∀ i, (radialBounds (right i)).2 ≤ upper i

variable {x w : ι → ℝ}

theorem weighted_panel_upper (c : RangePanelCertificate x)
    (hw : ∀ i, 0 ≤ w i) :
    (∑ i, w i * Real.exp (x i)) ≤ ∑ i, w i * (c.upper i : ℝ) := by
  apply Finset.sum_le_sum
  intro i _
  have hi : ((radialBounds (c.right i)).2 : ℝ) ≤ c.upper i := by
    exact_mod_cast c.upper_spec i
  exact mul_le_mul_of_nonneg_left
    ((radialPanel_sound (c.left i) (c.right i) (x i)
      (c.left_le i) (c.right_le i) (c.right_cap i)).2.trans hi) (hw i)

/-- The manuscript's three upper charges imply the advertised threshold. -/
theorem appendixAN_charges (total nonconstant omitted zero : ℝ)
    (hcover : total ≤ nonconstant + omitted + zero)
    (hn : nonconstant ≤ 570033 / 10 ^ (9 : ℕ))
    (ho : omitted ≤ 1209492 / 10 ^ (9 : ℕ))
    (hz : zero ≤ 18481410 / 10 ^ (9 : ℕ)) :
    total < 20261 / 10 ^ (6 : ℕ) := by
  norm_num at hn ho hz ⊢
  linarith

end LambeClosure
