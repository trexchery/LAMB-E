import Mathlib.Analysis.Complex.Exponential
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity

/-! Real exponential estimates used by the Appendix AL interval computation.
These statements concern the real functions that the interval program
encloses. Correct outward rounding of the program is a separate obligation. -/

namespace LambeProbability

/-- The symmetric error allowance for the degree-20 Taylor polynomial
after scaling an input to the radial exponential routine. -/
theorem radial_exp_taylor {x : ℝ} (hx₀ : -640 ≤ x) (hx₁ : x ≤ 8) :
    |Real.exp (x / 1024) -
      ∑ i ∈ Finset.range 21, (x / 1024) ^ i / (i.factorial : ℝ)| <
      1 / 2 ^ (74 : ℕ) := by
  have hx : |x / 1024| ≤ (5 : ℝ) / 8 := by
    exact abs_le.mpr ⟨by linarith, by linarith⟩
  have hx' : |x / 1024| ≤ 1 := hx.trans (by norm_num)
  have h := Real.exp_bound (x := x / 1024) hx' (n := 21) (by norm_num)
  refine h.trans_lt ?_
  calc
    _ ≤ ((5 : ℝ) / 8) ^ 21 * (22 / ((21 : ℕ).factorial * 21 : ℝ)) := by
      apply mul_le_mul_of_nonneg_right (pow_le_pow_left₀ (abs_nonneg _) hx _)
      positivity
    _ < _ := by norm_num [Nat.factorial_succ]

/-- Ten exact squarings recover the real exponential of the original
input from that of the scaled input. -/
theorem radial_exp_scaling (x : ℝ) : Real.exp x = Real.exp (x / 1024) ^ (1024 : ℕ) := by
  rw [← Real.exp_nat_mul]
  congr 1
  push_cast
  ring

set_option exponentiation.threshold 1000 in
/-- The underflow enclosure used below the radial routine's lower cutoff. -/
theorem radial_exp_tail {x : ℝ} (hx : x ≤ -640) :
    0 ≤ Real.exp x ∧ Real.exp x ≤ 1 / 2 ^ (900 : ℕ) := by
  refine ⟨(Real.exp_pos _).le, ?_⟩
  have hBase : (2 : ℝ) ≤ Real.exp (32 / 45) :=
    (show (2 : ℝ) ≤ ∑ i ∈ Finset.range 4, (32 / 45 : ℝ) ^ i / (i.factorial : ℝ) by
      norm_num [Finset.sum_range_succ, Nat.factorial_succ]).trans
      (Real.sum_le_exp_of_nonneg (by norm_num) 4)
  have hPower : (2 : ℝ) ^ 900 ≤ Real.exp 640 := by
    rw [show (640 : ℝ) = (900 : ℕ) * (32 / 45 : ℝ) by norm_num, Real.exp_nat_mul]
    exact pow_le_pow_left₀ (by norm_num) hBase _
  calc
    Real.exp x ≤ Real.exp (-640) := Real.exp_le_exp_of_le hx
    _ = (Real.exp 640)⁻¹ := Real.exp_neg _
    _ ≤ ((2 : ℝ) ^ 900)⁻¹ := inv_anti₀ (by positivity) hPower
    _ = _ := by rw [one_div]

/-- The exponential endpoint used by the upper transfer in Appendix AG. -/
theorem range_transfer_exp : Real.exp (8 / 100) < (1083287068 : ℝ) / 10 ^ (9 : ℕ) := by
  calc
    Real.exp (8 / 100) ≤
        (∑ i ∈ Finset.range 8, (8 / 100 : ℝ) ^ i / (i.factorial : ℝ)) +
        (8 / 100 : ℝ) ^ 8 * (8 + 1) / ((8 : ℕ).factorial * 8 : ℝ) :=
      Real.exp_bound' (by norm_num) (by norm_num) (n := 8) (by norm_num)
    _ < _ := by norm_num [Finset.sum_range_succ, Nat.factorial_succ]

end LambeProbability
