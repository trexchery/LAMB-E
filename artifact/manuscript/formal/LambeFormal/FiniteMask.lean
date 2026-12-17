import LambeFormal.OpeningCompletion
import LambeFormal.LimbConvolution
import Mathlib.Algebra.Order.Chebyshev

/-! Deterministic kernel-coordinate bounds for the finite masks in §5. -/

namespace LambeFormal

noncomputable section

set_option maxRecDepth 4096

structure FiniteMaskInput where
  w₁ : IntegralRing
  w₂ : IntegralRing
  τ₁ : RationalRing
  τ₂ : RationalRing
  box₁ : ∀ i, -(2 : ℤ)^26 ≤ integralCoeffs w₁ i ∧ integralCoeffs w₁ i < (2 : ℤ)^26
  box₂ : ∀ i, -(2 : ℤ)^104 ≤ integralCoeffs w₂ i ∧ integralCoeffs w₂ i < (2 : ℤ)^104
  threshold₁ : ∀ i, 0 ≤ rationalCoeffs τ₁ i ∧ rationalCoeffs τ₁ i < 1
  threshold₂ : ∀ i, 0 ≤ rationalCoeffs τ₂ i ∧ rationalCoeffs τ₂ i < 1

private abbrev adj (a : IntegralRing) : IntegralRing := Negacyclic.adjoint (by decide) a

private def scaledProduct (E Y : IntegralRing) : RationalRing :=
  fixedScale⁻¹ • rationalize (E * Y)

def finiteMaskCoordinate (D E Y : IntegralRing) (τ : RationalRing) : IntegralRing :=
  let x₁ := floorCoeffs (scaledProduct E Y)
  x₁ + floorCoeffs (scaledProduct E (Y - D * x₁) + τ)

def finiteMask (f g : IntegralRing) (m : FiniteMaskInput) : IntegralRing × IntegralRing :=
  let E := newtonReciprocal (gram f g) 27
  (finiteMaskCoordinate (gram f g) E (adj f * m.w₁ - g * m.w₂) m.τ₁,
   finiteMaskCoordinate (gram f g) E (adj g * m.w₁ + f * m.w₂) m.τ₂)

private theorem scaledProduct_eq (D E Y : IntegralRing) (hD : rationalize D ≠ 0) :
    scaledProduct E Y = (1 - newtonResidual D E) * (rationalize Y / rationalize D) := by
  rw [scaledProduct, div_scale, map_mul, newtonResidual]
  field_simp [hD, scaleInRing_ne_zero]
  ring

private theorem finiteMaskCoordinate_error (D E Y : IntegralRing) (τ : RationalRing)
    (hD : rationalize D ≠ 0) :
    let M := rationalize Y / rationalize D
    let e := newtonResidual D E
    let x₁ := floorCoeffs (scaledProduct E Y)
    let t := scaledProduct E (Y - D * x₁) + τ
    rationalize (finiteMaskCoordinate D E Y τ) - M =
      τ - floorRemainder t - e * (M - rationalize x₁) := by
  dsimp only [finiteMaskCoordinate, floorRemainder]
  rw [map_add, scaledProduct_eq D E (Y - D * floorCoeffs (scaledProduct E Y)) hD,
    map_sub, map_mul, sub_div, mul_comm (rationalize D), mul_div_cancel_right₀ _ hD]
  ring

private theorem maskCoordinate_error_bound (D E Y : IntegralRing) (τ : RationalRing)
    (hD : rationalize D ≠ 0)
    (he : ∀ j : Fin 512, ‖rationalEval (negacyclicRoot_pow512 j) (newtonResidual D E)‖ ≤
      ((2 : ℝ)⁻¹)^154)
    (hM : ∀ j : Fin 512, ‖rationalEval (negacyclicRoot_pow512 j) (rationalize Y / rationalize D)‖ ≤
      (2 : ℝ)^125)
    (hτ : ∀ i, 0 ≤ rationalCoeffs τ i ∧ rationalCoeffs τ i < 1) (i : Fin 512) :
    |rationalCoeffs (rationalize (finiteMaskCoordinate D E Y τ) - rationalize Y / rationalize D) i|
        ≤ 1 + ((2 : ℚ)⁻¹)^20 := by
  let M := rationalize Y / rationalize D
  let e := newtonResidual D E
  let x₁ := floorCoeffs (scaledProduct E Y)
  let t := scaledProduct E (Y - D * x₁) + τ
  have hres : M - rationalize x₁ = e * M + floorRemainder (scaledProduct E Y) := by
    dsimp only [M, x₁, e, floorRemainder]
    rw [scaledProduct_eq D E Y hD]
    ring
  have hx (j : Fin 512) : ‖rationalEval (negacyclicRoot_pow512 j) (e * (M - rationalize x₁))‖
      ≤ ((2 : ℝ)⁻¹)^20 := by
    let ev := rationalEval (negacyclicRoot_pow512 j)
    have hl : ‖ev (M - rationalize x₁)‖ ≤ ((2 : ℝ)⁻¹)^154 * 2 ^ 125 + 512 := by
      rw [hres, map_add, map_mul]
      refine (norm_add_le _ _).trans (add_le_add ?_ (floorRemainder_eval_bound _ _))
      rw [norm_mul]
      exact mul_le_mul (he j) (hM j) (norm_nonneg _) (by positivity)
    calc
      _ = ‖ev e‖ * ‖ev (M - rationalize x₁)‖ := by change ‖ev _‖ = _; rw [map_mul, norm_mul]
      _ ≤ ((2 : ℝ)⁻¹)^154 * (((2 : ℝ)⁻¹)^154 * 2 ^ 125 + 512) :=
        mul_le_mul (he j) hl (norm_nonneg _) (by positivity)
      _ ≤ _ := by norm_num
  have hx' := coefficient_norm_le_of_eval_bound (Rat.castHom ℂ) _ hx i
  have hc : |rationalCoeffs (e * (M - rationalize x₁)) i| ≤ ((2 : ℚ)⁻¹)^20 := by
    apply (Rat.cast_le (K := ℝ)).mp
    simpa only [Rat.coe_castHom, Complex.norm_ratCast, ← Rat.cast_abs, Rat.cast_pow,
      Rat.cast_inv, Rat.cast_ofNat] using hx'
  have hround : |rationalCoeffs τ i - rationalCoeffs (floorRemainder t) i| ≤ 1 := by
    have h := floorRemainder_coeff t i
    exact abs_le.mpr ⟨by linarith [(hτ i).1, h.2], by linarith [(hτ i).2, h.1]⟩
  rw [finiteMaskCoordinate_error D E Y τ hD]
  simp only [map_sub, Pi.sub_apply]
  exact (abs_sub _ _).trans (add_le_add hround hc)

private theorem input_eval_bounds {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g) (i : Fin 512) :
    ‖integralEval (negacyclicRoot_pow512 i) f‖ ≤ (2 : ℝ)^11 ∧
      ‖integralEval (negacyclicRoot_pow512 i) g‖ ≤ (2 : ℝ)^11 := by
  have h := (gram_interval_of_predicates hcop hshort hortho i).2
  change ‖integralEval (negacyclicRoot_pow512 i) f‖^2 +
    ‖integralEval (negacyclicRoot_pow512 i) g‖^2 < (2 : ℝ)^21 at h
  constructor
  · nlinarith [sq_nonneg ‖integralEval (negacyclicRoot_pow512 i) g‖,
      norm_nonneg (integralEval (negacyclicRoot_pow512 i) f)]
  · nlinarith [sq_nonneg ‖integralEval (negacyclicRoot_pow512 i) f‖,
      norm_nonneg (integralEval (negacyclicRoot_pow512 i) g)]

private theorem box_eval_bound {z : ℂ} (hz : z ^ 512 = -1) (w : IntegralRing)
    (h : ∀ i, |integralCoeffs w i| ≤ (2 : ℤ)^104) : ‖integralEval hz w‖ ≤ (2 : ℝ)^113 := by
  rw [show (2 : ℝ)^113 = 512 * (2 : ℝ)^104 by norm_num]
  apply evaluate_bound_of_coeffs hz (Int.castRingHom ℂ) w
  intro i
  rw [Int.coe_castRingHom, Complex.norm_intCast, ← Int.cast_abs]
  simpa only [Int.cast_pow, Int.cast_ofNat] using (Int.cast_le (R := ℝ)).mpr (h i)

private theorem maskTarget_bound {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g)
    (m : FiniteMaskInput) (i : Fin 512) :
    let rz := rationalEval (negacyclicRoot_pow512 i)
    let D := rationalize (gram f g)
    ‖rz (rationalize (adj f * m.w₁ - g * m.w₂) / D)‖ ≤ (2 : ℝ)^125 ∧
      ‖rz (rationalize (adj g * m.w₁ + f * m.w₂) / D)‖ ≤ (2 : ℝ)^125 := by
  let z := negacyclicRoot_pow512 i
  let T : ℝ := (2 : ℝ)^11 * (2 : ℝ)^113
  obtain ⟨hf, hg⟩ := input_eval_bounds hcop hshort hortho i
  have h₁ : ‖integralEval z m.w₁‖ ≤ (2 : ℝ)^113 := by
    apply box_eval_bound z
    intro k
    exact (abs_le.mpr ⟨(m.box₁ k).1, (m.box₁ k).2.le⟩).trans (by decide)
  have h₂ : ‖integralEval z m.w₂‖ ≤ (2 : ℝ)^113 :=
    box_eval_bound z _ (fun k => abs_le.mpr ⟨(m.box₂ k).1, (m.box₂ k).2.le⟩)
  have hmul (a w : IntegralRing) (ha : ‖integralEval z a‖ ≤ (2 : ℝ)^11)
      (hw : ‖integralEval z w‖ ≤ (2 : ℝ)^113) : ‖integralEval z (a * w)‖ ≤ T := by
    rw [map_mul, norm_mul]
    exact mul_le_mul ha hw (norm_nonneg _) (by positivity)
  have hdiv (Y : IntegralRing) (hY : ‖integralEval z Y‖ ≤ T + T) :
      ‖rationalEval z (rationalize Y / rationalize (gram f g))‖ ≤ (2 : ℝ)^125 := by
    have hd : 70 < gramValue z f g := (gram_interval_of_predicates hcop hshort hortho i).1
    have hpos : 0 ≤ gramValue z f g := by linarith only [hd]
    have hd1 : 1 ≤ gramValue z f g := by linarith only [hd]
    rw [map_div₀, rationalEval_rationalize, rationalEval_rationalize, integralEval_gram,
      norm_div, Complex.norm_of_nonneg hpos]
    exact (div_le_div₀ (by dsimp [T]; positivity) hY zero_lt_one hd1).trans (by norm_num [T])
  have hf' : ‖integralEval z (adj f)‖ ≤ (2 : ℝ)^11 := by
    simpa only [integralEval_adjoint, Complex.norm_conj] using hf
  have hg' : ‖integralEval z (adj g)‖ ≤ (2 : ℝ)^11 := by
    simpa only [integralEval_adjoint, Complex.norm_conj] using hg
  constructor <;> apply hdiv
  · rw [map_sub]
    exact (norm_sub_le _ _).trans (add_le_add (hmul _ _ hf' h₁) (hmul _ _ hg h₂))
  · rw [map_add]
    exact (norm_add_le _ _).trans (add_le_add (hmul _ _ hg' h₁) (hmul _ _ hf h₂))

private theorem adjoint_energy (f g : IntegralRing) : inputEnergy (adj f) (adj g) = inputEnergy f g := by
  have he (i : Fin 512) : fullGram (adj f) (adj g) i = fullGram f g i := by
    simp only [fullGram, gramValue, integralEval_adjoint, Complex.norm_conj]
  have h := sum_fullGram (adj f) (adj g)
  simp only [he, sum_fullGram] at h
  linarith only [h]

private theorem l1_le_of_short {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822) :
    coefficientL1 f + coefficientL1 g ≤ 4151 := by
  let a (i : Fin 512) : ℝ := |(integralCoeffs f i : ℝ)| + |(integralCoeffs g i : ℝ)|
  have hsum : ∑ i : Fin 512, a i = coefficientL1 f + coefficientL1 g := by
    simp only [a, coefficientL1, Finset.sum_add_distrib]
  have hx (i : Fin 512) : a i ^ 2 ≤ 2 * ((integralCoeffs f i : ℝ)^2 + (integralCoeffs g i : ℝ)^2) := by
    have h := sq_nonneg (|(integralCoeffs f i : ℝ)| - |(integralCoeffs g i : ℝ)|)
    dsimp only [a]
    nlinarith only [h, sq_abs (integralCoeffs f i : ℝ), sq_abs (integralCoeffs g i : ℝ)]
  have hsq : (coefficientL1 f + coefficientL1 g)^2 ≤ 1024 * inputEnergy f g := by
    rw [← hsum]
    calc
      _ ≤ (512 : ℝ) * ∑ i : Fin 512, a i ^ 2 := by
        simpa only [Finset.card_univ, Fintype.card_fin, Nat.cast_ofNat] using
          sq_sum_le_card_mul_sum_sq (s := Finset.univ) (f := a)
      _ ≤ (512 : ℝ) * ∑ i : Fin 512, 2 * ((integralCoeffs f i : ℝ)^2 + (integralCoeffs g i : ℝ)^2) :=
        mul_le_mul_of_nonneg_left (Finset.sum_le_sum fun i _ => hx i) (by positivity)
      _ = _ := by rw [← Finset.mul_sum, ← mul_assoc, inputEnergy]; norm_num
  nlinarith only [hsq, hshort, coefficientL1_nonneg f, coefficientL1_nonneg g]

private theorem adjoint_rational_l1 (f g : IntegralRing) (hshort : inputEnergy f g ≤ 16822) :
    (∑ j : Fin 512, |rationalCoeffs (rationalize (adj f)) j|) +
      (∑ j : Fin 512, |rationalCoeffs (rationalize (adj g)) j|) ≤ (4151 : ℚ) := by
  have ha : inputEnergy (adj f) (adj g) ≤ 16822 := by rwa [adjoint_energy]
  apply (Rat.cast_le (K := ℝ)).mp
  simpa only [Rat.cast_add, Rat.cast_sum, Rat.cast_abs, rationalCoeffs_rationalize, Rat.cast_intCast,
    Rat.cast_ofNat, coefficientL1] using
    (l1_le_of_short ha)

theorem finiteMask_kernel_range {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g) (m : FiniteMaskInput)
    (i : Fin 512) :
    |integralCoeffs (openingKernel f g (finiteMask f g m).1 (finiteMask f g m).2) i| ≤
      (2 : ℤ)^104 + 4151 := by
  let D := gram f g
  let E := newtonReciprocal D 27
  let Y₁ := adj f * m.w₁ - g * m.w₂
  let Y₂ := adj g * m.w₁ + f * m.w₂
  let x₁ := finiteMaskCoordinate D E Y₁ m.τ₁
  let x₂ := finiteMaskCoordinate D E Y₂ m.τ₂
  let δ₁ := rationalize x₁ - rationalize Y₁ / rationalize D
  let δ₂ := rationalize x₂ - rationalize Y₂ / rationalize D
  let w := openingKernel f g x₁ x₂
  let η : ℚ := 1 + ((2 : ℚ)⁻¹)^20
  have hD : rationalize D ≠ 0 := rationalize_gram_ne_zero hcop
  have he (k : Fin 512) : ‖rationalEval (negacyclicRoot_pow512 k) (newtonResidual D E)‖ ≤
      ((2 : ℝ)⁻¹)^154 := manuscript_reciprocal_eval_bound hcop hshort hortho k
  have hm₁ (k : Fin 512) : ‖rationalEval (negacyclicRoot_pow512 k)
      (rationalize Y₁ / rationalize D)‖ ≤ (2 : ℝ)^125 := (maskTarget_bound hcop hshort hortho m k).1
  have hm₂ (k : Fin 512) : ‖rationalEval (negacyclicRoot_pow512 k)
      (rationalize Y₂ / rationalize D)‖ ≤ (2 : ℝ)^125 := (maskTarget_bound hcop hshort hortho m k).2
  have h₁ (j : Fin 512) : |rationalCoeffs δ₁ j| ≤ η := by
    dsimp only [δ₁, x₁, η]
    exact maskCoordinate_error_bound D E Y₁ m.τ₁ hD he hm₁ m.threshold₁ j
  have h₂ (j : Fin 512) : |rationalCoeffs δ₂ j| ≤ η := by
    dsimp only [δ₂, x₂, η]
    exact maskCoordinate_error_bound D E Y₂ m.τ₂ hD he hm₂ m.threshold₂ j
  have hkernel : rationalize (w - m.w₂) = rationalize (adj f) * δ₂ - rationalize (adj g) * δ₁ := by
    have hden : rationalize f * rationalize (adj f) + rationalize g * rationalize (adj g) ≠ 0 := by
      simpa only [D, gram, map_add, map_mul] using hD
    have hden' : rationalize (adj f) * rationalize f + rationalize (adj g) * rationalize g ≠ 0 := by
      simpa only [mul_comm (rationalize (adj f)) (rationalize f),
        mul_comm (rationalize (adj g)) (rationalize g)] using hden
    simp only [w, openingKernel, δ₁, δ₂, Y₁, Y₂, D, gram, map_add, map_sub, map_mul]
    field_simp [hden, hden'] <;> ring
  have hdist : |integralCoeffs w i - integralCoeffs m.w₂ i| < (4152 : ℤ) := by
    have h := calc
      |rationalCoeffs (rationalize (w - m.w₂)) i| ≤
          |rationalCoeffs (rationalize (adj f) * δ₂) i| +
          |rationalCoeffs (rationalize (adj g) * δ₁) i| := by
        rw [hkernel, map_sub, Pi.sub_apply]
        exact abs_sub _ _
      _ ≤ (∑ j : Fin 512, |rationalCoeffs (rationalize (adj f)) j|) * η +
          (∑ j : Fin 512, |rationalCoeffs (rationalize (adj g)) j|) * η :=
        add_le_add (Negacyclic.coeff_mul_abs_le_l1 (by decide) _ _ h₂ i)
          (Negacyclic.coeff_mul_abs_le_l1 (by decide) _ _ h₁ i)
    have hh : |rationalCoeffs (rationalize (w - m.w₂)) i| < (4152 : ℚ) := by
      apply h.trans_lt
      rw [← add_mul]
      exact (mul_le_mul_of_nonneg_right (adjoint_rational_l1 f g hshort) (by positivity : 0 ≤ η)).trans_lt
        (by norm_num [η])
    apply (Int.cast_lt (R := ℚ)).mp
    simpa only [rationalCoeffs_rationalize, Int.cast_abs, Int.cast_sub, map_sub, Pi.sub_apply,
      Int.cast_ofNat] using hh
  have hv : |integralCoeffs m.w₂ i| ≤ (2 : ℤ)^104 := abs_le.mpr ⟨(m.box₂ i).1, (m.box₂ i).2.le⟩
  change |integralCoeffs w i| ≤ _
  have hw : integralCoeffs w i = (integralCoeffs w i - integralCoeffs m.w₂ i) +
    integralCoeffs m.w₂ i := (sub_add_cancel _ _).symm
  calc
    _ ≤ |integralCoeffs w i - integralCoeffs m.w₂ i| + |integralCoeffs m.w₂ i| := by
      conv_lhs => rw [hw]
      exact abs_add_le _ _
    _ ≤ _ := by omega

/-- The only checks on the public solver are its identity and the combined size. -/
def CertifiedOpenings.ofFiniteMasks {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822)
    (hortho : PassesOrthogonal f g) (a b : FiniteMaskInput) (x y : IntegralRing)
    (h : x * (f * (finiteMask f g a).1 + g * (finiteMask f g a).2) +
      y * (f * (finiteMask f g b).1 + g * (finiteMask f g b).2) = 1)
    (hsize : coefficientL1 x + coefficientL1 y ≤ (2 : ℝ)^48) : CertifiedOpenings f g := by
  have hcop : IsCoprime f g :=
    ⟨x * (finiteMask f g a).1 + y * (finiteMask f g b).1,
      x * (finiteMask f g a).2 + y * (finiteMask f g b).2,
      Wings.masked_bezout f g _ _ _ _ x y h⟩
  exact ⟨(finiteMask f g a).1, (finiteMask f g a).2, (finiteMask f g b).1, (finiteMask f g b).2,
    x, y, h, hsize, finiteMask_kernel_range hcop hshort hortho a, finiteMask_kernel_range hcop hshort hortho b⟩

end

end LambeFormal
