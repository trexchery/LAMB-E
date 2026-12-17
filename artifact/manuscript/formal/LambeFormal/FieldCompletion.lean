import LambeFormal.ExactCorrection
import LambeFormal.FieldCarries

/-! The final 28 product positions, the sign of `EU`, and the fused field comparison. -/

namespace LambeFormal

noncomputable section

set_option maxRecDepth 2048

abbrev FieldRing := Negacyclic CorrectionField 512

abbrev fieldCoeffs : FieldRing ≃ₗ[CorrectionField] (Fin 512 → CorrectionField) :=
  Negacyclic.coefficients (by decide)

def reduceToField : IntegralRing →+* FieldRing :=
  Negacyclic.changeCoeffs (Int.castRingHom CorrectionField) 512

@[simp] theorem fieldCoeffs_reduceToField (a : IntegralRing) (i : Fin 512) :
    fieldCoeffs (reduceToField a) i = (integralCoeffs a i : CorrectionField) :=
  Negacyclic.coefficients_changeCoeffs _ (by decide) a i

def fieldBoundaryPositions (raw : ℕ → CorrectionField) (den : ℕ → CorrectionField)
    (s : CorrectionField) (i : ℕ) : CorrectionField :=
  2 * (if i < 28 then raw i else 0) + (2 * s - 1) * den i

def fieldCorrectionOffset (E U : FieldRing) (raw : Fin 512 → ℕ → CorrectionField)
    (den : ℕ → CorrectionField) : FieldRing :=
  fieldCoeffs.symm fun i =>
    let s := fieldSign (fieldCoeffs (E * U) i)
    let v := fieldBoundaryPositions (raw i) den s
    1 - s - fieldSign (fieldFold limbBase v 27 2)

def fieldCompletion (f g F G E U : FieldRing) (raw : Fin 512 → ℕ → CorrectionField)
    (den : ℕ → CorrectionField) : FieldRing × FieldRing :=
  let k := fieldCorrectionOffset E U raw den
  (F - k * f, G - k * g)

theorem privateSign_input_bound (f g F G E : IntegralRing) (i : Fin 512)
    (hc : |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2)
    (he : |rationalCoeffs (approximationError E f g F G) i| ≤
      (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154) :
    |integralCoeffs (E * projectionNumerator f g F G) i| < (2 : ℤ)^188 := by
  let a := integralCoeffs (E * projectionNumerator f g F G) i
  have ha : rationalCoeffs (approximateCenter E f g F G) i = fixedScale⁻¹ * (a : ℚ) := by
    simp only [approximateCenter, map_smul, Pi.smul_apply, smul_eq_mul,
      rationalCoeffs_rationalize, a]
  have happ := calc
    |rationalCoeffs (approximateCenter E f g F G) i| =
        |rationalCoeffs (approximationError E f g F G) i + rationalCoeffs (center f g F G) i| := by
      simp only [approximationError, map_sub, Pi.sub_apply, sub_add_cancel]
    _ ≤ |rationalCoeffs (approximationError E f g F G) i| + |rationalCoeffs (center f g F G) i| :=
      abs_add_le _ _
    _ < (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154 + 3 / 2 := add_lt_add_of_le_of_lt he hc
    _ < 2 := by norm_num
  rw [ha, abs_mul, abs_of_nonneg (by unfold fixedScale; positivity : 0 ≤ fixedScale⁻¹),
    ← div_eq_inv_mul] at happ
  have hb := (div_lt_iff₀ (by unfold fixedScale; positivity : 0 < fixedScale)).mp happ
  have hn : (2 : ℚ) * fixedScale = (2 : ℚ)^188 := by norm_num [fixedScale]
  rw [hn] at hb
  exact (Int.cast_lt (R := ℚ)).mp (by simpa only [Int.cast_abs, Int.cast_pow, Int.cast_ofNat] using hb)

private theorem radix_zero_extend (v : ℕ → ℤ) :
    radixValue limbBase (fun i => if i < 28 then v i else 0) 29 = radixValue limbBase v 28 := by
  rw [show (29 : ℕ) = 28 + 1 by decide, radixValue_succ]
  simp only [lt_irrefl, ite_false, zero_mul, add_zero]
  apply Finset.sum_congr rfl
  intro i hi
  simp only [ite_eq_left (Finset.mem_range.mp hi)]

private theorem radix_boundaryPositions (v : ℕ → ℤ) (H : ℤ) (s : ℕ)
    (h₀ : 0 ≤ H) (hH : H < limbBase ^ 29) :
    radixValue limbBase
      (fun i => 2 * (if i < 28 then v i else 0) + (2 * (s : ℤ) - 1) * lowDigit limbBase H i) 29 =
      boundaryNumerator H (radixValue limbBase v 28) s := by
  unfold boundaryNumerator
  conv_rhs => rw [← lowDigits_value_of_range limbBase_pos 29 h₀ hH, ← radix_zero_extend v]
  simp only [radixValue, Finset.mul_sum, add_mul, mul_assoc, Finset.sum_add_distrib]

private theorem boundary_positions_range (v : ℕ → ℤ) (H : ℤ) {s : ℕ}
    (hs : s = 0 ∨ s = 1)
    (hv : ∀ t < 28, |v t| ≤ 512 * 768 * (2 : ℤ)^153 * limbBase) {i : ℕ} (hi : i < 27) :
    |2 * (if i < 28 then v i else 0) + (2 * (s : ℤ) - 1) * lowDigit limbBase H i| ≤
      boundaryPositionBound := by
  have h28 : i < 28 := hi.trans (by decide)
  have hd := lowDigit_bounds limbBase_pos H i
  have hsign : |2 * (s : ℤ) - 1| = 1 := by rcases hs with rfl | rfl <;> decide
  rw [ite_eq_left h28]
  refine (abs_add_le _ _).trans ?_
  rw [abs_mul, abs_mul, hsign, one_mul, abs_of_nonneg hd.1]
  exact add_le_add (mul_le_mul_of_nonneg_left (hv i h28) (by decide)) hd.2.le

private theorem quotient_domain {f g F G : IntegralRing} (hcop : IsCoprime f g) (i : Fin 512)
    (hc : |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2) :
    -3 * realDenominator f g < 2 * integralCoeffs (integralNumerator f g F G) i ∧
      2 * integralCoeffs (integralNumerator f g F G) i < 3 * realDenominator f g := by
  rw [← integralNumerator_coeff_div hcop] at hc
  have hpos : (0 : ℚ) < realDenominator f g := by exact_mod_cast realDenominator_pos hcop
  have hl := (lt_div_iff₀ hpos).mp (abs_lt.mp hc).1
  have hu := (div_lt_iff₀ hpos).mp (abs_lt.mp hc).2
  constructor
  · exact_mod_cast (show -(3 : ℚ) * realDenominator f g <
      2 * (integralCoeffs (integralNumerator f g F G) i : ℚ) by linarith only [hl])
  · exact_mod_cast (show 2 * (integralCoeffs (integralNumerator f g F G) i : ℚ) <
      3 * realDenominator f g by linarith only [hu])

/-- End of the circuit, from the coefficients of the 28-position limb product.
Each position is supplied modulo the 456-bit prime. -/
theorem fieldCorrectionOffset_eq {f g F G : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (E : IntegralRing)
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2)
    (he : ∀ i, |rationalCoeffs (approximationError E f g F G) i| ≤
      (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154)
    (raw : Fin 512 → ℕ → ℤ)
    (hraw : ∀ i t, t < 28 → |raw i t| ≤ 512 * 768 * (2 : ℤ)^153 * limbBase)
    (hval : ∀ i, radixValue limbBase (raw i) 28 = integralCoeffs (integralNumerator f g F G) i) :
    fieldCorrectionOffset (reduceToField E) (reduceToField (projectionNumerator f g F G))
      (fun i t => (raw i t : CorrectionField))
      (fun t => (lowDigit limbBase (realDenominator f g) t : CorrectionField)) =
      reduceToField (fusedOffset E f g F G) := by
  let H := realDenominator f g
  have hH : H < (2 : ℤ)^3594 := realDenominator_lt_of_short hshort
  have h29 : (2 : ℤ)^3594 < limbBase ^ 29 := by decide +kernel
  have hH' : H < limbBase ^ 29 := hH.trans h29
  apply fieldCoeffs.injective
  funext i
  let a := integralCoeffs (integralNumerator f g F G) i
  let δ := rationalCoeffs (approximationError E f g F G) i
  let s := approxBit H a δ
  let X := boundaryNumerator H a s
  let v (t : ℕ) : ℤ := 2 * (if t < 28 then raw i t else 0) +
    (2 * (s : ℤ) - 1) * lowDigit limbBase H t
  have hs : s = 0 ∨ s = 1 := by dsimp only [s, approxBit]; split <;> simp
  have hsF : fieldSign (fieldCoeffs (reduceToField E *
      reduceToField (projectionNumerator f g F G)) i) = ((s : ℤ) : CorrectionField) := by
    rw [← map_mul, fieldCoeffs_reduceToField,
      fieldSign_of_abs_lt ((privateSign_input_bound f g F G E i (hc i) (he i)).trans (by decide +kernel))]
    simp only [s, H, a, δ, approxBit_is_private_sign hcop]
    split <;> simp
  have hv (t : ℕ) : fieldBoundaryPositions (fun j => (raw i j : CorrectionField))
      (fun j => (lowDigit limbBase H j : CorrectionField)) ((s : ℤ) : CorrectionField) t =
      (v t : CorrectionField) := by
    simp only [fieldBoundaryPositions, v, Int.cast_add, Int.cast_mul, Int.cast_sub, Int.cast_ofNat,
      Int.cast_one]
    split <;> simp
  have hV : radixValue limbBase v 29 = X := by
    rw [radix_boundaryPositions _ _ _ (realDenominator_pos hcop).le hH', hval]
  have ht : |X / (2 : ℤ)^3456| < (2 : ℤ)^141 := boundary_high_digit_bound hH
    (quotient_domain hcop i (hc i)) hs
  have hbit := boundary_field_bit v X (fun t ht' => boundary_positions_range
    (raw i) H hs (hraw i) ht') hV ht
  have hcentered : centeredMod manuscriptPrime (X / (2 : ℤ)^3456) < 0 ↔ X < 0 :=
    (centered_high_digit_of_pow141 _ _ (by positivity) ht).2
  simp only [fieldCorrectionOffset, LinearEquiv.apply_symm_apply, fieldCoeffs_reduceToField,
    fusedOffset]
  rw [hsF, show fieldBoundaryPositions (fun t => (raw i t : CorrectionField))
    (fun t => (lowDigit limbBase H t : CorrectionField)) ((s : ℤ) : CorrectionField) =
      fun t => (v t : CorrectionField) from funext hv, hbit]
  change 1 - ((s : ℤ) : CorrectionField) - (if X < 0 then 1 else 0) =
    ((1 - (s : ℤ) - (if centeredMod manuscriptPrime (X / (2 : ℤ)^3456) < 0 then 1 else 0) : ℤ) :
      CorrectionField)
  simp only [hcentered, Int.cast_sub, Int.cast_one]
  split <;> simp

theorem fieldCompletion_eq {f g F G : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (E : IntegralRing)
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2)
    (he : ∀ i, |rationalCoeffs (approximationError E f g F G) i| ≤
      (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154)
    (raw : Fin 512 → ℕ → ℤ)
    (hraw : ∀ i t, t < 28 → |raw i t| ≤ 512 * 768 * (2 : ℤ)^153 * limbBase)
    (hval : ∀ i, radixValue limbBase (raw i) 28 = integralCoeffs (integralNumerator f g F G) i) :
    fieldCompletion (reduceToField f) (reduceToField g) (reduceToField F) (reduceToField G)
      (reduceToField E) (reduceToField (projectionNumerator f g F G))
      (fun i t => (raw i t : CorrectionField))
      (fun t => (lowDigit limbBase (realDenominator f g) t : CorrectionField)) =
      Prod.map reduceToField reduceToField (fusedCompletion E f g F G) := by
  unfold fieldCompletion fusedCompletion
  dsimp only [Prod.map]
  rw [fieldCorrectionOffset_eq hcop hshort E hc he raw hraw hval]
  simp only [map_sub, map_mul]

end

end LambeFormal
