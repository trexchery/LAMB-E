import LambeFormal.RealNorm
import LambeFormal.NtruCanonical

/-! Canonical NTRU completion in the concrete ring, including both half-integer ties. -/

open Polynomial

namespace LambeFormal

noncomputable section

abbrev integralCoeffs : IntegralRing ≃ₗ[ℤ] (Fin 512 → ℤ) :=
  Negacyclic.coefficients (by decide)

abbrev rationalCoeffs : RationalRing ≃ₗ[ℚ] (Fin 512 → ℚ) :=
  Negacyclic.coefficients (by decide)

@[simp] theorem rationalCoeffs_rationalize (a : IntegralRing) (i : Fin 512) :
    rationalCoeffs (rationalize a) i = (integralCoeffs a i : ℚ) :=
  Negacyclic.coefficients_changeCoeffs (Int.castRingHom ℚ) (by decide) a i

def projectionNumerator (f g F G : IntegralRing) : IntegralRing :=
  F * Negacyclic.adjoint (by decide) f + G * Negacyclic.adjoint (by decide) g

def center (f g F G : IntegralRing) : RationalRing :=
  rationalize (projectionNumerator f g F G) / rationalize (gram f g)

def IsCanonical (f g F G : IntegralRing) : Prop :=
  ∀ i, -(1 / 2 : ℚ) ≤ rationalCoeffs (center f g F G) i ∧
    rationalCoeffs (center f g F G) i < 1 / 2

theorem gram_ne_zero {f g : IntegralRing} (hcop : IsCoprime f g) : gram f g ≠ 0 := by
  intro h
  have he := integralEval_gram root1024_pow512 f g
  rw [h, map_zero] at he
  exact (ne_of_gt (gramValue_pos root1024_pow512 hcop))
    (by simpa using (congrArg Complex.re he).symm)

theorem rationalize_gram_ne_zero {f g : IntegralRing} (hcop : IsCoprime f g) :
    rationalize (gram f g) ≠ 0 := fun h =>
  gram_ne_zero hcop (rationalize_injective (h.trans rationalize.map_zero.symm))

theorem center_add_offset {f g : IntegralRing} (hcop : IsCoprime f g)
    (F G k : IntegralRing) :
    center f g (F + k * f) (G + k * g) = center f g F G + rationalize k := by
  have hU : projectionNumerator f g (F + k * f) (G + k * g) =
      projectionNumerator f g F G + k * gram f g := by
    unfold projectionNumerator gram
    ring
  rw [center, hU, map_add, map_mul, add_div, mul_div_cancel_right₀ _ (rationalize_gram_ne_zero hcop)]
  rfl

theorem center_sub_offset {f g : IntegralRing} (hcop : IsCoprime f g)
    (F G k : IntegralRing) :
    center f g (F - k * f) (G - k * g) = center f g F G - rationalize k := by
  simpa only [sub_eq_add_neg, neg_mul, map_neg] using center_add_offset hcop F G (-k)

/-- The public Bézout identity describes the entire affine lattice of solutions. -/
theorem ntru_offset_of_two_solutions {f g F G F' G' q : IntegralRing}
    (hcop : IsCoprime f g) (h : f * G - g * F = q) (h' : f * G' - g * F' = q) :
    ∃ k : IntegralRing, F' = F + k * f ∧ G' = G + k * g := by
  obtain ⟨u, v, huv⟩ := hcop
  have hdiff : f * (G' - G) - g * (F' - F) = 0 := by linear_combination h' - h
  refine ⟨u * (F' - F) + v * (G' - G), ?_, ?_⟩
  · linear_combination -(F' - F) * huv - v * hdiff
  · linear_combination -(G' - G) * huv + u * hdiff

theorem canonical_solution_unique {f g F G F' G' q : IntegralRing}
    (hcop : IsCoprime f g) (h : f * G - g * F = q) (h' : f * G' - g * F' = q)
    (hcan : IsCanonical f g F G) (hcan' : IsCanonical f g F' G') :
    (F', G') = (F, G) := by
  obtain ⟨k, rfl, rfl⟩ := ntru_offset_of_two_solutions hcop h h'
  have hoff (i : Fin 512) : -(1 / 2 : ℚ) ≤ rationalCoeffs (center f g F G) i -
      (integralCoeffs (-k) i : ℚ) ∧ rationalCoeffs (center f g F G) i -
      (integralCoeffs (-k) i : ℚ) < 1 / 2 := by
    have hcell := hcan' i
    rw [center_add_offset hcop] at hcell
    simp only [map_add, Pi.add_apply, rationalCoeffs_rationalize] at hcell
    simpa only [map_neg, Pi.neg_apply, Int.cast_neg, sub_neg_eq_add] using hcell
  have hzero (i : Fin 512) : -(1 / 2 : ℚ) ≤ rationalCoeffs (center f g F G) i -
      (integralCoeffs 0 i : ℚ) ∧ rationalCoeffs (center f g F G) i -
      (integralCoeffs 0 i : ℚ) < 1 / 2 := by
    simpa using hcan i
  have hk : -k = 0 := integralCoeffs.injective
    (at_most_one_canonical_offset _ _ _ hoff hzero)
  simp [neg_eq_zero.mp hk]

def roundingOffset (c : RationalRing) : IntegralRing :=
  integralCoeffs.symm (fun i => rnd (rationalCoeffs c i))

theorem roundingOffset_makes_canonical {f g : IntegralRing} (hcop : IsCoprime f g)
    (F G : IntegralRing) :
    let k := roundingOffset (center f g F G)
    IsCanonical f g (F - k * f) (G - k * g) := by
  intro k i
  simp only [center_sub_offset hcop, map_sub, Pi.sub_apply, rationalCoeffs_rationalize]
  have hk : integralCoeffs k i = rnd (rationalCoeffs (center f g F G) i) := by
    simp only [k, roundingOffset, LinearEquiv.apply_symm_apply]
  rw [hk]
  have hr := Int.floor_eq_iff.mp (rfl : rnd (rationalCoeffs (center f g F G) i) =
    ⌊rationalCoeffs (center f g F G) i + 1 / 2⌋).symm
  exact ⟨by linarith [hr.1], by linarith [hr.2]⟩

/-- The unique canonical completion promised in Section 2 for a generating pair. -/
theorem canonical_completion_existsUnique {f g : IntegralRing} (hcop : IsCoprime f g)
    (q : ℤ) :
    ∃! P : IntegralRing × IntegralRing,
      f * P.2 - g * P.1 = (q : IntegralRing) ∧ IsCanonical f g P.1 P.2 := by
  have hbez := hcop
  obtain ⟨u, v, huv⟩ := hbez
  let F : IntegralRing := -(q : IntegralRing) * v
  let G : IntegralRing := (q : IntegralRing) * u
  have h : f * G - g * F = (q : IntegralRing) := by
    dsimp [F, G]
    linear_combination (q : IntegralRing) * huv
  let k := roundingOffset (center f g F G)
  have hntru := Wings.reduce_keeps_ntru f g F G k (q : IntegralRing) h
  have hcan : IsCanonical f g (F - k * f) (G - k * g) :=
    roundingOffset_makes_canonical hcop F G
  refine ⟨(F - k * f, G - k * g), ⟨hntru, hcan⟩, ?_⟩
  rintro ⟨F', G'⟩ ⟨h', hcan'⟩
  exact canonical_solution_unique hcop hntru h' hcan hcan'

def integralNumerator (f g F G : IntegralRing) : IntegralRing :=
  projectionNumerator f g F G * gramComplement f g

/-- The numerator computed with the eight complementary factors is precisely `H c`. -/
theorem integralNumerator_eq_smul_center {f g : IntegralRing} (hcop : IsCoprime f g)
    (F G : IntegralRing) :
    rationalize (integralNumerator f g F G) = (realDenominator f g : ℚ) • center f g F G := by
  have h := congrArg rationalize (gram_mul_complement f g)
  have hc : AdjoinRoot.of (negacyclicModulus ℤ 512) (realDenominator f g) =
      (realDenominator f g : IntegralRing) :=
    (map_intCast (AdjoinRoot.of (negacyclicModulus ℤ 512)) _)
  rw [hc, map_mul, map_intCast] at h
  have hd := rationalize_gram_ne_zero hcop
  rw [integralNumerator, map_mul, Algebra.smul_def, map_intCast,
    center, ← mul_div_assoc]
  apply (eq_div_iff hd).2
  rw [← h]
  ring

theorem integralNumerator_coeff_div {f g : IntegralRing} (hcop : IsCoprime f g)
    (F G : IntegralRing) (i : Fin 512) :
    (integralCoeffs (integralNumerator f g F G) i : ℚ) / (realDenominator f g : ℚ) =
      rationalCoeffs (center f g F G) i := by
  apply (div_eq_iff (by exact_mod_cast (realDenominator_pos hcop).ne')).2
  have h := congrArg (fun a : RationalRing => rationalCoeffs a i)
    (integralNumerator_eq_smul_center hcop F G)
  simpa only [rationalCoeffs_rationalize, map_smul, Pi.smul_apply, smul_eq_mul, mul_comm] using h

end

end LambeFormal
