import LambeFormal.CarryFusion
import Mathlib.Algebra.BigOperators.Group.Finset.Basic
import Mathlib.Tactic.LinearCombination

/-! Signed carry propagation before the two fused top positions in Theorem 2. -/

namespace LambeFormal

def radixValue (B : ℤ) (v : ℕ → ℤ) (n : ℕ) : ℤ :=
  ∑ i ∈ Finset.range n, v i * B ^ i

def carryInto (B : ℤ) (v : ℕ → ℤ) : ℕ → ℤ
  | 0 => 0
  | i + 1 => (v i + carryInto B v i) / B

def carriedDigit (B : ℤ) (v : ℕ → ℤ) (i : ℕ) : ℤ :=
  (v i + carryInto B v i) % B

theorem radixValue_succ (B : ℤ) (v : ℕ → ℤ) (n : ℕ) :
    radixValue B v (n + 1) = radixValue B v n + v n * B ^ n := by
  exact Finset.sum_range_succ _ _

theorem carries_preserve_value (B : ℤ) (v : ℕ → ℤ) (n : ℕ) :
    radixValue B v n = B ^ n * carryInto B v n + radixValue B (carriedDigit B v) n := by
  induction n with
  | zero => simp [radixValue, carryInto]
  | succ n ih =>
    have h := Int.emod_add_mul_ediv (v n + carryInto B v n) B
    rw [radixValue_succ B v, ih, radixValue_succ, carryInto, carriedDigit, pow_succ]
    linear_combination -(B ^ n) * h

theorem carried_prefix_bounds {B : ℤ} (hB : 0 < B) (v : ℕ → ℤ) (n : ℕ) :
    0 ≤ radixValue B (carriedDigit B v) n ∧ radixValue B (carriedDigit B v) n < B ^ n := by
  induction n with
  | zero => simp [radixValue]
  | succ n ih =>
    have hd₀ : 0 ≤ carriedDigit B v n := Int.emod_nonneg _ hB.ne'
    have hd₁ : carriedDigit B v n < B := Int.emod_lt_of_pos _ hB
    have hp : 0 ≤ B ^ n := pow_nonneg hB.le _
    rw [radixValue_succ]
    refine ⟨add_nonneg ih.1 (mul_nonneg hd₀ hp), ?_⟩
    calc
      _ < B ^ n + carriedDigit B v n * B ^ n := add_lt_add_left ih.2 _
      _ = (carriedDigit B v n + 1) * B ^ n := by ring
      _ ≤ B * B ^ n := mul_le_mul_of_nonneg_right (by omega) hp
      _ = _ := (pow_succ' B n).symm

/-- After `n` signed floor-division carries, the remaining two positions give the
high quotient of the original value. In the manuscript `n=27` and `B=2^128`. -/
theorem fused_top_digit {B : ℤ} (hB : 0 < B) (v : ℕ → ℤ) (n : ℕ) :
    radixValue B v (n + 2) / B ^ n = v n + B * v (n + 1) + carryInto B v n := by
  have h := carried_prefix_bounds hB v n
  refine ((Int.ediv_emod_unique (pow_pos hB n)).mpr ⟨?_, h.1, h.2⟩).1
  rw [show n + 2 = n + 1 + 1 by omega, radixValue_succ B v, radixValue_succ B v,
    carries_preserve_value B v n, pow_succ]
  ring

theorem fused_top_digit_sign {B : ℤ} (hB : 0 < B) (v : ℕ → ℤ) (n : ℕ) :
    v n + B * v (n + 1) + carryInto B v n < 0 ↔ radixValue B v (n + 2) < 0 := by
  rw [← fused_top_digit hB v n]
  exact floor_div_neg_iff (pow_pos hB n)

end LambeFormal
