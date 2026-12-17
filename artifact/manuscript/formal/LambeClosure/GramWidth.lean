import LambeClosure.RingHalf
import LambeFormal.GramBounds
import Mathlib.Data.Fin.Rev

/-! The shortness cut implies the concrete Gram one-norm bound. -/

namespace LambeClosure

open LambeFormal Finset
open scoped ComplexConjugate

noncomputable section

set_option maxRecDepth 4096

private theorem fullGram_rev (f g : IntegralRing) (i : Fin 512) :
    fullGram f g (Fin.rev i) = fullGram f g i := by
  let k : ℕ := (i : ℕ) / 2
  have hk : k < 256 := by have := i.isLt; omega
  have hr : (Fin.rev i : ℕ) = 511 - (i : ℕ) := by simp [Fin.val_rev]
  rw [hr]
  by_cases he : (i : ℕ) % 2 = 0
  · have hi : (i : ℕ) = 2 * k := by dsimp [k]; omega
    have hj : 511 - (i : ℕ) = 2 * (255 - k) + 1 := by omega
    rw [hj, fullGram_odd f g (i := 255 - k) (by omega), hi, fullGram_even]
    congr 1
    omega
  · have hi : (i : ℕ) = 2 * k + 1 := by dsimp [k]; omega
    have hj : 511 - (i : ℕ) = 2 * (255 - k) := by omega
    rw [hj, fullGram_even, hi, fullGram_odd f g hk]

private theorem col_zero (f g : IntegralRing) :
    (integralCoeffs (gram f g) 0 : ℝ) = inputEnergy f g := by
  have h := fourier_coefficient (Int.castRingHom ℂ) (gram f g) (0 : Fin 512)
  change (∑ k : Fin 512, integralEval (negacyclicRoot_pow512 k) (gram f g) *
      (conj (negacyclicRoot k)) ^ (0 : ℕ)) =
    512 * (integralCoeffs (gram f g) 0 : ℂ) at h
  simp only [pow_zero, mul_one, integralEval_gram, ← Complex.ofReal_sum] at h
  change ((∑ i : Fin 512, fullGram f g i : ℝ) : ℂ) = _ at h
  rw [sum_fullGram] at h
  have hreal := congrArg Complex.re h
  simp only [Complex.ofReal_re, Complex.mul_re, show (512 : ℂ).re = 512 from rfl,
    show (512 : ℂ).im = 0 from rfl, Complex.intCast_re, zero_mul, sub_zero] at hreal
  linarith only [hreal]

private theorem col_midpoint (f g : IntegralRing) :
    integralCoeffs (gram f g) 256 = 0 := by
  let a (i : Fin 512) : ℂ :=
    (fullGram f g i : ℂ) * (conj (negacyclicRoot i)) ^ (256 : ℕ)
  have href (i : Fin 512) : a (Fin.rev i) = - a i := by
    have hroot : negacyclicRoot (Fin.rev i) = conj (negacyclicRoot i) := by
      simpa [Fin.val_rev] using negacyclicRoot_reflect i.isLt
    have hmul : conj (negacyclicRoot i) ^ (256 : ℕ) * negacyclicRoot i ^ (256 : ℕ) = 1 := by
      rw [← mul_pow, mul_comm _ (negacyclicRoot i), negacyclicRoot_mul_conj, one_pow]
    have hpow : negacyclicRoot i ^ (256 : ℕ) = - (conj (negacyclicRoot i)) ^ (256 : ℕ) := by
      calc
        _ = (conj (negacyclicRoot i) ^ (256 : ℕ) * negacyclicRoot i ^ (256 : ℕ)) *
            negacyclicRoot i ^ (256 : ℕ) := by rw [hmul, one_mul]
        _ = _ := by
          rw [mul_assoc, ← pow_add, show (256 : ℕ) + 256 = 512 by decide,
            negacyclicRoot_pow512, mul_neg, mul_one]
    simp only [a, fullGram_rev, hroot, Complex.conj_conj, hpow, mul_neg]
  have hs : (∑ i, a i) = -∑ i, a i := by
    calc
      _ = ∑ i, a (Fin.rev i) := Fintype.sum_equiv Fin.revPerm _ _ (fun i => by simp)
      _ = _ := by simp only [href, sum_neg_distrib]
  have hzero : ∑ i, a i = 0 := by
    have htwo : (2 : ℂ) * (∑ i, a i) = 0 := by linear_combination hs
    exact (mul_eq_zero.mp htwo).resolve_left (by norm_num)
  have h := fourier_coefficient (Int.castRingHom ℂ) (gram f g) (256 : Fin 512)
  change (∑ k : Fin 512, integralEval (negacyclicRoot_pow512 k) (gram f g) *
      (conj (negacyclicRoot k)) ^ (256 : ℕ)) =
    512 * (integralCoeffs (gram f g) 256 : ℂ) at h
  simp only [integralEval_gram] at h
  change (∑ i, a i) = _ at h
  rw [hzero] at h
  have hc := (mul_eq_zero.mp h.symm).resolve_left (by norm_num)
  exact_mod_cast hc

private theorem gram_energy (f g : IntegralRing) :
    (∑ i : Fin 512, (integralCoeffs (gram f g) i : ℝ) ^ 2) ≤ 256 * (inputEnergy f g)^2 := by
  have hn (i : ℕ) (_ : i ∈ Finset.range 256) : 0 ≤ halfGram f g i := by
    simp only [halfGram, gramValue]
    positivity
  have hbound := Finset.sum_sq_le_sq_sum_of_nonneg hn
  rw [sum_halfGram] at hbound
  have h := parseval_negacyclic (Int.castRingHom ℂ) (gram f g)
  change (∑ i : Fin 512, ‖integralEval (negacyclicRoot_pow512 i) (gram f g)‖ ^ 2) =
    512 * ∑ i : Fin 512, ‖(integralCoeffs (gram f g) i : ℂ)‖ ^ 2 at h
  simp only [integralEval_gram, Complex.norm_real, Real.norm_eq_abs, Complex.norm_intCast, sq_abs] at h
  change (∑ i : Fin 512, (fullGram f g i)^2) = _ at h
  have hd := sum_over_gram_conjugate_pairs f g (fun x => x ^ 2)
  rw [hd] at h
  nlinarith only [hbound, h]

/-- For the manuscript shortness threshold, the width used in the
ring-half comparison bounds the full coefficient one-norm. -/
theorem gram_diameter_lt_6083256 (f g : IntegralRing)
    (hshort : (∑ i : Fin 512, integralCoeffs f i ^ 2) +
      ∑ i : Fin 512, integralCoeffs g i ^ 2 ≤ 16822) :
    halfTileDiameter (gram f g) < 6083256 := by
  let S := (Finset.univ.erase (0 : Fin 512)).erase (256 : Fin 512)
  let d (i : Fin 512) : ℝ := integralCoeffs (gram f g) i
  let e := inputEnergy f g
  have he₀ : 0 ≤ e := by
    unfold e inputEnergy
    positivity
  have he : e ≤ 16822 := by
    unfold e inputEnergy
    rw [sum_add_distrib]
    exact_mod_cast hshort
  have hzero : d 0 = e := col_zero f g
  have hmid : d 256 = 0 := by simp only [d, col_midpoint, Int.cast_zero]
  have hS (f : Fin 512 → ℝ) : (∑ i ∈ S, f i) + f 256 + f 0 = ∑ i, f i := by
    dsimp only [S]
    rw [sum_erase_add _ _ (by simp), sum_erase_add _ _ (by simp)]
  have hcard : S.card = 510 := by simp [S, Finset.card_erase_of_mem]
  have hsq := hS (fun i => (d i)^2)
  rw [hmid, hzero, zero_pow (by decide : (2 : ℕ) ≠ 0), add_zero] at hsq
  have hs : (∑ i ∈ S, (d i)^2) ≤ 255 * e^2 := by
    have hb := gram_energy f g
    change (∑ i : Fin 512, (d i)^2) ≤ 256 * e^2 at hb
    linarith only [hsq, hb]
  have hc := Finset.sum_mul_sq_le_sq_mul_sq S (fun i => |d i|) (fun _ => (1:ℝ))
  have hOnes : (∑ _i ∈ S, (1:ℝ)) = 510 := by simp [hcard]
  simp only [mul_one, one_pow, sq_abs, hOnes] at hc
  have hquad : (∑ i ∈ S, |d i|)^2 ≤ 130050 * (16822 : ℝ)^2 := by
    have he2 := pow_le_pow_left₀ he₀ he (2 : ℕ)
    linarith only [hc, hs, he2]
  have hsum₀ : 0 ≤ ∑ i ∈ S, |d i| := Finset.sum_nonneg (fun i _ => abs_nonneg _)
  have hsum : (∑ i ∈ S, |d i|) < 6066434 := by
    apply (sq_lt_sq₀ hsum₀ (by norm_num)).mp
    exact hquad.trans_lt (by norm_num)
  have h := hS (fun i => |d i|)
  rw [hmid, hzero, abs_zero, abs_of_nonneg he₀, add_zero] at h
  have ht : (∑ i : Fin 512, |d i|) < 6083256 := by linarith only [h, hsum, he]
  dsimp only [d] at ht
  unfold halfTileDiameter
  exact_mod_cast ht

end

end LambeClosure
