import LambeFormal.TowerBounds
import LambeFormal.RingLift
import LambeFormal.ReductionPasses
import Mathlib.Tactic.IntervalCases

/-! The split adjugate and the widths used by its four tail multiplications. -/

open Polynomial

namespace LambeFormal

noncomputable section

set_option maxRecDepth 4096
set_option exponentiation.threshold 4096

def towerDim (j : ℕ) : ℕ := 2 ^ (9 - j)

theorem towerDim_pos (j : ℕ) : 0 < towerDim j := by unfold towerDim; positivity

theorem towerDim_step {j : ℕ} (hj : j < 9) : towerDim j = towerDim (j + 1) * 2 := by
  unfold towerDim
  rw [← pow_succ, show 9 - (j + 1) + 1 = 9 - j by omega]

theorem towerDim_full {j : ℕ} (hj : j ≤ 9) : 512 = towerDim j * 2 ^ j := by
  rw [towerDim, ← pow_add, Nat.sub_add_cancel hj]
  decide

def liftTowerToFull {j : ℕ} (hj : j ≤ 9) : Negacyclic ℤ (towerDim j) →+* IntegralRing :=
  Negacyclic.expandRing (towerDim_full hj)

def liftTowerOne {j : ℕ} (hj : j < 9) :
    Negacyclic ℤ (towerDim (j + 1)) →+* Negacyclic ℤ (towerDim j) :=
  Negacyclic.expandRing (towerDim_step hj)

theorem liftTowerOne_full {j : ℕ} (hj : j < 9) (x : Negacyclic ℤ (towerDim (j + 1))) :
    liftTowerToFull hj.le (liftTowerOne hj x) = liftTowerToFull (Nat.succ_le_of_lt hj) x := by
  have h : 512 = towerDim (j + 1) * (2 * 2 ^ j) := by
    rw [← pow_succ', ← towerDim_full (Nat.succ_le_of_lt hj)]
  have hcomp := Negacyclic.expandRing_comp (A := ℤ) (towerDim_step hj) (towerDim_full hj.le) h
  have hx := DFunLike.congr_fun hcomp x
  simpa only [liftTowerToFull, liftTowerOne, RingHom.comp_apply, pow_succ'] using hx

def localNegative (f g : IntegralRing) (j : ℕ) : Negacyclic ℤ (towerDim j) :=
  AdjoinRoot.mk (negacyclicModulus ℤ (towerDim j))
    ((normTower 9 (gramPolynomial f g) j).comp (-X))

def localPositive (f g : IntegralRing) (j : ℕ) : Negacyclic ℤ (towerDim j) :=
  AdjoinRoot.mk (negacyclicModulus ℤ (towerDim j)) (normTower 9 (gramPolynomial f g) j)

theorem localNegative_lift {j : ℕ} (hj : j ≤ 9) (f g : IntegralRing) :
    liftTowerToFull hj (localNegative f g j) = liftedNegative f g j := by
  simp only [liftTowerToFull, Negacyclic.expandRing, localNegative, Negacyclic.evaluate_mk,
    eval₂_comp, eval₂_neg, eval₂_X, liftedNegative]

def localTail (f g : IntegralRing) (j : ℕ) : Negacyclic ℤ (towerDim j) :=
  if hj : j < 7 then localNegative f g j * liftTowerOne (hj.trans (by decide))
    (localTail f g (j + 1)) else localNegative f g j
termination_by 7 - j
decreasing_by omega

theorem localTail_lift (f g : IntegralRing) {j : ℕ} (hj : j ≤ 7) :
    liftTowerToFull (hj.trans (by decide)) (localTail f g j) = towerTail f g j := by
  by_cases h : j < 7
  · have ih := localTail_lift f g (j := j + 1) (Nat.succ_le_of_lt h)
    rw [localTail, dite_eq_left h, map_mul, localNegative_lift, liftTowerOne_full, ih]
    simp only [towerTail]
    exact (Finset.prod_eq_prod_Ico_succ_bot (by omega) _).symm
  · have he : j = 7 := by omega
    subst j
    rw [localTail, dite_eq_right (by decide), localNegative_lift, towerTail,
      show Finset.Ico 7 8 = {7} by decide, Finset.prod_singleton]
termination_by 7 - j
decreasing_by omega

private theorem coeff_comp_neg (B : ℤ[X]) (i : ℕ) :
    (B.comp (-X)).coeff i = B.coeff i * (-1 : ℤ) ^ i := by
  induction B using Polynomial.induction_on' with
  | add A B hA hB => rw [add_comp, coeff_add, hA, hB, coeff_add, add_mul]
  | monomial n a =>
    have hpow : (-X : ℤ[X]) ^ n = C ((-1 : ℤ)^n) * X ^ n := by
      rw [neg_pow]
      simp
    rw [monomial_comp, hpow, ← mul_assoc, ← C_mul, coeff_C_mul_X_pow, coeff_monomial]
    split_ifs <;> simp_all

private theorem towerPolynomial_degree (f g : IntegralRing) {j : ℕ} (hj : 0 < j) :
    (normTower 9 (gramPolynomial f g) j).degree < towerDim j := by
  unfold towerDim
  have he : j - 1 + 1 = j := by omega
  simpa only [he] using normTower_succ_degree_lt (gramPolynomial f g) 9 (j - 1)

theorem localNegative_coeff_sign (f g : IntegralRing) {j : ℕ} (hj : 0 < j)
    (i : Fin (towerDim j)) :
    Negacyclic.coefficients (towerDim_pos j) (localNegative f g j) i =
      Negacyclic.coefficients (towerDim_pos j) (localPositive f g j) i * (-1 : ℤ) ^ (i : ℕ) := by
  simp only [Negacyclic.coefficients_apply, localNegative, localPositive,
    Negacyclic.representative_mk_of_degree_lt (towerDim_pos j) (towerPolynomial_degree f g hj),
    Negacyclic.representative_mk_of_degree_lt (towerDim_pos j)
      (degree_comp_neg_X.trans_lt (towerPolynomial_degree f g hj)), coeff_comp_neg]

private theorem localNegative_coeff_abs (f g : IntegralRing) {j : ℕ} (hj : 0 < j)
    (i : Fin (towerDim j)) :
    |Negacyclic.coefficients (towerDim_pos j) (localNegative f g j) i| =
      |(normTower 9 (gramPolynomial f g) j).coeff i| := by
  simp only [localNegative_coeff_sign f g hj, Negacyclic.coefficients_apply, localPositive,
    Negacyclic.representative_mk_of_degree_lt (towerDim_pos j) (towerPolynomial_degree f g hj),
    abs_mul, abs_pow, abs_neg, abs_one, one_pow, mul_one]

private theorem towerCoeff_bound {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822)
    {j bits : ℕ} (hj : 0 < j) (h9 : j ≤ 8)
    (hn : (256 * 16822 : ℕ)^(2 ^ j) < 2 ^ bits * (2 ^ j)^(2 ^ j))
    (i : Fin (towerDim j)) :
    |Negacyclic.coefficients (towerDim_pos j) (localNegative f g j) i| < (2 : ℤ)^bits := by
  let p := normTower 9 (gramPolynomial f g) j
  let x := AdjoinRoot.mk (negacyclicModulus ℤ (towerDim j)) p
  have hlift : liftTowerToFull (h9.trans (by decide)) x = liftedTower f g j := by
    simp [liftTowerToFull, x, p, Negacyclic.expandRing, liftedTower]
  have hdim := towerDim_full (h9.trans (by decide) : j ≤ 9)
  let k : Fin 512 := ⟨(i : ℕ) * 2 ^ j, hdim.symm ▸ Nat.mul_lt_mul_of_pos_right i.isLt (by positivity)⟩
  have hcoeff := Negacyclic.coefficients_expandRing (A := ℤ) (towerDim_pos j)
    (by positivity : 0 < (2 : ℕ)^j) hdim (by decide) x i
  change integralCoeffs (liftTowerToFull (h9.trans (by decide)) x) k = _ at hcoeff
  have hc : integralCoeffs (liftedTower f g j) k = p.coeff i := by
    rw [← hlift, hcoeff, Negacyclic.coefficients_apply]
    exact congrArg (fun p : ℤ[X] => p.coeff i)
      (Negacyclic.representative_mk_of_degree_lt (towerDim_pos j) (towerPolynomial_degree f g hj))
  rw [localNegative_coeff_abs f g hj, ← hc]
  have he := coefficient_norm_le_of_eval_bound (Int.castRingHom ℂ) (liftedTower f g j)
    (liftedTower_spectral hshort h9) k
  have ht := he.trans_lt (tower_limb_width (by positivity) hn)
  exact (Int.cast_lt (R := ℝ)).mp (by
    simpa only [Int.coe_castRingHom, Complex.norm_intCast, ← Int.cast_abs, Int.cast_pow,
      integralCoeffs] using ht)

theorem negativeFactor_widths {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822)
    {j : ℕ} (hj : 3 ≤ j) (h7 : j ≤ 7) (i : Fin (towerDim j)) :
    |Negacyclic.coefficients (towerDim_pos j) (localNegative f g j) i| <
      (2 : ℤ)^(128 * (if j = 7 then 17 else if j = 6 then 9 else if j = 5 then 5
        else if j = 4 then 3 else 2)) := by
  apply towerCoeff_bound hshort (by omega) (by omega)
  interval_cases j <;> decide +kernel

theorem tailCoeff_widths {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) {j : ℕ} (hj : 3 ≤ j) (h6 : j ≤ 6)
    (i : Fin (towerDim j)) :
    |Negacyclic.coefficients (towerDim_pos j) (localTail f g j) i| <
      (2 : ℤ)^(if j = 6 then 2775 else if j = 5 then 3188 else if j = 4 then 3392 else 3493) := by
  let bits := if j = 6 then 2775 else if j = 5 then 3188 else if j = 4 then 3392 else 3493
  let t := 256 - 2 ^ j
  have hn : (256 * 16822 : ℕ)^t < 2 ^ bits * t ^ t := by
    dsimp only [t, bits]
    interval_cases j <;> decide +kernel
  have ht : 0 < t := by dsimp only [t]; interval_cases j <;> decide +kernel
  have hdim := towerDim_full (h6.trans (by decide) : j ≤ 9)
  let k : Fin 512 := ⟨(i : ℕ) * 2 ^ j, hdim.symm ▸ Nat.mul_lt_mul_of_pos_right i.isLt (by positivity)⟩
  have hc := Negacyclic.coefficients_expandRing (A := ℤ) (towerDim_pos j)
    (by positivity : 0 < (2 : ℕ)^j) hdim (by decide) (localTail f g j) i
  change integralCoeffs (liftTowerToFull (h6.trans (by decide)) (localTail f g j)) k = _ at hc
  rw [localTail_lift f g (h6.trans (by decide))] at hc
  rw [← hc]
  have h := coefficient_norm_le_of_eval_bound (Int.castRingHom ℂ) (towerTail f g j)
    (towerTail_spectral hcop hshort (h6.trans_lt (by decide))) k
  exact (Int.cast_lt (R := ℝ)).mp (by
    simpa only [Int.coe_castRingHom, Complex.norm_intCast, ← Int.cast_abs, Int.cast_pow, integralCoeffs] using
      h.trans_lt (tower_limb_width ht hn))

def earlyProduct (f g F G : IntegralRing) : IntegralRing :=
  projectionNumerator f g F G * ∏ j ∈ Finset.range 3, liftedNegative f g j

theorem earlyProduct_mul_tail (f g F G : IntegralRing) :
    earlyProduct f g F G * towerTail f g 3 = integralNumerator f g F G := by
  rw [earlyProduct, towerTail, mul_assoc, Finset.prod_range_mul_prod_Ico _ (by decide : 3 ≤ 8)]
  rfl

theorem earlyProduct_bound {f g F G : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822)
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2) (i : Fin 512) :
    |integralCoeffs (earlyProduct f g F G) i| ≤ 768 * (2 : ℤ)^153 := by
  have hv : rationalize (earlyProduct f g F G) = center f g F G * rationalize (liftedTower f g 3) := by
    rw [earlyProduct, liftedTower_prefix _ _ (by decide), center, map_mul, map_mul, div_mul_eq_mul_div]
    field_simp [rationalize_gram_ne_zero hcop]
  apply integralCoeff_bound_of_spectral _ _ _ i
  intro k
  let hz := negacyclicRoot_pow512 k
  have hB := (liftedTower_spectral hshort (show 3 ≤ 8 by decide) k).trans
    (tower_limb_width (show 0 < (2 : ℕ)^3 by decide)
      (by decide +kernel : (256 * 16822 : ℕ)^8 < 2 ^ 153 * 8 ^ 8)).le
  have hC : ‖rationalEval hz (center f g F G)‖ ≤ 768 := by
    have h := rationalEval_bound_of_coeffs hz (center f g F G) (3 / 2) (fun j => (hc j).le)
    rw [Rat.cast_div, Rat.cast_ofNat, Rat.cast_ofNat,
      show (512 : ℝ) * (3 / 2) = 768 by norm_num] at h
    exact h
  rw [← rationalEval_rationalize hz, hv, map_mul, rationalEval_rationalize, norm_mul]
  have hnon := norm_nonneg (integralEval hz (liftedTower f g 3))
  simpa only [Int.cast_mul, Int.cast_pow, Int.cast_ofNat] using
    mul_le_mul hC hB hnon (by positivity)

end

end LambeFormal
