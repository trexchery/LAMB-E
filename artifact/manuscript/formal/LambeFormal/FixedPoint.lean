import LambeFormal.Spectrum
import LambeFormal.FusedCompletion
import Mathlib.Tactic.FieldSimp

/-! The integer reciprocal iteration and its error in the original negacyclic ring. -/

open Polynomial

set_option maxRecDepth 4096

namespace LambeFormal

noncomputable section

def rationalEval {z : ℂ} (hz : z ^ 512 = -1) : RationalRing →+* ℂ :=
  Negacyclic.evaluate (Rat.castHom ℂ) z hz

@[simp] theorem rationalEval_rationalize {z : ℂ} (hz : z ^ 512 = -1) (a : IntegralRing) :
    rationalEval hz (rationalize a) = integralEval hz a := by
  have h : (rationalEval hz).comp rationalize = integralEval hz := by
    apply AdjoinRoot.ringHom_ext
    · ext x
      simp [rationalEval, rationalize, Negacyclic.changeCoeffs, integralEval]
    · simp [rationalEval, rationalize, Negacyclic.changeCoeffs, integralEval]
  exact DFunLike.congr_fun h a

def floorCoeffs (x : RationalRing) : IntegralRing :=
  integralCoeffs.symm fun i => ⌊rationalCoeffs x i⌋

def floorRemainder (x : RationalRing) : RationalRing := x - rationalize (floorCoeffs x)

theorem floorRemainder_coeff (x : RationalRing) (i : Fin 512) :
    0 ≤ rationalCoeffs (floorRemainder x) i ∧ rationalCoeffs (floorRemainder x) i < 1 := by
  simp only [floorRemainder, map_sub, Pi.sub_apply, rationalCoeffs_rationalize, floorCoeffs,
    LinearEquiv.apply_symm_apply]
  exact ⟨by linarith [Int.floor_le (rationalCoeffs x i)],
    by linarith [Int.lt_floor_add_one (rationalCoeffs x i)]⟩

theorem floorRemainder_eval_bound {z : ℂ} (hz : z ^ 512 = -1) (x : RationalRing) :
    ‖rationalEval hz (floorRemainder x)‖ ≤ 512 := by
  apply (eval_norm_le_coeff_norm_sum hz (Rat.castHom ℂ) (floorRemainder x)).trans
  calc
    _ ≤ ∑ _ : Fin 512, (1 : ℝ) := by
      apply Finset.sum_le_sum
      intro i _
      have h := floorRemainder_coeff x i
      have hnonneg : (0 : ℝ) ≤ (rationalCoeffs (floorRemainder x) i : ℝ) := by exact_mod_cast h.1
      rw [Rat.coe_castHom, Complex.norm_ratCast, abs_of_nonneg hnonneg]
      exact_mod_cast h.2.le
    _ = 512 := by simp

def scaleInRing : RationalRing := algebraMap ℚ RationalRing fixedScale

theorem scaleInRing_eq : scaleInRing = (2 : RationalRing) ^ 187 := by
  simp [scaleInRing, fixedScale, map_pow]

theorem scaleInRing_ne_zero : scaleInRing ≠ 0 := by
  unfold scaleInRing
  exact (_root_.map_ne_zero (algebraMap ℚ RationalRing)).2 (by norm_num [fixedScale])

theorem div_scale (x : RationalRing) :
    fixedScale⁻¹ • x = x / scaleInRing := by
  rw [Algebra.smul_def, map_inv₀, scaleInRing, div_eq_mul_inv]
  exact mul_comm _ _

def newtonArgument (D E : IntegralRing) : RationalRing :=
  fixedScale⁻¹ • rationalize (E * ((2 : IntegralRing) ^ 187 - D * E))

def newtonStep (D E : IntegralRing) : IntegralRing :=
  E + floorCoeffs (newtonArgument D E)

def newtonReciprocal (D : IntegralRing) : ℕ → IntegralRing
  | 0 => (2 : IntegralRing) ^ 164
  | j + 1 => newtonStep D (newtonReciprocal D j)

def newtonResidual (D E : IntegralRing) : RationalRing :=
  1 - rationalize D * rationalize E / scaleInRing

theorem newton_step_error (D E : IntegralRing) :
    newtonResidual D (newtonStep D E) =
      newtonResidual D E ^ 2 + rationalize D * floorRemainder (newtonArgument D E) / scaleInRing := by
  unfold newtonResidual newtonStep floorRemainder newtonArgument
  simp only [map_add, div_scale, map_mul, map_sub, map_pow, map_ofNat]
  rw [← scaleInRing_eq]
  field_simp [scaleInRing_ne_zero]
  ring

theorem newton_step_eval_bound {z : ℂ} (hz : z ^ 512 = -1) (D E : IntegralRing)
    {d M : ℝ} (hd : ‖integralEval hz D‖ ≤ d) (hM : ‖rationalEval hz (newtonResidual D E)‖ ≤ M) :
    ‖rationalEval hz (newtonResidual D (newtonStep D E))‖ ≤
      M ^ 2 + 512 * d / (2 : ℝ) ^ 187 := by
  rw [newton_step_error, map_add, map_pow, map_div₀, map_mul, rationalEval_rationalize]
  apply (norm_add_le _ _).trans
  have hs : ‖rationalEval hz scaleInRing‖ = (2 : ℝ) ^ 187 := by
    rw [scaleInRing_eq, map_pow, map_ofNat, norm_pow]
    norm_num
  rw [norm_pow, norm_div, norm_mul, hs, mul_comm (512 : ℝ) d]
  apply add_le_add (pow_le_pow_left₀ (norm_nonneg _) hM 2)
  apply div_le_div_of_nonneg_right _ (by positivity)
  exact mul_le_mul hd (floorRemainder_eval_bound hz _) (norm_nonneg _)
    ((norm_nonneg _).trans hd)

theorem approximationError_eq_residual {f g : IntegralRing} (hcop : IsCoprime f g)
    (E F G : IntegralRing) :
    approximationError E f g F G = -newtonResidual (gram f g) E * center f g F G := by
  unfold approximationError approximateCenter newtonResidual center
  rw [div_scale, map_mul]
  field_simp [rationalize_gram_ne_zero hcop, scaleInRing_ne_zero]
  ring

theorem coefficient_error_of_spectral_residual {f g : IntegralRing} (hcop : IsCoprime f g)
    (E F G : IntegralRing)
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2)
    (hE : ∀ k : Fin 512, ‖rationalEval (negacyclicRoot_pow512 k)
      (newtonResidual (gram f g) E)‖ ≤ ((2 : ℝ)⁻¹) ^ 154) :
    ∀ i, |rationalCoeffs (approximationError E f g F G) i| <
      (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154 := by
  let L := ∑ i : Fin 512, ‖(Rat.castHom ℂ) (rationalCoeffs (center f g F G) i)‖
  have hsum : L < 768 := by
    dsimp only [L]
    simp only [Rat.coe_castHom, Complex.norm_ratCast, ← Rat.cast_abs, ← Rat.cast_sum]
    exact_mod_cast ellOne_lt_768 _ hc
  intro i
  have hspec (k : Fin 512) :
      ‖rationalEval (negacyclicRoot_pow512 k) (approximationError E f g F G)‖ ≤
        ((2 : ℝ)⁻¹) ^ 154 * L := by
    rw [approximationError_eq_residual hcop, map_mul, map_neg, norm_mul, norm_neg]
    apply mul_le_mul (hE k) _ (norm_nonneg _) (by positivity)
    exact eval_norm_le_coeff_norm_sum _ (Rat.castHom ℂ) (center f g F G)
  have h := coefficient_norm_le_of_eval_bound (Rat.castHom ℂ) (approximationError E f g F G) hspec i
  have h := h.trans_lt (mul_lt_mul_of_pos_left hsum (by positivity : 0 < ((2 : ℝ)⁻¹) ^ 154))
  simp only [Rat.coe_castHom, Complex.norm_ratCast, ← Rat.cast_abs] at h
  apply (Rat.cast_lt (K := ℝ)).mp
  simpa only [Rat.cast_mul, Rat.cast_pow, Rat.cast_inv, Rat.cast_ofNat, mul_comm] using h

end

end LambeFormal
