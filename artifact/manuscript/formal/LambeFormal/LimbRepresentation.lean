import LambeFormal.FieldCarries
import LambeFormal.LimbConvolution

/-! Bounded limb representations and their normalization over the correction field. -/

open Polynomial

namespace LambeFormal

noncomputable section

namespace LimbRepresentation

variable {A : Type*} [CommRing A]

def positions (k : ℕ) (v : ℕ → A) : A[X] := ∑ t ∈ Finset.range k, monomial t (v t)

theorem positions_coeff (k : ℕ) (v : ℕ → A) (t : ℕ) :
    (positions k v).coeff t = if t < k then v t else 0 := by
  change lcoeff A t (positions k v) = _
  rw [positions, map_sum]
  simp only [lcoeff_apply, coeff_monomial_apply, Finset.sum_ite_eq', Finset.mem_range]

theorem positions_degree (k : ℕ) (v : ℕ → A) : (positions k v).degree < k := by
  apply (degree_lt_iff_coeff_zero _ _).mpr
  intro t ht
  rw [positions_coeff, ite_eq_right (not_lt.mpr ht)]

variable {m : ℕ}

abbrev value (B : A) (p : (Negacyclic A m)[X]) : Negacyclic A m :=
  p.eval (AdjoinRoot.of (negacyclicModulus A m) B)

theorem coeff_value_sum [Nontrivial A] (hm : 0 < m) (B : A) (p : (Negacyclic A m)[X])
    {k : ℕ} (hk : 0 < k) (h : p.degree < k) (i : Fin m) :
    Negacyclic.coefficients hm (value B p) i =
      ∑ t ∈ Finset.range k, Negacyclic.coefficients hm (p.coeff t) i * B ^ t := by
  have hd : p.natDegree < k := by
    by_cases hp : p = 0
    · simpa [hp] using hk
    · exact (natDegree_lt_iff_degree_lt hp).mpr h
  rw [value, eval_eq_sum_range' hd, map_sum, Finset.sum_apply]
  apply Finset.sum_congr rfl
  intro t _
  rw [← map_pow, mul_comm, ← AdjoinRoot.algebraMap_eq, ← Algebra.smul_def, map_smul,
    Pi.smul_apply, smul_eq_mul, mul_comm]

theorem value_positions [Nontrivial A] (hm : 0 < m) (B : A) (k : ℕ) (v : ℕ → Negacyclic A m)
    (i : Fin m) : Negacyclic.coefficients hm (value B (positions k v)) i =
      ∑ t ∈ Finset.range k, Negacyclic.coefficients hm (v t) i * B ^ t := by
  rw [positions, value, eval_finsetSum, map_sum, Finset.sum_apply]
  apply Finset.sum_congr rfl
  intro t _
  rw [eval_monomial, ← map_pow, mul_comm, ← AdjoinRoot.algebraMap_eq, ← Algebra.smul_def,
    map_smul, Pi.smul_apply, smul_eq_mul, mul_comm]

def encode (hm : 0 < m) (x : Negacyclic ℤ m) (n : ℕ) : (Negacyclic ℤ m)[X] :=
  positions (n + 1) fun t => (Negacyclic.coefficients hm).symm fun i =>
    signedDigit limbBase (Negacyclic.coefficients hm x i) n t

theorem encode_value (hm : 0 < m) (x : Negacyclic ℤ m) (n : ℕ) :
    value limbBase (encode hm x n) = x := by
  apply (Negacyclic.coefficients hm).injective
  funext i
  simp only [encode, value_positions hm limbBase, LinearEquiv.apply_symm_apply]
  exact signedDigits_value limbBase_pos _ _

theorem encode_degree (hm : 0 < m) (x : Negacyclic ℤ m) (n : ℕ) :
    (encode hm x n).degree < (n + 1 : ℕ) := positions_degree _ _

theorem encode_bound (hm : 0 < m) (x : Negacyclic ℤ m) (n : ℕ)
    (hx : ∀ i, |Negacyclic.coefficients hm x i| < limbBase ^ (n + 1)) (t : ℕ) (i : Fin m) :
    |Negacyclic.coefficients hm ((encode hm x n).coeff t) i| ≤ limbBase := by
  rw [encode, positions_coeff]
  split_ifs
  · simp only [LinearEquiv.apply_symm_apply]
    exact signedDigit_abs_le limbBase_pos (hx i) _
  · simpa using limbBase_pos.le

abbrev ringCast (m : ℕ) : Negacyclic ℤ m →+* Negacyclic CorrectionField m :=
  Negacyclic.changeCoeffs (Int.castRingHom CorrectionField) m

abbrev limbCast (m : ℕ) : (Negacyclic ℤ m)[X] →+* (Negacyclic CorrectionField m)[X] :=
  Polynomial.mapRingHom (ringCast m)

def normalizeInteger (hm : 0 < m) (p : (Negacyclic ℤ m)[X]) (n l : ℕ) : (Negacyclic ℤ m)[X] :=
  positions (n + 1) fun t => (Negacyclic.coefficients hm).symm fun i =>
    let v j := Negacyclic.coefficients hm (p.coeff j) i
    if t < n then carriedDigit limbBase v t else foldedTop limbBase v n l

def normalizeField (hm : 0 < m) (p : (Negacyclic CorrectionField m)[X]) (n l : ℕ) :
    (Negacyclic CorrectionField m)[X] :=
  positions (n + 1) fun t => (Negacyclic.coefficients hm).symm fun i =>
    let v j := Negacyclic.coefficients hm (p.coeff j) i
    if t < n then fieldDigit limbBase v t else fieldFold limbBase v n l

theorem normalizeInteger_value (hm : 0 < m) (p : (Negacyclic ℤ m)[X]) (n l : ℕ)
    (hpos : 0 < n + l) (hd : p.degree < (n + l : ℕ)) :
    value limbBase (normalizeInteger hm p n l) = value limbBase p := by
  apply (Negacyclic.coefficients hm).injective
  funext i
  simp only [normalizeInteger, value_positions hm limbBase, LinearEquiv.apply_symm_apply,
    coeff_value_sum hm limbBase p hpos hd]
  let v := fun j => Negacyclic.coefficients hm (p.coeff j) i
  change radixValue limbBase (fun t => if t < n then carriedDigit limbBase v t else
    foldedTop limbBase v n l) (n + 1) = radixValue limbBase v (n + l)
  rw [radixValue_succ, ite_eq_right (Nat.lt_irrefl n), fold_preserves_value, carries_preserve_value limbBase v n]
  have h : radixValue limbBase (fun t => if t < n then carriedDigit limbBase v t else
      foldedTop limbBase v n l) n = radixValue limbBase (carriedDigit limbBase v) n := by
    apply Finset.sum_congr rfl
    intro t ht
    simp only [ite_eq_left (Finset.mem_range.mp ht)]
  rw [h, foldedTop]
  ring

theorem normalizeInteger_digit_bound (hm : 0 < m) (p : (Negacyclic ℤ m)[X]) (n l : ℕ)
    (hpos : 0 < n + l) (hd : p.degree < (n + l : ℕ))
    (h : ∀ i, |Negacyclic.coefficients hm (value limbBase p) i| < limbBase ^ (n + 1))
    (t : ℕ) (i : Fin m) :
    |Negacyclic.coefficients hm ((normalizeInteger hm p n l).coeff t) i| ≤ limbBase := by
  rw [normalizeInteger, positions_coeff]
  by_cases ht : t < n + 1
  · rw [ite_eq_left ht, LinearEquiv.apply_symm_apply]
    split_ifs with hlow
    · rw [carriedDigit, abs_of_nonneg (Int.emod_nonneg _ limbBase_pos.ne')]
      exact (Int.emod_lt_of_pos _ limbBase_pos).le
    · rw [foldedTop_eq_div limbBase_pos]
      apply floor_abs_le (pow_pos limbBase_pos _)
      rw [← pow_succ]
      have hi := h i
      rw [coeff_value_sum hm limbBase p hpos hd] at hi
      exact hi
  · rw [ite_eq_right ht, map_zero, Pi.zero_apply, abs_zero]
    exact limbBase_pos.le

theorem normalizeField_eq (hm : 0 < m) (p : (Negacyclic ℤ m)[X]) (n l : ℕ)
    (hpos : ∀ t i, t < n → |Negacyclic.coefficients hm (p.coeff t) i| ≤ 128 * limbBase ^ 2) :
    normalizeField hm (limbCast m p) n l = limbCast m (normalizeInteger hm p n l) := by
  apply AddMonoidAlgebra.ext
  apply Finsupp.ext
  intro t
  change (normalizeField hm (p.map (ringCast m)) n l).coeff t =
    ((normalizeInteger hm p n l).map (ringCast m)).coeff t
  rw [normalizeField, normalizeInteger, coeff_map, positions_coeff, positions_coeff]
  by_cases ht : t < n + 1
  · rw [ite_eq_left ht, ite_eq_left ht]
    apply (Negacyclic.coefficients hm).injective
    funext i
    simp only [LinearEquiv.apply_symm_apply, Negacyclic.coefficients_changeCoeffs,
      Int.coe_castRingHom, coeff_map]
    let v := fun j => Negacyclic.coefficients hm (p.coeff j) i
    have hc (j : ℕ) (hj : j < n) : |v j + carryInto limbBase v j| < (2 : ℤ)^400 :=
      ((tail_carry_ranges v n (fun j hj' => hpos j i hj')).2 j hj).trans (by decide +kernel)
    split_ifs with hlow
    · exact fieldDigit_eq limbBase v t (fun j hj => hc j ((Nat.lt_succ_iff.mp hj).trans_lt hlow))
    · exact fieldFold_eq limbBase v n l hc
  · simp only [ite_eq_right ht, map_zero]

end LimbRepresentation

end

end LambeFormal
