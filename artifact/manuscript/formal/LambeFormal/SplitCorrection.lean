import LambeFormal.SplitAdjugate
import LambeFormal.LimbRepresentation
import LambeFormal.FieldCompletion
import LambeFormal.FiniteMask
import LambeFormal.CorrectionTransforms

/-! Algebraic refinement of the split-tail finite-field correction. -/

namespace LambeFormal

open Polynomial LimbRepresentation

noncomputable section

set_option maxRecDepth 4096

private def fieldLimbProduct (s : ℕ) (hs : s ≤ 9) (k : ℕ)
    (a b : (Negacyclic CorrectionField (2 ^ s))[X]) :
    (Negacyclic CorrectionField (2 ^ s))[X] :=
  CorrectionTransform.limbProduct (correctionRoot_pow s (hs.trans (by decide)))
    (CorrectionTransform.correctionRoot_length s hs) (by positivity) k a b

private theorem fieldLimbProduct_cast (s : ℕ) (hs : s ≤ 9) (k : ℕ)
    (hk : k ≤ correctionModulus) (a b : (Negacyclic ℤ (2 ^ s))[X])
    (hd : (a * b).degree < k) :
    fieldLimbProduct s hs k (limbCast _ a) (limbCast _ b) = limbCast _ (a * b) := by
  have hm : (2 : ℕ)^s < correctionModulus :=
    (Nat.pow_le_pow_right (by decide : 0 < (2 : ℕ)) hs).trans_lt (by decide +kernel)
  have hdf : (limbCast (2 ^ s) a * limbCast (2 ^ s) b).degree < k := by
    rw [← map_mul]
    exact Polynomial.degree_map_le.trans_lt hd
  rw [fieldLimbProduct, CorrectionTransform.limbProduct_eq_mul _ _ _ hm hk _ _ hdf, map_mul]

private theorem degree_product_lt {A : Type*} [CommRing A] (a b : A[X]) {n l : ℕ}
    (ha : a.degree < (n + 1 : ℕ)) (hb : b.degree < (l + 1 : ℕ)) :
    (a * b).degree < (n + l + 1 : ℕ) := by
  have hd {p : A[X]} {d : ℕ} (h : p.degree < (d + 1 : ℕ)) : p.natDegree ≤ d := by
    by_cases hp : p = 0
    · simp [hp]
    · exact Nat.le_of_lt_succ ((natDegree_lt_iff_degree_lt hp).mpr h)
  apply degree_le_natDegree.trans_lt
  rw [Nat.cast_lt]
  exact (natDegree_mul_le.trans (add_le_add (hd ha) (hd hb))).trans_lt (Nat.lt_succ_self _)

private def factorTop (j : ℕ) : ℕ :=
  if j = 7 then 16 else if j = 6 then 8 else if j = 5 then 4 else if j = 4 then 2 else 1

private def tailTop (j : ℕ) : ℕ :=
  if j = 7 then 16 else if j = 6 then 21 else if j = 5 then 24 else if j = 4 then 26 else 27

private def positionsAt (j : ℕ) : ℕ := factorTop j + tailTop (j + 1) + 1

/-- Apply the sign to every digit of the tower entry, with no carry propagation. -/
private def negativeDigits (f g : IntegralRing) (j : ℕ) : (Negacyclic ℤ (towerDim j))[X] :=
  let hm := towerDim_pos j
  let a := encode hm (localPositive f g j) (factorTop j)
  positions (factorTop j + 1) fun t => (Negacyclic.coefficients hm).symm fun i =>
    Negacyclic.coefficients hm (a.coeff t) i * (-1 : ℤ) ^ (i : ℕ)

private theorem negativeDigits_value (f g : IntegralRing) {j : ℕ} (hj : 0 < j) :
    value limbBase (negativeDigits f g j) = localNegative f g j := by
  let hm := towerDim_pos j
  apply (Negacyclic.coefficients hm).injective
  funext i
  simp only [negativeDigits, value_positions hm limbBase, LinearEquiv.apply_symm_apply,
    localNegative_coeff_sign f g hj i]
  conv_rhs =>
    rw [← encode_value hm (localPositive f g j) (factorTop j),
      coeff_value_sum hm limbBase _ (Nat.succ_pos _) (encode_degree _ _ _) i, Finset.sum_mul]
  apply Finset.sum_congr rfl
  intro t _
  ring

private theorem negativeDigits_bound {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822)
    {j : ℕ} (hj : 3 ≤ j) (h7 : j ≤ 7) (t : ℕ) (i : Fin (towerDim j)) :
    |Negacyclic.coefficients (towerDim_pos j) ((negativeDigits f g j).coeff t) i| ≤ limbBase := by
  rw [negativeDigits, positions_coeff]
  split_ifs
  · simp only [LinearEquiv.apply_symm_apply, abs_mul, abs_pow, abs_neg, abs_one, one_pow, mul_one]
    apply encode_bound
    intro k
    have h := negativeFactor_widths hshort hj h7 k
    rw [localNegative_coeff_sign f g (by omega), abs_mul, abs_pow, abs_neg, abs_one, one_pow, mul_one] at h
    convert h using 1
    interval_cases j <;> decide +kernel
  · simpa using limbBase_pos.le

private def liftFieldOne {j : ℕ} (hj : j < 9) :
    Negacyclic CorrectionField (towerDim (j + 1)) →+* Negacyclic CorrectionField (towerDim j) :=
  Negacyclic.expandRing (towerDim_step hj)

def fieldTail (f g : IntegralRing) (j : ℕ) : (Negacyclic CorrectionField (towerDim j))[X] :=
  let A := limbCast (towerDim j) (negativeDigits f g j)
  if hj : j < 7 then
    let B := (fieldTail f g (j + 1)).map (liftFieldOne (hj.trans (by decide)))
    let raw := fieldLimbProduct (9 - j) (by omega) (positionsAt j) A B
    normalizeField (towerDim_pos j) raw (tailTop j) (positionsAt j - tailTop j)
  else A
termination_by 7 - j
decreasing_by omega

private theorem lift_map_limbCast {m n d : ℕ} (h : n = m * d) (a : (Negacyclic ℤ m)[X]) :
    (limbCast m a).map (Negacyclic.expandRing h) = limbCast n (a.map (Negacyclic.expandRing h)) := by
  change (a.map (ringCast m)).map _ = (a.map (Negacyclic.expandRing h)).map (ringCast n)
  apply AddMonoidAlgebra.ext
  apply Finsupp.ext
  intro t
  simp only [Polynomial.coeff_map]
  exact (Negacyclic.changeCoeffs_expandRing (Int.castRingHom CorrectionField) h _).symm

private theorem lift_value {m n d : ℕ} (h : n = m * d) (a : (Negacyclic ℤ m)[X]) :
    value limbBase (a.map (Negacyclic.expandRing h)) =
      Negacyclic.expandRing h (value limbBase a) := by
  unfold value
  conv_lhs => rw [← Negacyclic.expandRing_of h limbBase, Polynomial.eval_map_apply]

theorem fieldTail_refines {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) {j : ℕ} (hj : 3 ≤ j) (h7 : j ≤ 7) :
    ∃ p : (Negacyclic ℤ (towerDim j))[X], fieldTail f g j = limbCast (towerDim j) p ∧
      value limbBase p = localTail f g j ∧ p.degree < (tailTop j + 1 : ℕ) ∧
      ∀ t i, |Negacyclic.coefficients (towerDim_pos j) (p.coeff t) i| ≤ limbBase := by
  by_cases hs : j < 7
  · have h9 : j < 9 := hs.trans (by decide)
    have h6 : j ≤ 6 := by omega
    obtain ⟨tail, ht, htval, htdeg, htb⟩ := fieldTail_refines hcop hshort (j := j + 1)
      (by omega) (by omega)
    let A := negativeDigits f g j
    let B := tail.map (liftTowerOne h9)
    let P := A * B
    have hA : A.degree < (factorTop j + 1 : ℕ) := positions_degree _ _
    have hB : B.degree < (tailTop (j + 1) + 1 : ℕ) := Polynomial.degree_map_le.trans_lt htdeg
    have hd : P.degree < positionsAt j := degree_product_lt A B hA hB
    have hK : positionsAt j ≤ correctionModulus := by interval_cases j <;> decide +kernel
    have hcount : (towerDim j : ℤ) * (factorTop j + 1 : ℕ) ≤ 128 := by
      interval_cases j <;> decide +kernel
    have hl : tailTop j + (positionsAt j - tailTop j) = positionsAt j := by
      interval_cases j <;> decide +kernel
    have hp (t : ℕ) (i : Fin (towerDim j)) :
        |Negacyclic.coefficients (towerDim_pos j) (P.coeff t) i| ≤ 128 * limbBase ^ 2 := by
      have hBound (u : ℕ) (k : Fin (towerDim j)) :
          |Negacyclic.coefficients (towerDim_pos j) (B.coeff u) k| ≤ limbBase := by
        dsimp only [B, liftTowerOne]
        rw [coeff_map]
        exact Negacyclic.coeff_abs_bound_expandRing (towerDim_pos (j + 1)) (by decide)
          (towerDim_step h9) (towerDim_pos j) _ limbBase_pos.le (htb u) k
      apply (limbConvolution_bound (towerDim_pos j) A B hA limbBase_pos.le limbBase_pos.le
        (negativeDigits_bound hshort hj h7) hBound t i).trans
      calc
        _ = ((towerDim j : ℤ) * (factorTop j + 1 : ℕ)) * limbBase ^ 2 := by ring
        _ ≤ _ := mul_le_mul_of_nonneg_right hcount (sq_nonneg _)
    have hvalue : value limbBase P = localTail f g j := by
      change (A * B).eval _ = _
      rw [eval_mul, localTail, dite_eq_left hs]
      have hb : value limbBase B = liftTowerOne h9 (value limbBase tail) :=
        lift_value (towerDim_step h9) tail
      change value limbBase A * value limbBase B = _
      rw [negativeDigits_value _ _ (by omega), hb, htval]
    let p := normalizeInteger (towerDim_pos j) P (tailTop j) (positionsAt j - tailTop j)
    refine ⟨p, ?_, ?_, positions_degree _ _, ?_⟩
    · rw [fieldTail, dite_eq_left hs, ht]
      have hh : (limbCast (towerDim (j + 1)) tail).map (liftFieldOne h9) = limbCast (towerDim j) B :=
        lift_map_limbCast (towerDim_step h9) tail
      rw [hh]
      have hprod := fieldLimbProduct_cast (9 - j) (by omega) (positionsAt j) hK A B hd
      have hnormalized := congrArg (fun raw : (Negacyclic CorrectionField (towerDim j))[X] =>
        normalizeField (towerDim_pos j) raw (tailTop j) (positionsAt j - tailTop j)) hprod
      exact hnormalized.trans (normalizeField_eq (towerDim_pos j) P _ _ (fun t i _ => hp t i))
    · exact (normalizeInteger_value (towerDim_pos j) P _ _ (by rw [hl]; unfold positionsAt; omega)
        (hl.symm ▸ hd)).trans hvalue
    · apply normalizeInteger_digit_bound _ _ _ _ (by rw [hl]; unfold positionsAt; omega) (hl.symm ▸ hd)
      rw [hvalue]
      intro i
      exact (tailCoeff_widths hcop hshort hj h6 i).trans (by interval_cases j <;> decide +kernel)
  · have he : j = 7 := by omega
    subst j
    refine ⟨negativeDigits f g 7, ?_, ?_, positions_degree _ _, negativeDigits_bound hshort hj h7⟩
    · rw [fieldTail, dite_eq_right (by decide)]
    · rw [negativeDigits_value _ _ (by decide), localTail, dite_eq_right (by decide)]
termination_by 7 - j
decreasing_by omega

private def fieldEarlyProduct (f g F G : IntegralRing) : FieldRing :=
  (Finset.range 3).prod (fun j => reduceToField (liftedNegative f g j)) *
    reduceToField (projectionNumerator f g F G)

private theorem fieldEarlyProduct_cast (f g F G : IntegralRing) :
    fieldEarlyProduct f g F G = reduceToField (earlyProduct f g F G) := by
  rw [fieldEarlyProduct, earlyProduct, map_mul, map_prod, mul_comm]

def fieldRawProduct (f g F G : IntegralRing) : (FieldRing)[X] :=
  let tail := (fieldTail f g 3).map (Negacyclic.expandRing (A := CorrectionField)
    (towerDim_full (j := 3) (by decide)))
  fieldLimbProduct 9 le_rfl 28 (C (fieldEarlyProduct f g F G)) tail

theorem fieldRawProduct_refines {f g F G : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822)
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2) :
    ∃ raw : Fin 512 → ℕ → ℤ,
      (∀ i t, fieldCoeffs ((fieldRawProduct f g F G).coeff t) i = (raw i t : CorrectionField)) ∧
      (∀ i t, t < 28 → |raw i t| ≤ 512 * 768 * (2 : ℤ)^153 * limbBase) ∧
      (∀ i, radixValue limbBase (raw i) 28 = integralCoeffs (integralNumerator f g F G) i) := by
  obtain ⟨tail, ht, hval, hdeg, hb⟩ := fieldTail_refines hcop hshort (j := 3) le_rfl (by decide)
  let p := tail.map (liftTowerToFull (j := 3) (by decide))
  let a := C (earlyProduct f g F G)
  have ha : a.degree < (1 : ℕ) := degree_C_le.trans_lt (by decide)
  have hp : p.degree < (28 : ℕ) := Polynomial.degree_map_le.trans_lt hdeg
  have hprod : (a * p).degree < (28 : ℕ) := degree_product_lt (n := 0) (l := 27) a p ha hp
  have hmap : fieldRawProduct f g F G = limbCast 512 (a * p) := by
    rw [fieldRawProduct, fieldEarlyProduct_cast, ht, lift_map_limbCast (towerDim_full (by decide))]
    have hC : limbCast 512 a = C (reduceToField (earlyProduct f g F G)) := by
      change (C (earlyProduct f g F G)).map (ringCast 512) = _
      simp only [Polynomial.map_C, reduceToField]
    rw [← hC]
    exact fieldLimbProduct_cast 9 le_rfl 28 (by decide +kernel) a p hprod
  refine ⟨fun i t => integralCoeffs ((a * p).coeff t) i, fun i t => ?_, fun i t _ => ?_, fun i => ?_⟩
  · rw [hmap]
    change fieldCoeffs (((a * p).map (ringCast 512)).coeff t) i = _
    rw [Polynomial.coeff_map]
    exact fieldCoeffs_reduceToField ((a * p).coeff t) i
  · have hV := earlyProduct_bound hcop hshort hc
    have hbd (u : ℕ) (k : Fin 512) : |integralCoeffs (p.coeff u) k| ≤ limbBase := by
      dsimp only [p, liftTowerToFull]
      rw [coeff_map]
      exact Negacyclic.coeff_abs_bound_expandRing (towerDim_pos 3) (by decide) (towerDim_full (by decide))
        (by decide) _ limbBase_pos.le (hb u) k
    have ha' (u : ℕ) (k : Fin 512) : |integralCoeffs (a.coeff u) k| ≤ 768 * (2 : ℤ)^153 := by
      dsimp only [a]
      rw [coeff_C]
      split_ifs
      · exact hV k
      · simp
    simpa only [Nat.cast_one, one_mul, Nat.cast_ofNat, mul_assoc] using
      limbConvolution_bound (by decide : 0 < 512) a p ha (by positivity) limbBase_pos.le ha' hbd t i
  · have hv : radixValue limbBase (fun t => integralCoeffs ((a * p).coeff t) i) 28 =
        integralCoeffs (value limbBase (a * p)) i :=
      (coeff_value_sum (by decide : 0 < 512) limbBase (a * p) (by decide) hprod i).symm
    rw [hv]
    have h : value limbBase p = towerTail f g 3 := by
      have hv : value limbBase p = liftTowerToFull (j := 3) (by decide) (value limbBase tail) :=
        lift_value (towerDim_full (j := 3) (by decide)) tail
      rw [hv, hval, localTail_lift f g (j := 3) (by decide)]
    change integralCoeffs ((a * p).eval _) i = _
    rw [eval_mul, eval_C]
    change integralCoeffs (earlyProduct f g F G * value limbBase p) i = _
    rw [h, earlyProduct_mul_tail]

def splitFieldCompletion (f g F G : IntegralRing) : FieldRing × FieldRing :=
  let E := newtonReciprocal (gram f g) 27
  let raw := fieldRawProduct f g F G
  fieldCompletion (reduceToField f) (reduceToField g) (reduceToField F) (reduceToField G)
    (reduceToField E) (reduceToField (projectionNumerator f g F G))
    (fun i t => fieldCoeffs (raw.coeff t) i)
    (fun t => (lowDigit limbBase (realDenominator f g) t : CorrectionField))

/-- The field circuit returns the residues of the integer correction in Theorem 2. -/
theorem splitFieldCompletion_eq {f g F G : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g)
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2) :
    splitFieldCompletion f g F G =
      Prod.map reduceToField reduceToField (correctedCompletion f g F G) := by
  obtain ⟨raw, hr, hw, hval⟩ := fieldRawProduct_refines hcop hshort hc
  let E := newtonReciprocal (gram f g) 27
  have he := coefficient_error_of_spectral_residual hcop E F G hc
    (manuscript_reciprocal_eval_bound hcop hshort hortho)
  unfold splitFieldCompletion correctedCompletion
  have hraw : (fun i t => fieldCoeffs ((fieldRawProduct f g F G).coeff t) i) =
      (fun i t => (raw i t : CorrectionField)) := funext fun i => funext (hr i)
  simp only [hraw]
  exact fieldCompletion_eq hcop hshort E hc (fun i => (he i).le) raw hw hval

theorem CertifiedOpenings.fieldReduction_correct {f g : IntegralRing} (p : CertifiedOpenings f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g) :
    splitFieldCompletion f g p.reducedCompletion.1 p.reducedCompletion.2 =
      Prod.map reduceToField reduceToField p.integerCompletion :=
  splitFieldCompletion_eq p.coprime hshort hortho (p.reduced_center_bound hshort hortho)

/-- From the two finite masks and the checked public solve, the output of the
field correction represents the unique canonical integer solution. -/
theorem finiteMaskFieldCompletion_correct {f g : IntegralRing}
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g)
    (a b : FiniteMaskInput) (x y : IntegralRing)
    (h : x * (f * (finiteMask f g a).1 + g * (finiteMask f g a).2) +
      y * (f * (finiteMask f g b).1 + g * (finiteMask f g b).2) = 1)
    (hsize : coefficientL1 x + coefficientL1 y ≤ (2 : ℝ)^48) :
    let p := CertifiedOpenings.ofFiniteMasks hshort hortho a b x y h hsize
    let FG := p.reducedCompletion
    let C := p.integerCompletion
    splitFieldCompletion f g FG.1 FG.2 = Prod.map reduceToField reduceToField C ∧
      f * C.2 - g * C.1 = 12289 ∧ IsCanonical f g C.1 C.2 ∧
      ∀ C', f * C'.2 - g * C'.1 = 12289 → IsCanonical f g C'.1 C'.2 → C' = C := by
  intro p FG C
  exact ⟨p.fieldReduction_correct hshort hortho, p.integerCompletion_correct hshort hortho⟩

end

end LambeFormal
