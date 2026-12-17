import LambeClosure.RingMask
import LambeFormal.ResultantEmbeddings
import Mathlib.LinearAlgebra.Vandermonde

/-! Identification of the lattice determinant with the checked norm descent. -/

namespace LambeClosure

open Finset LambeFormal

noncomputable section

set_option maxRecDepth 4096

private abbrev embedding (i : Fin 512) : IntegralRing →+* ℂ :=
  integralEval (negacyclicRoot_pow512 i)

private theorem embedding_coefficients (i : Fin 512) (a : IntegralRing) :
    embedding i a = ∑ k : Fin 512, (integralCoeffs a k : ℂ) * negacyclicRoot i ^ (k : ℕ) :=
  evaluate_eq_coeff_sum (negacyclicRoot_pow512 i) (Int.castRingHom ℂ) a

private theorem embedding_basis (i j : Fin 512) :
    embedding i (maskCoefficientBasis j) = negacyclicRoot i ^ (j : ℕ) := by
  rw [embedding_coefficients]
  simp only [maskCoefficientBasis, Module.Basis.coe_ofEquivFun,
    LinearEquiv.apply_symm_apply, Pi.single_apply]
  calc
    _ = ∑ k : Fin 512, if k = j then negacyclicRoot i ^ (k : ℕ) else 0 := by
      apply Finset.sum_congr rfl
      intro k _
      split_ifs <;> simp
    _ = _ := by simp

private theorem norm_eq_embedding_product (a : IntegralRing) :
    (Algebra.norm ℤ a : ℂ) = ∏ i : Fin 512, embedding i a := by
  let B := Algebra.leftMulMatrix maskCoefficientBasis a
  let BC := B.map (Int.castRingHom ℂ)
  let V := Matrix.vandermonde (fun i : Fin 512 => negacyclicRoot i)
  have h : V * BC = Matrix.diagonal (fun i => embedding i a) * V := by
    ext i j
    rw [Matrix.diagonal_mul, Matrix.mul_apply]
    calc
      _ = embedding i (a * maskCoefficientBasis j) := by
        rw [embedding_coefficients]
        apply Finset.sum_congr rfl
        intro k _
        simp only [V, Matrix.vandermonde_apply, BC, B, Matrix.map_apply,
          Algebra.leftMulMatrix_apply, LinearMap.toMatrix_apply, Algebra.coe_lmul_eq_mul,
          maskCoefficientBasis, Module.Basis.ofEquivFun_repr_apply]
        exact mul_comm _ _
      _ = _ := by
        rw [map_mul, embedding_basis]
        rfl
  have hdet := congrArg Matrix.det h
  rw [Matrix.det_mul, Matrix.det_mul, Matrix.det_diagonal, mul_comm V.det] at hdet
  have hV : V.det ≠ 0 := Matrix.det_vandermonde_ne_zero_iff.mpr negacyclicRoot_injective
  have hBC : BC.det = ∏ i : Fin 512, embedding i a := mul_right_cancel₀ hV hdet
  rw [Algebra.norm_eq_matrix_det maskCoefficientBasis]
  exact ((Int.castRingHom ℂ).map_det B).trans hBC

/-- The algebra norm used for the quotient count is the integer produced
by Sol's checked norm descent. -/
theorem ring_norm_eq_resultant (a : IntegralRing) :
    Algebra.norm ℤ a = resultant a := by
  have h := (norm_eq_embedding_product a).trans (resultant_eq_embedding_product a).symm
  exact_mod_cast h

private theorem finite_prod_pos {ι : Type*} [Fintype ι] (a : ι → ℝ)
    (ha : ∀ i, 0 < a i) : 0 < ∏ i, a i :=
  Finset.prod_pos (fun i _ => ha i)

theorem gram_resultant_pos (f g : IntegralRing) (hcop : IsCoprime f g) :
    0 < resultant (gram f g) := by
  have h := resultant_eq_embedding_product (gram f g)
  simp only [integralEval_gram, ← Complex.ofReal_prod] at h
  have hreal := congrArg Complex.re h
  let values (i : Fin 512) := gramValue (negacyclicRoot_pow512 i) f g
  have hv (i : Fin 512) : 0 < values i :=
    @gramValue_pos (negacyclicRoot i) (negacyclicRoot_pow512 i) f g hcop
  have hr := finite_prod_pos values hv
  change (resultant (gram f g) : ℝ) =
    ∏ i : Fin 512, gramValue (negacyclicRoot_pow512 i) f g at hreal
  have hpos : (0 : ℝ) < (resultant (gram f g) : ℝ) := by
    rw [hreal]
    exact hr
  exact_mod_cast hpos

theorem ringMask_cell_card_resultant (f g u v : IntegralRing) (bezout : f * u + g * v = 1)
    (τ : MaskIndex → ℝ) :
    (Nat.card ((ringMaskGeometry f g u v bezout).Cell τ) : ℤ) = resultant (gram f g) := by
  rw [ringMask_cell_card, ring_norm_eq_resultant, Int.natAbs_of_nonneg]
  exact (gram_resultant_pos f g ⟨u, v, by simpa only [mul_comm u f, mul_comm v g] using bezout⟩).le

end

end LambeClosure
