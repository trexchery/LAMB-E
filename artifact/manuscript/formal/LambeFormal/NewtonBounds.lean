import LambeFormal.FixedPoint
import LambeFormal.GramBounds

/-! The 27-step dyadic majorant in “Descent and the reciprocal”. -/

namespace LambeFormal

noncomputable section

set_option maxRecDepth 4096
set_option maxHeartbeats 1000000

private def dyadicDenom : ℕ := 2 ^ 256

private def gramSumLimit : ℝ := 256 * 16822

private def scaledError : ℕ := 512 * (256 * 16822) * 2 ^ 69

private def envelopeNumerator : ℕ → ℕ
  | 0 => dyadicDenom - 70 * 2 ^ 233
  | j + 1 => (envelopeNumerator j ^ 2 + dyadicDenom - 1) / dyadicDenom + scaledError

private def envelope (j : ℕ) : ℝ := (envelopeNumerator j : ℝ) / (dyadicDenom : ℝ)

private theorem envelope_initial : envelope 0 = 1 - 70 / (2 : ℝ) ^ 23 := by
  have hn : (70 : ℕ) * 2 ^ 233 ≤ dyadicDenom := by
    calc
      _ ≤ (2 : ℕ) ^ 23 * 2 ^ 233 :=
        Nat.mul_le_mul_right _ (by decide : (70 : ℕ) ≤ 2 ^ 23)
      _ = _ := by rw [← pow_add, dyadicDenom]
  have hD : (dyadicDenom : ℝ) = (2 : ℝ) ^ 23 * 2 ^ 233 := by
    rw [dyadicDenom, Nat.cast_pow, Nat.cast_ofNat, ← pow_add]
  have hD0 : (dyadicDenom : ℝ) ≠ 0 := by rw [hD]; positivity
  change ((dyadicDenom - (70 * 2 ^ 233) : ℕ) : ℝ) / (dyadicDenom : ℝ) = _
  rw [Nat.cast_sub hn, sub_div, div_self hD0, hD]
  simp only [Nat.cast_mul, Nat.cast_pow, Nat.cast_ofNat]
  field_simp

private theorem ceil_mul_le (a b : ℕ) (hb : 0 < b) :
    a ≤ b * ((a + b - 1) / b) := by
  have hdiv := Nat.div_add_mod (a + b - 1) b
  have hmod := Nat.mod_lt (a + b - 1) hb
  omega

private theorem scaled_step_le (a b t : ℕ) (hb : 0 < b) :
    ((a : ℝ) / (b : ℝ)) ^ 2 + (t : ℝ) / (b : ℝ) ≤
      ((((a ^ 2 + b - 1) / b + t : ℕ) : ℝ)) / (b : ℝ) := by
  let m := (a ^ 2 + b - 1) / b
  have hQ : 0 < (b : ℝ) := Nat.cast_pos.mpr hb
  have hceil : (a : ℝ) ^ 2 ≤ (b : ℝ) * (m : ℝ) := by
    have hn : ((a ^ 2 : ℕ) : ℝ) ≤ ((b * m : ℕ) : ℝ) :=
      Nat.cast_le.mpr (ceil_mul_le (a ^ 2) b hb)
    simpa only [Nat.cast_pow, Nat.cast_mul] using hn
  have hsq : ((a : ℝ) / (b : ℝ)) ^ 2 ≤ (m : ℝ) / (b : ℝ) := by
    rw [div_pow, div_le_div_iff₀ (pow_pos hQ 2) hQ]
    calc
      _ ≤ ((b : ℝ) * (m : ℝ)) * (b : ℝ) := mul_le_mul_of_nonneg_right hceil hQ.le
      _ = _ := by ring
  rw [Nat.cast_add, add_div]
  exact add_le_add hsq le_rfl

private theorem envelope_step (j : ℕ) :
    envelope j ^ 2 + 512 * gramSumLimit / (2 : ℝ) ^ 187 ≤ envelope (j + 1) := by
  have herror : 512 * gramSumLimit / (2 : ℝ) ^ 187 =
      (scaledError : ℝ) / (dyadicDenom : ℝ) := by
    have hD : (dyadicDenom : ℝ) = (2 : ℝ) ^ 187 * 2 ^ 69 := by
      rw [dyadicDenom, Nat.cast_pow, Nat.cast_ofNat, ← pow_add]
    simp only [gramSumLimit, scaledError, hD, Nat.cast_mul, Nat.cast_pow, Nat.cast_ofNat]
    rw [mul_div_mul_right _ _ (by positivity : (2 : ℝ) ^ 69 ≠ 0)]
  rw [herror]
  exact scaled_step_le (envelopeNumerator j) dyadicDenom scaledError (by decide)

private theorem envelope_final : envelope 27 ≤ ((2 : ℝ)⁻¹) ^ 154 := by
  have hN : envelopeNumerator 27 ≤ (2 : ℕ) ^ 102 := by decide
  have h : (envelopeNumerator 27 : ℝ) ≤ (2 : ℝ) ^ (102 : ℕ) := by exact_mod_cast hN
  calc
    _ ≤ (2 : ℝ) ^ (102 : ℕ) / (dyadicDenom : ℝ) :=
      div_le_div_of_nonneg_right h (by unfold dyadicDenom; positivity)
    _ = _ := by norm_num [dyadicDenom]

private theorem newton_initial_bound {z : ℂ} (hz : z ^ 512 = -1) (f g : IntegralRing)
    (hlo : 70 ≤ gramValue hz f g) (hhi : gramValue hz f g ≤ gramSumLimit) :
    ‖rationalEval hz (newtonResidual (gram f g) (newtonReciprocal (gram f g) 0))‖ ≤ envelope 0 := by
  have hcancel :
      integralEval hz (gram f g) * (2 : ℂ) ^ 164 / (2 : ℂ) ^ 187 =
        integralEval hz (gram f g) / (2 : ℂ) ^ 23 := by
    rw [show (187 : ℕ) = 164 + 23 by decide, pow_add]
    field_simp
  have hnonneg : (0 : ℝ) ≤ 1 - gramValue hz f g / (2 : ℝ) ^ 23 := by
    have h : gramValue hz f g ≤ (2 : ℝ) ^ (23 : ℕ) :=
      hhi.trans (by norm_num [gramSumLimit])
    exact sub_nonneg.mpr ((div_le_one₀ (by positivity)).mpr h)
  simp only [newtonReciprocal, newtonResidual, scaleInRing_eq, map_sub, map_one, map_div₀,
    map_mul, map_pow, map_ofNat, rationalEval_rationalize]
  rw [hcancel, integralEval_gram, ← Complex.ofReal_ofNat, ← Complex.ofReal_pow,
    ← Complex.ofReal_div, ← Complex.ofReal_one, ← Complex.ofReal_sub,
    Complex.norm_of_nonneg hnonneg, envelope_initial]
  exact sub_le_sub_left (div_le_div_of_nonneg_right hlo (by positivity)) _

/-- The spectral residual claimed for the exact 27-step integer recurrence. The Gram
interval is the input of the recurrence analysis in the manuscript. -/
theorem newton_reciprocal_error {z : ℂ} (hz : z ^ 512 = -1) (f g : IntegralRing)
    (hlo : 70 ≤ gramValue hz f g) (hhi : gramValue hz f g ≤ 256 * 16822) :
    ‖rationalEval hz (newtonResidual (gram f g) (newtonReciprocal (gram f g) 27))‖ ≤
      ((2 : ℝ)⁻¹) ^ 154 := by
  have hD : ‖integralEval hz (gram f g)‖ ≤ gramSumLimit := by
    rw [integralEval_gram, Complex.norm_of_nonneg (by linarith only [hlo])]
    exact hhi
  have h : ∀ j, ‖rationalEval hz
      (newtonResidual (gram f g) (newtonReciprocal (gram f g) j))‖ ≤ envelope j := by
    intro j
    induction j with
    | zero => exact newton_initial_bound hz f g hlo hhi
    | succ j ih =>
      exact (newton_step_eval_bound hz _ _ hD ih).trans (envelope_step j)
  exact (h 27).trans envelope_final

end

end LambeFormal
