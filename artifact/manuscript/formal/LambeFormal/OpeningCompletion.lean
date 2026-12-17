import LambeFormal.ReductionPasses

/-! The initial quotient bound from the accepted public Bézout certificate and
the kernel coordinates of the two openings. -/

namespace LambeFormal

noncomputable section

set_option maxRecDepth 4096

def coefficientL1 (a : IntegralRing) : ℝ := ∑ i : Fin 512, |(integralCoeffs a i : ℝ)|

theorem coefficientL1_nonneg (a : IntegralRing) : 0 ≤ coefficientL1 a :=
  Finset.sum_nonneg fun _ _ => abs_nonneg _

theorem integralEval_norm_le_l1 {z : ℂ} (hz : z ^ 512 = -1) (a : IntegralRing) :
    ‖integralEval hz a‖ ≤ coefficientL1 a := by
  simpa only [integralEval, integralCoeffs, coefficientL1, Int.coe_castRingHom, Complex.norm_intCast] using
    eval_norm_le_coeff_norm_sum hz (Int.castRingHom ℂ) a

def openingKernel (f g r l : IntegralRing) : IntegralRing :=
  Negacyclic.adjoint (by decide) f * l - Negacyclic.adjoint (by decide) g * r

/-- The inputs to §6, with the two kernel-coordinate range guarantees from the
preceding masking stage and the identity and size checks on its public solve. -/
structure CertifiedOpenings (f g : IntegralRing) where
  r₁ : IntegralRing
  l₁ : IntegralRing
  r₂ : IntegralRing
  l₂ : IntegralRing
  x : IntegralRing
  y : IntegralRing
  bezout : x * (f * r₁ + g * l₁) + y * (f * r₂ + g * l₂) = 1
  size : coefficientL1 x + coefficientL1 y ≤ (2 : ℝ)^48
  kernel₁ : ∀ i, |integralCoeffs (openingKernel f g r₁ l₁) i| ≤ (2 : ℤ)^104 + 4151
  kernel₂ : ∀ i, |integralCoeffs (openingKernel f g r₂ l₂) i| ≤ (2 : ℤ)^104 + 4151

namespace CertifiedOpenings

variable {f g : IntegralRing} (p : CertifiedOpenings f g)

def initialCompletion : IntegralRing × IntegralRing :=
  (-(12289 * (p.x * p.l₁ + p.y * p.l₂)), 12289 * (p.x * p.r₁ + p.y * p.r₂))

theorem coprime (p : CertifiedOpenings f g) : IsCoprime f g :=
  ⟨p.x * p.r₁ + p.y * p.r₂, p.x * p.l₁ + p.y * p.l₂,
    Wings.masked_bezout f g p.r₁ p.l₁ p.r₂ p.l₂ p.x p.y p.bezout⟩

theorem initial_ntru : f * p.initialCompletion.2 - g * p.initialCompletion.1 = 12289 :=
  Wings.ntru_of_bezout _ _ _ f g (Wings.masked_bezout f g p.r₁ p.l₁ p.r₂ p.l₂ p.x p.y p.bezout)

theorem initial_numerator :
    projectionNumerator f g p.initialCompletion.1 p.initialCompletion.2 =
      -12289 * (p.x * openingKernel f g p.r₁ p.l₁ + p.y * openingKernel f g p.r₂ p.l₂) := by
  unfold initialCompletion projectionNumerator openingKernel
  dsimp
  ring

private theorem kernel_eval_le {z : ℂ} (hz : z ^ 512 = -1) (w : IntegralRing)
    (hw : ∀ i, |integralCoeffs w i| ≤ (2 : ℤ)^104 + 4151) :
    ‖integralEval hz w‖ ≤ 512 * ((2 : ℝ)^104 + 4151) := by
  refine evaluate_bound_of_coeffs hz (Int.castRingHom ℂ) w ((2 : ℝ)^104 + 4151) (fun i => ?_)
  rw [Int.coe_castRingHom, Complex.norm_intCast, ← Int.cast_abs]
  simpa only [Int.cast_add, Int.cast_pow, Int.cast_ofNat] using (Int.cast_le (R := ℝ)).mpr (hw i)

theorem initial_center_lt (hshort : inputEnergy f g ≤ 16822)
    (hortho : PassesOrthogonal f g) (i : Fin 512) :
    ‖rationalEval (negacyclicRoot_pow512 i)
      (center f g p.initialCompletion.1 p.initialCompletion.2)‖ < (2 : ℝ)^170 := by
  let hz := negacyclicRoot_pow512 i
  let bound : ℝ := 512 * ((2 : ℝ)^104 + 4151)
  let w₁ := openingKernel f g p.r₁ p.l₁
  let w₂ := openingKernel f g p.r₂ p.l₂
  have hw₁ : ‖integralEval hz w₁‖ ≤ bound := kernel_eval_le hz w₁ p.kernel₁
  have hw₂ : ‖integralEval hz w₂‖ ≤ bound := kernel_eval_le hz w₂ p.kernel₂
  have hb : 0 ≤ bound := by dsimp [bound]; positivity
  have hsum : ‖integralEval hz (p.x * w₁ + p.y * w₂)‖ ≤ (2 : ℝ)^48 * bound := by
    rw [map_add, map_mul, map_mul]
    refine (norm_add_le _ _).trans ?_
    rw [norm_mul, norm_mul]
    calc
      _ ≤ coefficientL1 p.x * bound + coefficientL1 p.y * bound :=
        add_le_add (mul_le_mul (integralEval_norm_le_l1 hz _) hw₁ (norm_nonneg _)
          (coefficientL1_nonneg _))
          (mul_le_mul (integralEval_norm_le_l1 hz _) hw₂ (norm_nonneg _)
            (coefficientL1_nonneg _))
      _ = (coefficientL1 p.x + coefficientL1 p.y) * bound := (add_mul _ _ _).symm
      _ ≤ _ := mul_le_mul_of_nonneg_right p.size hb
  have hg : (351 : ℝ) / 10 ≤ gramValue hz f g := by
    have h := (gram_interval_of_predicates p.coprime hshort hortho i).1
    change 70 < gramValue hz f g at h
    linarith only [h]
  rw [center, p.initial_numerator, map_div₀, rationalEval_rationalize,
    rationalEval_rationalize, integralEval_gram, map_mul, map_neg, map_ofNat,
    norm_div, norm_mul, norm_neg, Complex.norm_of_nonneg (by linarith only [hg])]
  have hq : ‖(12289 : ℂ)‖ = (12289 : ℝ) := by norm_num
  rw [hq]
  change 12289 * ‖integralEval hz (p.x * w₁ + p.y * w₂)‖ / gramValue hz f g < _
  calc
    _ ≤ (12289 * ((2 : ℝ)^48 * bound)) / (351 / 10) :=
      div_le_div₀ (by positivity) (mul_le_mul_of_nonneg_left hsum (by positivity))
        (by norm_num) hg
    _ < _ := by norm_num [bound]

def reducedCompletion : IntegralRing × IntegralRing := threeReductions f g p.initialCompletion

theorem reduced_center_bound (hshort : inputEnergy f g ≤ 16822)
    (hortho : PassesOrthogonal f g) (i : Fin 512) :
    |rationalCoeffs (center f g p.reducedCompletion.1 p.reducedCompletion.2) i| < (3 : ℚ)/2 :=
  threeReductions_input_bound p.coprime hshort hortho _ (fun j =>
    (p.initial_center_lt hshort hortho j).le) i

theorem reduced_ntru : f * p.reducedCompletion.2 - g * p.reducedCompletion.1 = 12289 :=
  threeReductions_keeps_ntru _ p.initial_ntru

def integerCompletion : IntegralRing × IntegralRing :=
  correctedCompletion f g p.reducedCompletion.1 p.reducedCompletion.2

/-- From the checked public opening pair through all three reductions and the exact
correction, the output is the unique canonical completion. -/
theorem integerCompletion_correct (hshort : inputEnergy f g ≤ 16822)
    (hortho : PassesOrthogonal f g) :
    f * p.integerCompletion.2 - g * p.integerCompletion.1 = 12289 ∧
      IsCanonical f g p.integerCompletion.1 p.integerCompletion.2 ∧
      ∀ FG, f * FG.2 - g * FG.1 = 12289 →
        IsCanonical f g FG.1 FG.2 → FG = p.integerCompletion :=
  theorem2_exact_correction p.coprime hshort hortho p.reduced_ntru
    (p.reduced_center_bound hshort hortho)

end CertifiedOpenings

end

end LambeFormal
