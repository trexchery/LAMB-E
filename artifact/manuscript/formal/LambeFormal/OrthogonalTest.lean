import LambeFormal.GramBounds
import LambeFormal.FixedPoint
import Mathlib.Algebra.Order.BigOperators.Ring.Finset

/-! Spectral interval implied by the shortness and orthogonal-norm predicates. -/

namespace LambeFormal

noncomputable section

def PassesOrthogonal (f g : IntegralRing) : Prop :=
  (12289 : ℚ) ^ 2 * rationalCoeffs (rationalize (gram f g))⁻¹ 0 <
    72107278641426 / (2 : ℚ) ^ 32

theorem reciprocal_gram_sum (f g : IntegralRing) :
    (∑ i ∈ Finset.range 256, (halfGram f g i)⁻¹) =
      256 * (rationalCoeffs (rationalize (gram f g))⁻¹ 0 : ℝ) := by
  let x := (rationalize (gram f g))⁻¹
  have heval (k : Fin 512) :
      Negacyclic.evaluate (Rat.castHom ℂ) (negacyclicRoot k) (negacyclicRoot_pow512 k) x =
        ((fullGram f g k)⁻¹ : ℝ) := by
    change rationalEval (negacyclicRoot_pow512 k) (rationalize (gram f g))⁻¹ = _
    rw [map_inv₀, rationalEval_rationalize, integralEval_gram, ← Complex.ofReal_inv]
    rfl
  have h := fourier_coefficient (Rat.castHom ℂ) x (0 : Fin 512)
  simp only [Fin.val_zero, pow_zero, mul_one, heval, Rat.coe_castHom] at h
  have hr : (∑ k : Fin 512, (fullGram f g k)⁻¹) =
      512 * (rationalCoeffs x 0 : ℝ) := by
    exact_mod_cast h
  rw [sum_over_gram_conjugate_pairs f g (fun d => d⁻¹)] at hr
  exact (by linarith only [hr] : (∑ i ∈ Finset.range 256, (halfGram f g i)⁻¹) =
    256 * (rationalCoeffs x 0 : ℝ))

private def directLimit : ℝ := 256 * 16822
private def inverseLimit : ℝ := 256 * 72107278641426 / ((12289 : ℝ) ^ 2 * 2 ^ 32)

private theorem halfGram_interval {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g)
    {i : ℕ} (hi : i < 256) :
    70 < halfGram f g i ∧ halfGram f g i < (2 : ℝ) ^ 21 := by
  let s := Finset.range 256
  let t := s.erase i
  let a := halfGram f g
  let X := ∑ j ∈ t, a j
  let Y := ∑ j ∈ t, (a j)⁻¹
  have hpos (j : ℕ) : 0 < a j := gramValue_pos (rootInHalf_pow512 j) hcop
  have him : i ∈ s := Finset.mem_range.mpr hi
  have hcard : t.card = 255 := by simp [t, s, Finset.card_erase_of_mem him]
  have hd : X + a i ≤ directLimit := by
    change (∑ j ∈ s.erase i, a j) + a i ≤ directLimit
    rw [Finset.sum_erase_add s a him]
    change (∑ j ∈ Finset.range 256, halfGram f g j) ≤ directLimit
    rw [sum_halfGram]
    exact mul_le_mul_of_nonneg_left hshort (by norm_num)
  have hInv : Y + (a i)⁻¹ < inverseLimit := by
    change (∑ j ∈ s.erase i, (a j)⁻¹) + (a i)⁻¹ < inverseLimit
    rw [Finset.sum_erase_add s (fun j => (a j)⁻¹) him]
    change (∑ j ∈ Finset.range 256, (halfGram f g j)⁻¹) < inverseLimit
    rw [reciprocal_gram_sum]
    unfold PassesOrthogonal at hortho
    have h : (12289 : ℝ) ^ 2 * (rationalCoeffs (rationalize (gram f g))⁻¹ 0 : ℝ) <
        72107278641426 / (2 : ℝ) ^ 32 := by
      simpa only [Rat.cast_mul, Rat.cast_pow, Rat.cast_div, Rat.cast_ofNat] using
        (Rat.cast_lt (K := ℝ)).2 hortho
    unfold inverseLimit
    apply (lt_div_iff₀ (by positivity : (0 : ℝ) < (12289 : ℝ)^2 * 2^32)).mpr
    have h'' := (lt_div_iff₀ (by positivity : (0 : ℝ) < (2 : ℝ) ^ 32)).mp h
    linarith only [show 256 * (rationalCoeffs (rationalize (gram f g))⁻¹ 0 : ℝ) *
        ((12289 : ℝ)^2 * 2^32) = 256 * ((12289 : ℝ)^2 *
        (rationalCoeffs (rationalize (gram f g))⁻¹ 0 : ℝ) * 2^32) by ring,
      mul_lt_mul_of_pos_left h'' (by norm_num : (0 : ℝ) < 256)]
  have hX : 0 ≤ X := Finset.sum_nonneg fun j _ => (hpos j).le
  have hY : 0 ≤ Y := Finset.sum_nonneg fun j _ => (inv_pos.mpr (hpos j)).le
  have hCS : (255 : ℝ) ^ 2 ≤ X * Y := by
    have hh := Finset.sum_sq_le_sum_mul_sum_of_sq_le_mul (R := ℝ) t
      (r := fun _ => 1) (f := a) (g := fun j => (a j)⁻¹)
      (fun j _ => (hpos j).le) (fun j _ => (inv_pos.mpr (hpos j)).le) (fun j _ => by
        simp [mul_inv_cancel₀ (hpos j).ne'])
    simpa only [Finset.sum_const, hcard, nsmul_eq_mul, mul_one, Nat.cast_ofNat] using hh
  have hS : 0 < directLimit := by norm_num [directLimit]
  have hC : 0 < inverseLimit := by norm_num [inverseLimit]
  have hXlim : X ≤ directLimit := by linarith only [hd, hpos i]
  have hYlim : Y < inverseLimit := by linarith only [hInv, inv_pos.mpr (hpos i)]
  have hYlo : (255 : ℝ)^2 / directLimit ≤ Y := by
    apply (div_le_iff₀ hS).mpr
    rw [mul_comm Y directLimit]
    exact hCS.trans (mul_le_mul_of_nonneg_right hXlim hY)
  have hInvpoint : (a i)⁻¹ < (70 : ℝ)⁻¹ := by
    have h : (a i)⁻¹ < inverseLimit - 255 ^ 2 / directLimit := by
      linarith only [hInv, hYlo]
    exact h.trans (by norm_num [inverseLimit, directLimit])
  have hXpos : 0 < X := by
    by_contra! hx
    have he : X = 0 := le_antisymm hx hX
    norm_num [he] at hCS
  have hXlo : (255 : ℝ)^2 / inverseLimit < X :=
    (div_lt_iff₀ hC).mpr (hCS.trans_lt (mul_lt_mul_of_pos_left hYlim hXpos))
  have haHi : a i < directLimit - 255 ^ 2 / inverseLimit := by linarith only [hd, hXlo]
  exact ⟨(inv_lt_inv₀ (hpos i) (by norm_num)).mp hInvpoint,
    haHi.trans (by norm_num [inverseLimit, directLimit])⟩

theorem gram_interval_of_predicates {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) (hortho : PassesOrthogonal f g) (i : Fin 512) :
    70 < fullGram f g i ∧ fullGram f g i < (2 : ℝ) ^ 21 := by
  let k := (i : ℕ) / 2
  have hi : (i : ℕ) < 512 := i.isLt
  have hk : k < 256 := by omega
  have hcases : (i : ℕ) = 2 * k ∨ (i : ℕ) = 2 * k + 1 := by omega
  rcases hcases with he | ho
  · rw [he, fullGram_even]
    exact halfGram_interval hcop hshort hortho hk
  · rw [ho, fullGram_odd f g hk]
    exact halfGram_interval hcop hshort hortho (by omega)

end

end LambeFormal
