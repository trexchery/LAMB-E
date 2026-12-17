import Mathlib.Data.Rat.Floor
import Mathlib.Algebra.Order.Floor.BigOperators
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

/-!
Section 5. Use Hermite's identity from Mathlib, then count threshold
values at which two simultaneous roundings disagree. The second step is
a finite coupling argument. It permits differences larger than one.
-/

open Finset
namespace LambeFormal

theorem sum_floor_grid (v : ℚ) (T : ℕ) (_hT : 0 < T) :
    ∑ j ∈ range T, ⌊v + (j : ℚ) / (T : ℚ)⌋ = ⌊(T : ℚ) * v⌋ :=
  Int.sum_floor_add_div v T

section Ordered
variable {R : Type*} [Field R] [LinearOrder R] [IsStrictOrderedRing R] [FloorRing R]

def mismatch (v w : R) (T : ℕ) (j : ℕ) : ℤ :=
  if ⌊v + (j : R) / (T : R)⌋ = ⌊w + (j : R) / (T : R)⌋ then 0 else 1

theorem mismatch_count (v w : R) (T : ℕ) (hvw : v ≤ w) :
    ∑ j ∈ range T, mismatch v w T j ≤ ⌊(T : R) * w⌋ - ⌊(T : R) * v⌋ := by
  rw [← Int.sum_floor_add_div w T, ← Int.sum_floor_add_div v T, ← sum_sub_distrib]
  apply sum_le_sum
  intro j _
  have h := Int.floor_mono (add_le_add hvw (le_refl ((j : R) / (T : R))))
  unfold mismatch
  split <;> omega

theorem mismatch_ordered (v w : R) (T : ℕ) (hvw : v ≤ w) :
    ((∑ j ∈ range T, mismatch v w T j : ℤ) : R) < (T : R) * |v-w| + 1 := by
  have h : ((∑ j ∈ range T, mismatch v w T j : ℤ) : R) ≤
      (⌊(T : R) * w⌋ : R) - (⌊(T : R) * v⌋ : R) := by
    exact_mod_cast mismatch_count v w T hvw
  rw [abs_of_nonpos (sub_nonpos.mpr hvw)]
  linarith only [h, Int.floor_le ((T : R) * w), Int.lt_floor_add_one ((T : R) * v)]

theorem grid_disagreement (v w : R) (T : ℕ) (hT : 0 < T) :
    ((∑ j ∈ range T, mismatch v w T j : ℤ) : R) / (T : R) < |v-w| + 1 / (T : R) := by
  have ht : (0 : R) < T := by exact_mod_cast hT
  rw [div_lt_iff₀ ht, add_mul, div_mul_cancel₀ _ ht.ne', mul_comm]
  rcases le_total v w with h | h
  · exact mismatch_ordered v w T h
  · have he : mismatch v w T = mismatch w v T := by
      funext j
      simp only [mismatch, eq_comm]
    rw [he, abs_sub_comm]
    exact mismatch_ordered w v T h

end Ordered
end LambeFormal
