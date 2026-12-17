import LambeFormal.RealNorm
import Mathlib.Algebra.Ring.GeomSum

/-! Fourier inversion and Parseval in the manuscript's coefficient basis. -/

open Polynomial
open scoped ComplexConjugate

namespace LambeFormal

noncomputable section

def negacyclicRoot (i : ℕ) : ℂ := root1024 * (root1024 ^ 2) ^ i

theorem negacyclicRoot_pow512 (i : ℕ) : negacyclicRoot i ^ 512 = -1 := by
  rw [negacyclicRoot, mul_pow, root1024_pow512, pow_right_comm _ i 512,
    root1024_pow2_primitive.pow_eq_one, one_pow, mul_one]

theorem negacyclicRoot_mul_conj (i : ℕ) : negacyclicRoot i * conj (negacyclicRoot i) = 1 := by
  rw [Complex.mul_conj', norm_of_negacyclic_root (by decide) (negacyclicRoot_pow512 i)]
  simp

private theorem sum_root_powers_eq_zero {d : ℕ} (hd : d ≠ 0) (hsmall : d < 512) :
    ∑ i : Fin 512, negacyclicRoot i ^ d = 0 := by
  rw [← Finset.sum_range (fun i => negacyclicRoot i ^ d)]
  let t := (root1024 ^ 2) ^ d
  have ht : t ≠ 1 := root1024_pow2_primitive.pow_ne_one_of_pos_of_lt hd hsmall
  have ht₅₁₂ : t ^ 512 = 1 := by
    dsimp only [t]
    rw [pow_right_comm _ d 512, root1024_pow2_primitive.pow_eq_one, one_pow]
  have hsum : (∑ i ∈ Finset.range 512, t ^ i) = 0 := by
    have h := geom_sum_mul t 512
    rw [ht₅₁₂, sub_self] at h
    exact (mul_eq_zero.mp h).resolve_right (sub_ne_zero.mpr ht)
  calc
    _ = root1024 ^ d * ∑ i ∈ Finset.range 512, t ^ i := by
      rw [Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro i _
      dsimp only [t]
      rw [negacyclicRoot, mul_pow, pow_right_comm _ i d]
    _ = 0 := by rw [hsum, mul_zero]

private theorem sum_root_cross_eq_zero {i j : Fin 512} (hji : j < i) :
    ∑ k : Fin 512, negacyclicRoot k ^ (i : ℕ) * (conj (negacyclicRoot k)) ^ (j : ℕ) = 0 := by
  have hv : (j : ℕ) < (i : ℕ) := hji
  have hi := i.isLt
  calc
    _ = ∑ k : Fin 512, negacyclicRoot k ^ ((i : ℕ) - (j : ℕ)) := by
      apply Finset.sum_congr rfl
      intro k _
      calc
        _ = negacyclicRoot k ^ (((i : ℕ) - (j : ℕ)) + (j : ℕ)) *
            (conj (negacyclicRoot k)) ^ (j : ℕ) := by rw [Nat.sub_add_cancel hv.le]
        _ = _ := by rw [pow_add, mul_assoc, ← mul_pow, negacyclicRoot_mul_conj, one_pow, mul_one]
    _ = 0 := sum_root_powers_eq_zero (by omega) (by omega)

theorem root_orthogonality (i j : Fin 512) :
    (∑ k : Fin 512, negacyclicRoot k ^ (i : ℕ) * (conj (negacyclicRoot k)) ^ (j : ℕ)) =
      if i = j then (512 : ℂ) else 0 := by
  by_cases h : i = j
  · subst j
    simp [← mul_pow, negacyclicRoot_mul_conj]
  · rw [ite_eq_right h]
    rcases lt_or_gt_of_ne h with hij | hji
    · have hc := congrArg (starRingEnd ℂ) (sum_root_cross_eq_zero hij)
      simpa [map_sum, mul_comm] using hc
    · exact sum_root_cross_eq_zero hji

variable {A : Type*} [CommRing A] [Nontrivial A]

theorem evaluate_eq_coeff_sum {z : ℂ} (hz : z ^ 512 = -1) (f : A →+* ℂ)
    (a : Negacyclic A 512) :
    Negacyclic.evaluate f z hz a =
      ∑ i : Fin 512, f (Negacyclic.coefficients (by decide) a i) * z ^ (i : ℕ) := by
  simp only [Negacyclic.coefficients_apply]
  rw [← Negacyclic.mk_representative (by decide : 0 < 512) a, Negacyclic.evaluate_mk]
  simp only [Negacyclic.mk_representative]
  rw [eval₂_eq_sum, ← Polynomial.sum_fin _ _ (Negacyclic.representative_degree_lt (by decide) a)]
  intro i
  rw [map_zero, zero_mul]

theorem fourier_coefficient (f : A →+* ℂ) (a : Negacyclic A 512) (j : Fin 512) :
    (∑ k : Fin 512, Negacyclic.evaluate f (negacyclicRoot k) (negacyclicRoot_pow512 k) a *
      (conj (negacyclicRoot k)) ^ (j : ℕ)) =
      512 * f (Negacyclic.coefficients (by decide) a j) := by
  simp_rw [evaluate_eq_coeff_sum, Finset.sum_mul, mul_assoc]
  rw [Finset.sum_comm]
  simp_rw [← Finset.mul_sum, root_orthogonality, mul_ite, mul_zero]
  simp [mul_comm]

theorem coefficient_norm_le_of_eval_bound (f : A →+* ℂ) (a : Negacyclic A 512)
    {M : ℝ} (hM : ∀ k : Fin 512,
      ‖Negacyclic.evaluate f (negacyclicRoot k) (negacyclicRoot_pow512 k) a‖ ≤ M)
    (j : Fin 512) :
    ‖f (Negacyclic.coefficients (by decide) a j)‖ ≤ M := by
  apply (mul_le_mul_iff_of_pos_left (by norm_num : (0 : ℝ) < 512)).mp
  have hnorm : ∀ k : Fin 512, ‖negacyclicRoot k‖ = 1 := fun k =>
    norm_of_negacyclic_root (by decide) (negacyclicRoot_pow512 k)
  calc
    _ = ‖∑ k : Fin 512, Negacyclic.evaluate f (negacyclicRoot k) (negacyclicRoot_pow512 k) a *
        (conj (negacyclicRoot k)) ^ (j : ℕ)‖ := by
      rw [fourier_coefficient, norm_mul]
      norm_num
    _ ≤ ∑ k : Fin 512, ‖Negacyclic.evaluate f (negacyclicRoot k) (negacyclicRoot_pow512 k) a *
        (conj (negacyclicRoot k)) ^ (j : ℕ)‖ := norm_sum_le _ _
    _ ≤ ∑ _ : Fin 512, M := by
      apply Finset.sum_le_sum
      intro k _
      simpa [norm_mul, norm_pow, hnorm] using hM k
    _ = 512 * M := by simp [nsmul_eq_mul]

theorem eval_norm_le_coeff_norm_sum {z : ℂ} (hz : z ^ 512 = -1) (f : A →+* ℂ)
    (a : Negacyclic A 512) :
    ‖Negacyclic.evaluate f z hz a‖ ≤ ∑ i : Fin 512, ‖f (Negacyclic.coefficients (by decide) a i)‖ := by
  rw [evaluate_eq_coeff_sum]
  refine (norm_sum_le _ _).trans_eq ?_
  simp [norm_pow, norm_of_negacyclic_root (by decide) hz]

theorem parseval_negacyclic (f : A →+* ℂ) (a : Negacyclic A 512) :
    (∑ k : Fin 512, ‖Negacyclic.evaluate f (negacyclicRoot k) (negacyclicRoot_pow512 k) a‖ ^ 2) =
      512 * ∑ i : Fin 512, ‖f (Negacyclic.coefficients (by decide) a i)‖ ^ 2 := by
  let v (k : Fin 512) := Negacyclic.evaluate f (negacyclicRoot k) (negacyclicRoot_pow512 k) a
  let c (i : Fin 512) := f (Negacyclic.coefficients (by decide) a i)
  have hexpand (k : Fin 512) : conj (v k) =
      ∑ i : Fin 512, conj (c i) * (conj (negacyclicRoot k)) ^ (i : ℕ) := by
    simp [v, c, evaluate_eq_coeff_sum, map_sum]
  have h : (∑ k : Fin 512, v k * conj (v k)) = 512 * ∑ i : Fin 512, c i * conj (c i) := by
    simp_rw [hexpand, Finset.mul_sum]
    rw [Finset.sum_comm]
    apply Finset.sum_congr rfl
    intro i _
    calc
      (∑ k : Fin 512, v k * (conj (c i) * (conj (negacyclicRoot k)) ^ (i : ℕ))) =
        (∑ k : Fin 512, v k * (conj (negacyclicRoot k)) ^ (i : ℕ)) * conj (c i) := by
          rw [Finset.sum_mul]
          apply Finset.sum_congr rfl
          intro k _
          ac_rfl
      _ = _ := by rw [show (∑ k : Fin 512, v k * (conj (negacyclicRoot k)) ^ (i : ℕ)) =
                        512 * c i from fourier_coefficient f a i, mul_assoc]
  simp only [Complex.mul_conj', ← Complex.ofReal_pow, ← Complex.ofReal_sum, ← Complex.ofReal_ofNat,
    ← Complex.ofReal_mul, Complex.ofReal_inj] at h
  exact h

end

end LambeFormal
