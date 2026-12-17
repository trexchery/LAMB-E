import LambeFormal.NormTower
import Mathlib.RingTheory.RootsOfUnity.Complex
import Mathlib.Algebra.Polynomial.Degree.SmallDegree

/-! The real-subfield denominator used in the exact correction of Theorem 2. -/

open Polynomial
open scoped ComplexConjugate

set_option maxRecDepth 512

namespace LambeFormal

noncomputable section

def root1024 : ℂ := Complex.exp (2 * Real.pi * Complex.I / (1024 : ℂ))

theorem root1024_primitive : IsPrimitiveRoot root1024 1024 :=
  Complex.isPrimitiveRoot_exp 1024 (by decide)

theorem root1024_pow512 : root1024 ^ 512 = -1 :=
  (root1024_primitive.pow (by decide) (by decide : 1024 = 512 * 2)).eq_neg_one_of_two_right

theorem root1024_pow4_primitive : IsPrimitiveRoot (root1024 ^ 4) 256 :=
  root1024_primitive.pow (by decide) (by decide)

theorem root1024_pow2_primitive : IsPrimitiveRoot (root1024 ^ 2) 512 :=
  root1024_primitive.pow (by decide) (by decide)

def rootInHalf (i : ℕ) : ℂ := root1024 * (root1024 ^ 4) ^ i

theorem rootInHalf_pow512 (i : ℕ) : rootInHalf i ^ 512 = -1 := by
  have h : (root1024 ^ 4) ^ 512 = 1 :=
    (root1024_pow4_primitive.pow_eq_one_iff_dvd _).2 (by decide)
  rw [rootInHalf, mul_pow, root1024_pow512, pow_right_comm _ i 512, h, one_pow, mul_one]

def integralEval {z : ℂ} (hz : z ^ 512 = -1) : IntegralRing →+* ℂ :=
  Negacyclic.evaluate (Int.castRingHom ℂ) z hz

theorem norm_of_negacyclic_root {n : ℕ} {z : ℂ} (hn : 0 < n) (hz : z ^ n = -1) :
    ‖z‖ = 1 := by
  apply Complex.norm_eq_one_of_pow_eq_one (n := n * 2) _ (by omega)
  rw [pow_mul, hz, neg_one_sq]

theorem neg_pow_pred_eq_conj {n : ℕ} {z : ℂ} (hn : 0 < n) (hz : z ^ n = -1) :
    -z ^ (n - 1) = conj z := by
  have hz0 : z ≠ 0 := by
    intro h
    subst z
    simp [zero_pow hn.ne'] at hz
  apply mul_left_cancel₀ hz0
  rw [Negacyclic.mul_neg_pow_pred hz hn, Complex.mul_conj',
    norm_of_negacyclic_root hn hz]
  simp

theorem integralEval_adjoint {z : ℂ} (hz : z ^ 512 = -1) (a : IntegralRing) :
    integralEval hz (Negacyclic.adjoint (by decide) a) = conj (integralEval hz a) := by
  have h : (integralEval hz).comp (Negacyclic.adjoint (by decide)) =
      (starRingEnd ℂ).comp (integralEval hz) := by
    apply AdjoinRoot.ringHom_ext
    · ext x
      simp [integralEval]
    · simp [integralEval, RingHom.comp_apply, neg_pow_pred_eq_conj (by decide) hz]
  exact DFunLike.congr_fun h a

def gram (f g : IntegralRing) : IntegralRing :=
  f * Negacyclic.adjoint (by decide) f + g * Negacyclic.adjoint (by decide) g

def gramValue {z : ℂ} (hz : z ^ 512 = -1) (f g : IntegralRing) : ℝ :=
  ‖integralEval hz f‖ ^ 2 + ‖integralEval hz g‖ ^ 2

theorem integralEval_gram {z : ℂ} (hz : z ^ 512 = -1) (f g : IntegralRing) :
    integralEval hz (gram f g) = (gramValue hz f g : ℂ) := by
  simp [gram, gramValue, integralEval_adjoint, Complex.mul_conj', Complex.ofReal_add]

theorem gramValue_pos {z : ℂ} (hz : z ^ 512 = -1) {f g : IntegralRing}
    (hcop : IsCoprime f g) : 0 < gramValue hz f g := by
  obtain ⟨u, v, huv⟩ := hcop
  have h := congrArg (integralEval hz) huv
  simp only [map_add, map_mul, map_one] at h
  by_cases hf : integralEval hz f = 0
  · have hg : integralEval hz g ≠ 0 := by
      intro hg
      simp [hf, hg] at h
    exact add_pos_of_nonneg_of_pos (sq_nonneg _) (pow_pos (norm_pos_iff.mpr hg) _)
  · exact add_pos_of_pos_of_nonneg (pow_pos (norm_pos_iff.mpr hf) _) (sq_nonneg _)

def gramPolynomial (f g : IntegralRing) : ℤ[X] :=
  Negacyclic.representative (by decide) (gram f g)

theorem gramPolynomial_eval {z : ℂ} (hz : z ^ 512 = -1) (f g : IntegralRing) :
    (gramPolynomial f g).eval₂ (Int.castRingHom ℂ) z = (gramValue hz f g : ℂ) := by
  calc
    _ = integralEval hz (AdjoinRoot.mk (negacyclicModulus ℤ 512) (gramPolynomial f g)) :=
      (Negacyclic.evaluate_mk _ _ _ _).symm
    _ = _ := by simpa only [gramPolynomial, Negacyclic.mk_representative] using
      integralEval_gram hz f g

def realDenominator (f g : IntegralRing) : ℤ :=
  (normTower 9 (gramPolynomial f g) 8).coeff 0

theorem gram_eighth_eval (f g : IntegralRing) :
    (normTower 9 (gramPolynomial f g) 8).eval₂ (Int.castRingHom ℂ) (root1024 ^ 256) =
      ((∏ i ∈ Finset.range 256, gramValue (rootInHalf_pow512 i) f g : ℝ) : ℂ) := by
  calc
    _ = ∏ i ∈ Finset.range 256, (gramPolynomial f g).eval₂ (Int.castRingHom ℂ) (rootInHalf i) :=
      normTower_eval_prod (Int.castRingHom ℂ) (gramPolynomial f g) 9 8
        (by decide) root1024_pow512 root1024_pow4_primitive
    _ = _ := by
      rw [Complex.ofReal_prod]
      exact Finset.prod_congr rfl fun i _ => gramPolynomial_eval (rootInHalf_pow512 i) f g

/-- The eighth reduced polynomial is scalar before substituting it back into the
degree-512 ring. For a generating pair this scalar is positive. -/
theorem gram_eighth_scalar (f g : IntegralRing) :
    normTower 9 (gramPolynomial f g) 8 = C (realDenominator f g) := by
  let P := normTower 9 (gramPolynomial f g) 8
  have hd : P.degree < (2 : ℕ) := normTower_succ_degree_lt (k := 9) (gramPolynomial f g) 7
  have hform : P = C (P.coeff 1) * X + C (P.coeff 0) := by
    apply eq_X_add_C_of_degree_le_one
    by_cases hP : P = 0
    · simp [hP]
    · have hnat : P.natDegree < (2 : ℕ) := (natDegree_lt_iff_degree_lt hP).mpr hd
      have hle : P.natDegree ≤ (1 : ℕ) := Nat.le_of_lt_succ hnat
      apply degree_le_natDegree.trans
      change (P.natDegree : WithBot ℕ) ≤ ((1 : ℕ) : WithBot ℕ)
      exact WithBot.coe_le_coe.mpr hle
  have h := gram_eighth_eval f g
  change P.eval₂ _ _ = _ at h
  rw [hform] at h
  have him := congrArg Complex.im h
  have hz : (root1024 ^ 256 : ℂ) ^ 2 = Complex.I ^ 2 := by
    rw [← pow_mul, show (256 : ℕ) * 2 = 512 by decide, root1024_pow512, Complex.I_sq]
  have hne : (root1024 ^ 256 : ℂ).im ≠ 0 := by
    rcases sq_eq_sq_iff_eq_or_eq_neg.mp hz with hI | hI <;> simp [hI]
  have hmul : (P.coeff 1 : ℝ) * (root1024 ^ 256 : ℂ).im = 0 := by
    simpa only [eval₂_add, eval₂_mul, eval₂_C, eval₂_X, Int.coe_castRingHom,
      Complex.add_im, Complex.mul_im, Complex.intCast_re, Complex.intCast_im,
      Complex.ofReal_im, zero_mul, add_zero] using him
  have hcoeff : P.coeff 1 = 0 := by
    exact_mod_cast (mul_eq_zero.mp hmul).resolve_right hne
  change P = C (P.coeff 0)
  simpa [hcoeff] using hform

theorem realDenominator_product (f g : IntegralRing) :
    (realDenominator f g : ℝ) = ∏ i ∈ Finset.range 256, gramValue (rootInHalf_pow512 i) f g := by
  have h := gram_eighth_eval f g
  rw [gram_eighth_scalar] at h
  simpa only [eval₂_C, Int.coe_castRingHom, Complex.intCast_re, Complex.ofReal_re] using
    congrArg Complex.re h

set_option maxRecDepth 4096 in
theorem realDenominator_pos {f g : IntegralRing} (hcop : IsCoprime f g) :
    0 < realDenominator f g := by
  have hprod (m : ℕ) : 0 < ∏ i ∈ Finset.range m, gramValue (rootInHalf_pow512 i) f g := by
    induction m with
    | zero => simp
    | succ m ih =>
      rw [Finset.prod_range_succ]
      exact mul_pos ih (gramValue_pos (rootInHalf_pow512 m) hcop)
  have transfer (m : ℕ)
      (he : (realDenominator f g : ℝ) =
        ∏ i ∈ Finset.range m, gramValue (rootInHalf_pow512 i) f g) :
      0 < (realDenominator f g : ℝ) :=
    (hprod m).trans_eq he.symm
  exact_mod_cast transfer 256 (realDenominator_product f g)

theorem gram_ninth_square (f g : IntegralRing) :
    normTower 9 (gramPolynomial f g) 9 = C (realDenominator f g ^ 2) := by
  have heven (a : ℤ) : evenPart (C a) = C a := by
    ext i
    rw [coeff_evenPart, coeff_C, coeff_C]
    by_cases hi : i = 0
    · simp [hi]
    · rw [ite_eq_right hi, ite_eq_right (by omega : 2 * i ≠ 0)]
  have hodd (a : ℤ) : oddPart (C a) = 0 := by
    ext i
    rw [coeff_oddPart, coeff_C, coeff_zero, ite_eq_right (by omega : 2 * i + 1 ≠ 0)]
  rw [show (9 : ℕ) = 8 + 1 by decide, normTower, gram_eighth_scalar,
    normStep, heven, hodd, zero_pow (by decide : (2 : ℕ) ≠ 0), mul_zero, sub_zero, ← map_pow]
  apply (modByMonic_eq_self_iff (Negacyclic.modulus_monic (by decide))).mpr
  rw [show (2 : ℕ) ^ ((8 + 1) - (8 + 1)) = 1 by decide]
  rw [show negacyclicModulus ℤ 1 = (X : ℤ[X]) + C 1 by simp [negacyclicModulus],
    degree_X_add_C]
  exact degree_C_le.trans_lt (by decide)

def gramComplement (f g : IntegralRing) : IntegralRing :=
  ∏ j ∈ Finset.range 8,
    (normTower 9 (gramPolynomial f g) j).eval₂ (AdjoinRoot.of (negacyclicModulus ℤ 512))
      (-(Negacyclic.generator ℤ 512 ^ (2 ^ j)))

/-- The eight omitted-sign factors multiply the Gram polynomial to the real denominator. -/
theorem gram_mul_complement (f g : IntegralRing) :
    gram f g * gramComplement f g = AdjoinRoot.of (negacyclicModulus ℤ 512) (realDenominator f g) := by
  have h := normTower_eval_mul_complement (AdjoinRoot.of (negacyclicModulus ℤ 512))
    (gramPolynomial f g) 9 8 (by decide) (Negacyclic.generator_pow (A := ℤ) (n := 512))
  rw [gram_eighth_scalar, eval₂_C] at h
  change _ = Polynomial.aeval (Negacyclic.generator ℤ 512) (gramPolynomial f g) *
    gramComplement f g at h
  rw [AdjoinRoot.aeval_eq, gramPolynomial, Negacyclic.mk_representative] at h
  exact h.symm

end

end LambeFormal
