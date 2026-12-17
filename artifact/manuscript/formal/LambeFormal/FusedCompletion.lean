import LambeFormal.CanonicalSolution
import LambeFormal.CorrectionCircuit
import LambeFormal.CarryPropagation

/-! The manuscript's one-boundary correction with the centered high-digit comparison. -/

namespace LambeFormal

noncomputable section

def fixedScale : ℚ := 2 ^ 187

def approximateCenter (E f g F G : IntegralRing) : RationalRing :=
  fixedScale⁻¹ • rationalize (E * projectionNumerator f g F G)

def approximationError (E f g F G : IntegralRing) : RationalRing :=
  approximateCenter E f g F G - center f g F G

def fusedOffset (E f g F G : IntegralRing) : IntegralRing :=
  integralCoeffs.symm fun i =>
    fusedCorrection (realDenominator f g) (integralCoeffs (integralNumerator f g F G) i)
      (2 ^ 3456) (rationalCoeffs (approximationError E f g F G) i)

theorem approxBit_is_private_sign {f g : IntegralRing} (hcop : IsCoprime f g)
    (E F G : IntegralRing) (i : Fin 512) :
    approxBit (realDenominator f g) (integralCoeffs (integralNumerator f g F G) i)
      (rationalCoeffs (approximationError E f g F G) i) =
      if integralCoeffs (E * projectionNumerator f g F G) i < 0 then 1 else 0 := by
  have h :
      ((integralCoeffs (integralNumerator f g F G) i : ℚ) / (realDenominator f g : ℚ)) +
        rationalCoeffs (approximationError E f g F G) i =
        rationalCoeffs (approximateCenter E f g F G) i := by
    rw [integralNumerator_coeff_div hcop]
    simp [approximationError, add_sub_cancel]
  let a := integralCoeffs (E * projectionNumerator f g F G) i
  have hpos : 0 < fixedScale⁻¹ := by unfold fixedScale; positivity
  have hs : rationalCoeffs (approximateCenter E f g F G) i < 0 ↔ a < 0 := by
    simp only [approximateCenter, map_smul, Pi.smul_apply, smul_eq_mul, rationalCoeffs_rationalize]
    simpa only [mul_zero, Int.cast_lt_zero] using
      (mul_lt_mul_iff_of_pos_left hpos : fixedScale⁻¹ * (a : ℚ) < fixedScale⁻¹ * 0 ↔ (a : ℚ) < 0)
  simp only [approxBit, h, hs, a]

theorem fusedCorrection_from_positions (H a : ℤ) (δ : ℚ) (v : ℕ → ℤ)
    (hv : radixValue ((2 : ℤ) ^ 128) v 29 = boundaryNumerator H a (approxBit H a δ)) :
    1 - (approxBit H a δ : ℤ) -
      (if centeredMod manuscriptPrime (v 27 + (2 : ℤ) ^ 128 * v 28 +
        carryInto ((2 : ℤ) ^ 128) v 27) < 0 then 1 else 0) =
      fusedCorrection H a (2 ^ 3456) δ := by
  have h := fused_top_digit (B := (2 : ℤ)^128) (by positivity) v 27
  change radixValue ((2 : ℤ)^128) v 29 / ((2 : ℤ)^128)^27 =
    v 27 + (2 : ℤ)^128 * v 28 + carryInto ((2 : ℤ)^128) v 27 at h
  rw [hv, ← pow_mul] at h
  rw [← h]
  rfl

theorem boundary_high_digit_bound {H a : ℤ} {s : ℕ} (hH : H < (2 : ℤ) ^ 3594)
    (hdom : -3 * H < 2 * a ∧ 2 * a < 3 * H) (hs : s = 0 ∨ s = 1) :
    |boundaryNumerator H a s / (2 : ℤ) ^ 3456| < (2 : ℤ) ^ 141 := by
  have hx : |boundaryNumerator H a s| < 4 * H := by
    apply abs_lt.mpr
    rcases hs with rfl | rfl <;> simp [boundaryNumerator] <;> omega
  set b := (2 : ℤ) ^ 3456
  set m := (2 : ℤ) ^ 140
  have hb : 0 < b := by positivity
  have hmb : m * b = (2 : ℤ) ^ 3596 := by
    change (2 : ℤ) ^ 140 * (2 : ℤ) ^ 3456 = (2 : ℤ) ^ 3596
    rw [← pow_add]
  have h4 : 4 * H < m * b := by
    rw [hmb, show (3596 : ℕ) = 2 + 3594 by decide, pow_add]
    exact mul_lt_mul_of_pos_left hH (by decide)
  have hl : -m ≤ boundaryNumerator H a s / b := by
    apply (Int.le_ediv_iff_mul_le hb).mpr
    rw [neg_mul]
    exact (neg_lt_neg h4).le.trans (abs_lt.mp hx).1.le
  have hu : boundaryNumerator H a s / b < m :=
    (Int.ediv_lt_iff_lt_mul hb).mpr ((abs_lt.mp hx).2.trans h4)
  have hm : m < (2 : ℤ) ^ 141 := by
    rw [show (141 : ℕ) = 140 + 1 by decide, pow_succ]
    have hpos : 0 < m := by positivity
    change m < m * 2
    omega
  exact abs_lt.mpr ⟨(neg_lt_neg hm).trans_le hl, hu.trans hm⟩

private theorem scaled_center_range {f g : IntegralRing} (hcop : IsCoprime f g)
    {F G : IntegralRing} {i : Fin 512}
    (hc : |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2) :
    -3 * realDenominator f g < 2 * integralCoeffs (integralNumerator f g F G) i ∧
      2 * integralCoeffs (integralNumerator f g F G) i < 3 * realDenominator f g := by
  rw [← integralNumerator_coeff_div hcop] at hc
  have hpos : (0 : ℚ) < realDenominator f g := by exact_mod_cast realDenominator_pos hcop
  have h₁ := (lt_div_iff₀ hpos).mp (abs_lt.mp hc).1
  have h₂ := (div_lt_iff₀ hpos).mp (abs_lt.mp hc).2
  constructor
  · exact_mod_cast (show -(3 : ℚ) * (realDenominator f g : ℚ) <
      2 * (integralCoeffs (integralNumerator f g F G) i : ℚ) by linarith only [h₁])
  · exact_mod_cast (show (2 : ℚ) * (integralCoeffs (integralNumerator f g F G) i : ℚ) <
      3 * (realDenominator f g : ℚ) by linarith only [h₂])

theorem fusedOffset_eq_roundingOffset {f g : IntegralRing} (hcop : IsCoprime f g)
    (E F G : IntegralRing)
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2)
    (hH : realDenominator f g < (2 : ℤ) ^ 3594)
    (herr : ∀ i, |rationalCoeffs (approximationError E f g F G) i| ≤
      (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154) :
    fusedOffset E f g F G = roundingOffset (center f g F G) := by
  apply integralCoeffs.injective
  funext i
  simp only [fusedOffset, roundingOffset, LinearEquiv.apply_symm_apply]
  have hdom := scaled_center_range hcop (hc i)
  have hs : approxBit (realDenominator f g) (integralCoeffs (integralNumerator f g F G) i)
      (rationalCoeffs (approximationError E f g F G) i) = 0 ∨
      approxBit (realDenominator f g) (integralCoeffs (integralNumerator f g F G) i)
      (rationalCoeffs (approximationError E f g F G) i) = 1 := by
    unfold approxBit
    split <;> simp
  rw [fused_correct _ _ _ _ (realDenominator_pos hcop) (by positivity)
    hdom (herr i) (boundary_high_digit_bound hH hdom hs), integralNumerator_coeff_div hcop]

def fusedCompletion (E f g F G : IntegralRing) : IntegralRing × IntegralRing :=
  let k := fusedOffset E f g F G
  (F - k * f, G - k * g)

/-- Theorem 2 reduced to the manuscript's denominator width and fixed-point error bounds. -/
theorem fused_completion_canonical {f g F G : IntegralRing} (hcop : IsCoprime f g)
    (q : ℤ) (hNtru : f * G - g * F = (q : IntegralRing)) (E : IntegralRing)
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2)
    (hH : realDenominator f g < (2 : ℤ) ^ 3594)
    (herr : ∀ i, |rationalCoeffs (approximationError E f g F G) i| ≤
      (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154) :
    let P := fusedCompletion E f g F G
    f * P.2 - g * P.1 = (q : IntegralRing) ∧ IsCanonical f g P.1 P.2 ∧
      ∀ P' : IntegralRing × IntegralRing, f * P'.2 - g * P'.1 = (q : IntegralRing) →
        IsCanonical f g P'.1 P'.2 → P' = P := by
  dsimp only [fusedCompletion]
  rw [fusedOffset_eq_roundingOffset hcop E F G hc hH herr]
  let k := roundingOffset (center f g F G)
  have ht := Wings.reduce_keeps_ntru f g F G k _ hNtru
  have hcan := roundingOffset_makes_canonical hcop F G
  exact ⟨ht, hcan, fun ⟨F', G'⟩ h' hcan' =>
    canonical_solution_unique hcop ht h' hcan hcan'⟩

end

end LambeFormal
