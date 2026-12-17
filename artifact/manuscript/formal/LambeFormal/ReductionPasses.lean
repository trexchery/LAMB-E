import LambeFormal.ExactCorrection
import Mathlib.Tactic.GCongr

/-! The three approximate reductions before the one-boundary correction in §6. -/

namespace LambeFormal

noncomputable section

set_option maxRecDepth 2048
set_option maxHeartbeats 30000
set_option Elab.async false

def roundingResidual (x : RationalRing) : RationalRing := rationalize (roundingOffset x) - x

theorem roundingResidual_coeff (x : RationalRing) (i : Fin 512) :
    |rationalCoeffs (roundingResidual x) i| ≤ (1 : ℚ) / 2 := by
  simp only [roundingResidual, map_sub, Pi.sub_apply, rationalCoeffs_rationalize, roundingOffset,
    LinearEquiv.apply_symm_apply, rnd]
  have h := Int.floor_eq_iff.mp
    (rfl : ⌊rationalCoeffs x i + 1 / 2⌋ = rnd (rationalCoeffs x i))
  exact abs_le.mpr ⟨by linarith [h.2], by linarith [h.1]⟩

theorem evaluate_bound_of_coeffs {A : Type*} [CommRing A] [Nontrivial A]
    {z : ℂ} (hz : z ^ 512 = -1) (f : A →+* ℂ) (a : Negacyclic A 512) (M : ℝ)
    (h : ∀ i, ‖f (Negacyclic.coefficients (by decide) a i)‖ ≤ M) :
    ‖Negacyclic.evaluate f z hz a‖ ≤ 512 * M := by
  refine (eval_norm_le_coeff_norm_sum hz f a).trans ?_
  have hconst : (∑ _ : Fin 512, M) = 512 * M := by simp [nsmul_eq_mul]
  rw [← hconst]
  exact Finset.sum_le_sum fun i _ => h i

theorem rationalEval_bound_of_coeffs {z : ℂ} (hz : z ^ 512 = -1) (a : RationalRing) (M : ℚ)
    (h : ∀ i, |rationalCoeffs a i| ≤ M) : ‖rationalEval hz a‖ ≤ 512 * (M : ℝ) := by
  apply evaluate_bound_of_coeffs hz (Rat.castHom ℂ) a (M : ℝ)
  intro i
  rw [Rat.coe_castHom, Complex.norm_ratCast, ← Rat.cast_abs, Rat.cast_le]
  exact h i

theorem roundingResidual_eval_le {z : ℂ} (hz : z ^ 512 = -1) (x : RationalRing) :
    ‖rationalEval hz (roundingResidual x)‖ ≤ 256 := by
  have h := rationalEval_bound_of_coeffs hz (roundingResidual x) (1 / 2) (roundingResidual_coeff x)
  rw [Rat.cast_div, Rat.cast_one, Rat.cast_ofNat,
    show (512 : ℝ) * (1 / 2) = 256 by norm_num] at h
  exact h

def coarseScale : ℚ := 2 ^ 64

def coarseFloor (U : IntegralRing) : IntegralRing :=
  floorCoeffs (coarseScale⁻¹ • rationalize U)

def discardedLow (U : IntegralRing) : RationalRing :=
  coarseScale • floorRemainder (coarseScale⁻¹ • rationalize U)

theorem discardedLow_add_high (U : IntegralRing) :
    discardedLow U + coarseScale • rationalize (coarseFloor U) = rationalize U := by
  have h : coarseScale ≠ 0 := by unfold coarseScale; positivity
  rw [discardedLow, floorRemainder, smul_sub, smul_smul, mul_inv_cancel₀ h, one_smul]
  exact sub_add_cancel _ _

theorem discardedLow_eval_le {z : ℂ} (hz : z ^ 512 = -1) (U : IntegralRing) :
    ‖rationalEval hz (discardedLow U)‖ ≤ 512 * (2 : ℝ)^64 := by
  unfold discardedLow
  rw [Algebra.smul_def, map_mul, RingHom.map_rat_algebraMap, norm_mul]
  have hscale : ‖algebraMap ℚ ℂ coarseScale‖ = (2 : ℝ)^64 := by
    unfold coarseScale
    rw [map_pow, map_ofNat, norm_pow]
    norm_num
  rw [hscale, mul_comm (512 : ℝ)]
  exact mul_le_mul_of_nonneg_left (floorRemainder_eval_bound hz _) (by positivity)

/-- The first offset uses the coefficientwise floor of `U / 2^64` and divides the
following product by `2^(187 - 64)` before nearest rounding. -/
def firstApproximateCenter (E f g F G : IntegralRing) : RationalRing :=
  coarseScale • (fixedScale⁻¹ • rationalize (E * coarseFloor (projectionNumerator f g F G)))

theorem firstApproximateCenter_scale (E f g F G : IntegralRing) :
    firstApproximateCenter E f g F G =
      ((2 : ℚ)^123)⁻¹ • rationalize (E * coarseFloor (projectionNumerator f g F G)) := by
  have he : coarseScale * fixedScale⁻¹ = ((2 : ℚ)^123)⁻¹ := by
    norm_num [coarseScale, fixedScale]
  rw [firstApproximateCenter, smul_smul, he]

def subtractOffset (f g : IntegralRing) (FG : IntegralRing × IntegralRing) (k : IntegralRing) :
    IntegralRing × IntegralRing := (FG.1 - k * f, FG.2 - k * g)

def firstReduction (E f g : IntegralRing) (FG : IntegralRing × IntegralRing) :
    IntegralRing × IntegralRing :=
  subtractOffset f g FG (roundingOffset (firstApproximateCenter E f g FG.1 FG.2))

def ordinaryReduction (E f g : IntegralRing) (FG : IntegralRing × IntegralRing) :
    IntegralRing × IntegralRing :=
  subtractOffset f g FG (roundingOffset (approximateCenter E f g FG.1 FG.2))

def threeReductions (f g : IntegralRing) (FG : IntegralRing × IntegralRing) :
    IntegralRing × IntegralRing :=
  let E := newtonReciprocal (gram f g) 27
  ordinaryReduction E f g (ordinaryReduction E f g (firstReduction E f g FG))

private theorem mul_div_rearrange {K : Type*} [Field K] (s a b d : K) :
    s * (a * b / d) = a * (s * b) / d := by
  simp only [div_eq_mul_inv]
  ac_rfl

private theorem firstApproximateCenter_eq {f g : IntegralRing} (hcop : IsCoprime f g)
    (E F G : IntegralRing) :
    firstApproximateCenter E f g F G =
      (1 - newtonResidual (gram f g) E) *
        (center f g F G -
          discardedLow (projectionNumerator f g F G) / rationalize (gram f g)) := by
  let U := projectionNumerator f g F G
  have hU : algebraMap ℚ RationalRing coarseScale * rationalize (coarseFloor U) =
      rationalize U - discardedLow U := by
    rw [← Algebra.smul_def, eq_sub_iff_add_eq]
    exact (add_comm _ _).trans (discardedLow_add_high U)
  rw [firstApproximateCenter, div_scale, Algebra.smul_def, map_mul]
  calc
    _ = rationalize E * (algebraMap ℚ RationalRing coarseScale *
          rationalize (coarseFloor U)) / scaleInRing :=
      mul_div_rearrange _ _ _ _
    _ = _ := by
      rw [hU]
      unfold center newtonResidual
      field_simp [rationalize_gram_ne_zero hcop, scaleInRing_ne_zero]
      dsimp [U]
      ring

theorem firstReduction_center {f g : IntegralRing} (hcop : IsCoprime f g)
    (E : IntegralRing) (FG : IntegralRing × IntegralRing) :
    let c := center f g FG.1 FG.2
    let e := newtonResidual (gram f g) E
    let l := discardedLow (projectionNumerator f g FG.1 FG.2)
    let FG' := firstReduction E f g FG
    center f g FG'.1 FG'.2 = e * c + (1 - e) * l / rationalize (gram f g) -
      roundingResidual (firstApproximateCenter E f g FG.1 FG.2) := by
  dsimp only [firstReduction, subtractOffset]
  rw [center_sub_offset hcop, roundingResidual, firstApproximateCenter_eq hcop]
  ring

theorem ordinaryReduction_center {f g : IntegralRing} (hcop : IsCoprime f g)
    (E : IntegralRing) (FG : IntegralRing × IntegralRing) :
    let FG' := ordinaryReduction E f g FG
    center f g FG'.1 FG'.2 =
      newtonResidual (gram f g) E * center f g FG.1 FG.2 -
        roundingResidual (approximateCenter E f g FG.1 FG.2) := by
  dsimp only [ordinaryReduction, subtractOffset]
  rw [center_sub_offset hcop, roundingResidual]
  have h := approximationError_eq_residual hcop E FG.1 FG.2
  unfold approximationError at h
  linear_combination -h

theorem threeReductions_keeps_ntru {f g : IntegralRing} (FG : IntegralRing × IntegralRing)
    (h : f * FG.2 - g * FG.1 = (12289 : IntegralRing)) :
    let FG' := threeReductions f g FG
    f * FG'.2 - g * FG'.1 = (12289 : IntegralRing) := by
  unfold threeReductions ordinaryReduction firstReduction subtractOffset
  exact Wings.reduce_keeps_ntru _ _ _ _ _ _ (Wings.reduce_keeps_ntru _ _ _ _ _ _
    (Wings.reduce_keeps_ntru _ _ _ _ _ _ h))

private abbrev reductionError : ℝ := ((2 : ℝ)⁻¹)^154

theorem manuscript_reciprocal_eval_bound {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g) (i : Fin 512) :
    ‖rationalEval (negacyclicRoot_pow512 i)
      (newtonResidual (gram f g) (newtonReciprocal (gram f g) 27))‖ ≤ ((2 : ℝ)⁻¹)^154 := by
  obtain ⟨hl, hu⟩ := gram_interval_of_predicates hcop hshort hortho i
  exact newton_reciprocal_error (negacyclicRoot_pow512 i) f g hl.le
    (hu.le.trans (by norm_num))

private theorem firstReduction_eval_lt {f g : IntegralRing} (hcop : IsCoprime f g)
    (E : IntegralRing) (FG : IntegralRing × IntegralRing) {z : ℂ} (hz : z ^ 512 = -1)
    (hGram : (351 : ℝ) / 10 ≤ gramValue hz f g)
    (hE : ‖rationalEval hz (newtonResidual (gram f g) E)‖ ≤ reductionError)
    (h0 : ‖rationalEval hz (center f g FG.1 FG.2)‖ ≤ (2 : ℝ)^170) :
    let FG' := firstReduction E f g FG
    ‖rationalEval hz (center f g FG'.1 FG'.2)‖ < (2 : ℝ)^69 := by
  dsimp only
  rw [firstReduction_center hcop, map_sub, map_add, map_mul, map_div₀, map_mul, map_sub,
    map_one, rationalEval_rationalize, integralEval_gram]
  let e := rationalEval hz (newtonResidual (gram f g) E)
  let c := rationalEval hz (center f g FG.1 FG.2)
  let l := rationalEval hz (discardedLow (projectionNumerator f g FG.1 FG.2))
  let D := gramValue hz f g
  let r := rationalEval hz (roundingResidual (firstApproximateCenter E f g FG.1 FG.2))
  change ‖e * c + (1 - e) * l / (D : ℂ) - r‖ < _
  have hOne : ‖1 - e‖ ≤ 1 + reductionError :=
    (norm_sub_le _ _).trans (by rw [norm_one]; exact add_le_add le_rfl hE)
  have hTerm : ‖(1 - e) * l / (D : ℂ)‖ ≤
      (1 + reductionError) * (512 * (2 : ℝ)^64) / (351 / 10) := by
    rw [norm_div, norm_mul, Complex.norm_of_nonneg (by linarith only [hGram])]
    apply div_le_div₀ (by positivity) _ (by norm_num) hGram
    exact mul_le_mul hOne (discardedLow_eval_le hz _) (norm_nonneg _) (by positivity)
  calc
    _ ≤ ‖e * c‖ + ‖(1 - e) * l / (D : ℂ)‖ + ‖r‖ :=
      (norm_sub_le _ _).trans (add_le_add (norm_add_le _ _) le_rfl)
    _ ≤ reductionError * (2 : ℝ)^170 +
        (1 + reductionError) * (512 * (2 : ℝ)^64) / (351 / 10) + 256 := by
      rw [norm_mul]
      exact add_le_add (add_le_add (mul_le_mul hE h0 (norm_nonneg _) (by positivity)) hTerm)
        (roundingResidual_eval_le hz _)
    _ < _ := by norm_num [reductionError]

private theorem ordinaryReduction_eval_le {f g : IntegralRing} (hcop : IsCoprime f g)
    (E : IntegralRing) (FG : IntegralRing × IntegralRing) {z : ℂ} (hz : z ^ 512 = -1) {M : ℝ}
    (hE : ‖rationalEval hz (newtonResidual (gram f g) E)‖ ≤ reductionError)
    (hc : ‖rationalEval hz (center f g FG.1 FG.2)‖ ≤ M) :
    let FG' := ordinaryReduction E f g FG
    ‖rationalEval hz (center f g FG'.1 FG'.2)‖ ≤ reductionError * M + 256 := by
  dsimp only
  rw [ordinaryReduction_center hcop, map_sub, map_mul]
  refine (norm_sub_le _ _).trans (add_le_add ?_ (roundingResidual_eval_le hz _))
  rw [norm_mul]
  exact mul_le_mul hE hc (norm_nonneg _) (by positivity)

/-- Invert the final residual product spectrally and use the coefficientwise
rounding bound for the last pass. -/
theorem threeReductions_bound {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g)
    (FG : IntegralRing × IntegralRing)
    (h0 : ∀ i : Fin 512, ‖rationalEval (negacyclicRoot_pow512 i)
      (center f g FG.1 FG.2)‖ ≤ (2 : ℝ)^170) (i : Fin 512) :
    let FG' := threeReductions f g FG
    |rationalCoeffs (center f g FG'.1 FG'.2) i| ≤ (1 : ℚ)/2 + 257 * ((2 : ℚ)⁻¹)^154 := by
  let E := newtonReciprocal (gram f g) 27
  let FG₁ := firstReduction E f g FG
  let FG₂ := ordinaryReduction E f g FG₁
  have hE := manuscript_reciprocal_eval_bound hcop hshort hortho
  have h1 (j : Fin 512) : ‖rationalEval (negacyclicRoot_pow512 j) (center f g FG₁.1 FG₁.2)‖ <
      (2 : ℝ)^69 := by
    have hl : 70 < gramValue (negacyclicRoot_pow512 j) f g :=
      (gram_interval_of_predicates hcop hshort hortho j).1
    exact firstReduction_eval_lt hcop E FG _ ((by norm_num : (351 : ℝ) / 10 ≤ 70).trans hl.le)
      (hE j) (h0 j)
  have h2 (j : Fin 512) : ‖rationalEval (negacyclicRoot_pow512 j) (center f g FG₂.1 FG₂.2)‖ <
      257 := by
    apply (ordinaryReduction_eval_le hcop E FG₁ _ (hE j) (h1 j).le).trans_lt
    norm_num [reductionError]
  let w := newtonResidual (gram f g) E * center f g FG₂.1 FG₂.2
  have hw (j : Fin 512) : ‖rationalEval (negacyclicRoot_pow512 j) w‖ ≤ reductionError * 257 := by
    rw [show w = newtonResidual (gram f g) E * center f g FG₂.1 FG₂.2 from rfl, map_mul, norm_mul]
    exact mul_le_mul (hE j) (h2 j).le (norm_nonneg _) (by positivity)
  have hwc := coefficient_norm_le_of_eval_bound (Rat.castHom ℂ) w hw i
  have hq : |rationalCoeffs w i| ≤ 257 * ((2 : ℚ)⁻¹)^154 := by
    apply (Rat.cast_le (K := ℝ)).mp
    simpa only [Rat.coe_castHom, Complex.norm_ratCast, ← Rat.cast_abs, Rat.cast_mul, Rat.cast_pow,
      Rat.cast_inv, Rat.cast_ofNat, mul_comm] using hwc
  change |rationalCoeffs (center f g (ordinaryReduction E f g FG₂).1
    (ordinaryReduction E f g FG₂).2) i| ≤ _
  rw [ordinaryReduction_center hcop, map_sub, Pi.sub_apply]
  exact (abs_sub _ _).trans ((add_le_add hq (roundingResidual_coeff _ i)).trans_eq (add_comm _ _))

theorem threeReductions_input_bound {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g)
    (FG : IntegralRing × IntegralRing)
    (h0 : ∀ i : Fin 512, ‖rationalEval (negacyclicRoot_pow512 i)
      (center f g FG.1 FG.2)‖ ≤ (2 : ℝ)^170) (i : Fin 512) :
    let FG' := threeReductions f g FG
    |rationalCoeffs (center f g FG'.1 FG'.2) i| < (3 : ℚ)/2 :=
  (threeReductions_bound hcop hshort hortho FG h0 i).trans_lt (by norm_num)

end

end LambeFormal
