import LambeFormal.GramBounds
import Mathlib.Algebra.BigOperators.Intervals
import Mathlib.Algebra.Group.Fin.Basic

/-! The split adjugate in §6 and the coefficient widths of its factors and tails. -/

open Polynomial
open scoped ComplexConjugate

namespace LambeFormal

noncomputable section

set_option maxRecDepth 4096

private abbrev ofInteger := AdjoinRoot.of (negacyclicModulus ℤ 512)
private abbrev Xₙ := Negacyclic.generator ℤ 512

def liftedTower (f g : IntegralRing) (j : ℕ) : IntegralRing :=
  (normTower 9 (gramPolynomial f g) j).eval₂ ofInteger (Xₙ ^ (2 ^ j))

def liftedNegative (f g : IntegralRing) (j : ℕ) : IntegralRing :=
  (normTower 9 (gramPolynomial f g) j).eval₂ ofInteger (-(Xₙ ^ (2 ^ j)))

def towerTail (f g : IntegralRing) (j : ℕ) : IntegralRing :=
  ∏ k ∈ Finset.Ico j 8, liftedNegative f g k

theorem liftedTower_prefix (f g : IntegralRing) {j : ℕ} (hj : j ≤ 8) :
    liftedTower f g j = gram f g * ∏ k ∈ Finset.range j, liftedNegative f g k := by
  have h := normTower_eval_mul_complement ofInteger (gramPolynomial f g) 9 j (by omega)
    (Negacyclic.generator_pow (A := ℤ) (n := 512))
  change liftedTower f g j = aeval Xₙ (gramPolynomial f g) * _ at h
  rw [AdjoinRoot.aeval_eq, gramPolynomial, Negacyclic.mk_representative] at h
  exact h

theorem liftedTower_mul_tail (f g : IntegralRing) {j : ℕ} (hj : j ≤ 8) :
    liftedTower f g j * towerTail f g j = ofInteger (realDenominator f g) := by
  rw [liftedTower_prefix f g hj, towerTail, mul_assoc, Finset.prod_range_mul_prod_Ico _ hj]
  exact gram_mul_complement f g

theorem liftedTower_eval {z : ℂ} (hz : z ^ 512 = -1) (f g : IntegralRing) (j : ℕ) :
    integralEval hz (liftedTower f g j) =
      (normTower 9 (gramPolynomial f g) j).eval₂ (Int.castRingHom ℂ) (z ^ (2 ^ j)) := by
  unfold liftedTower
  rw [Polynomial.hom_eval₂, map_pow]
  have hcomp : (integralEval hz).comp ofInteger = Int.castRingHom ℂ := by ext; simp
  rw [hcomp]
  simp only [integralEval, Negacyclic.evaluate_generator]

private theorem evaluate_eq_of_root_eq {z w : ℂ} (h : z = w) (hz : z ^ 512 = -1)
    (hw : w ^ 512 = -1) (b : IntegralRing) : integralEval hz b = integralEval hw b := by
  subst w
  rfl

private theorem gram_eq_of_root_eq {z w : ℂ} (h : z = w) (hz : z ^ 512 = -1)
    (hw : w ^ 512 = -1) (f g : IntegralRing) : gramValue hz f g = gramValue hw f g := by
  subst w
  rfl

private theorem halfGram_at_mod (f g : IntegralRing) (i : ℕ) :
    halfGram f g i = halfGram f g (i % 256) := by
  have help : (root1024 ^ 4 : ℂ) ^ i = (root1024 ^ 4 : ℂ) ^ (i % 256) := by
    calc
      _ = (root1024 ^ 4 : ℂ) ^ (i % 256 + 256 * (i / 256)) := by rw [Nat.mod_add_div]
      _ = _ := by rw [pow_add, pow_mul, root1024_pow4_primitive.pow_eq_one, one_pow, mul_one]
  have he : rootInHalf i = rootInHalf (i % 256) := by simp only [rootInHalf, help]
  exact gram_eq_of_root_eq he _ _ f g

private theorem sum_shifted_halfGram (f g : IntegralRing) (a : Fin 256) :
    (∑ i ∈ Finset.range 256, halfGram f g ((a : ℕ) + i)) = 256 * inputEnergy f g := by
  rw [← sum_halfGram, Finset.sum_range (fun i => halfGram f g ((a : ℕ) + i)),
    Finset.sum_range (halfGram f g)]
  let e : Fin 256 ≃ Fin 256 := Equiv.addLeft a
  apply Fintype.sum_equiv e
  intro i
  exact halfGram_at_mod f g _

private def towerFiber (j : ℕ) : Finset ℕ :=
  (Finset.range (2 ^ j)).image (fun i => 2 ^ (8 - j) * i)

private theorem towerFiber_subset {j : ℕ} (hj : j ≤ 8) :
    towerFiber j ⊆ Finset.range 256 := by
  intro i hi
  obtain ⟨k, hk, rfl⟩ := Finset.mem_image.mp hi
  have hd : (2 : ℕ) ^ (8 - j) * 2 ^ j = 256 := by rw [← pow_add, Nat.sub_add_cancel hj]; decide
  exact Finset.mem_range.mpr ((Nat.mul_lt_mul_of_pos_left (Finset.mem_range.mp hk)
    (by positivity)).trans_eq hd)

private theorem towerFiber_card (j : ℕ) : (towerFiber j).card = 2 ^ j := by
  rw [towerFiber, Finset.card_image_of_injective _ (mul_right_injective₀ (by positivity)),
    Finset.card_range]

private theorem halfGram_root_mul (a i : ℕ) : rootInHalf a * (root1024 ^ 4) ^ i =
    rootInHalf (a + i) := by rw [rootInHalf, rootInHalf, pow_add, mul_assoc]

private theorem liftedTower_halfGram (f g : IntegralRing) {j : ℕ} (hj : j ≤ 8) (a : ℕ) :
    integralEval (rootInHalf_pow512 a) (liftedTower f g j) =
      ((∏ i ∈ towerFiber j, halfGram f g (a + i) : ℝ) : ℂ) := by
  let d : ℕ := 2 ^ (8 - j)
  have hd : 256 = d * 2 ^ j := by dsimp only [d]; rw [← pow_add, Nat.sub_add_cancel hj]; decide
  have hu := root1024_pow4_primitive.pow (by decide : 0 < 256) hd
  rw [liftedTower_eval,
    normTower_eval_prod (Int.castRingHom ℂ) (gramPolynomial f g) 9 j (by omega)
      (rootInHalf_pow512 a) hu, Complex.ofReal_prod]
  rw [towerFiber, Finset.prod_image (fun _ _ _ _ h =>
    (mul_right_injective₀ (by positivity : d ≠ 0)) h)]
  apply Finset.prod_congr rfl
  intro i _
  rw [← pow_mul, halfGram_root_mul, gramPolynomial_eval]
  rfl

private theorem liftedTail_halfGram {f g : IntegralRing} (hcop : IsCoprime f g)
    {j : ℕ} (hj : j ≤ 8) (a : ℕ) :
    integralEval (rootInHalf_pow512 a) (towerTail f g j) =
      ((∏ i ∈ Finset.range 256 \ towerFiber j, halfGram f g (a + i) : ℝ) : ℂ) := by
  let e := integralEval (rootInHalf_pow512 a)
  have h := congrArg e (liftedTower_mul_tail f g hj)
  simp only [map_mul] at h
  have hs := liftedTower_halfGram f g hj a
  have hfull : e (ofInteger (realDenominator f g)) =
      ((∏ i ∈ Finset.range 256, halfGram f g (a + i) : ℝ) : ℂ) := by
    have hb := liftedTower_halfGram f g (j := 8) le_rfl a
    have hf : towerFiber 8 = Finset.range 256 := by simp [towerFiber]
    rw [liftedTower, gram_eighth_scalar, eval₂_C, hf] at hb
    exact hb
  have hn : e (liftedTower f g j) ≠ 0 := by
    change integralEval (rootInHalf_pow512 a) (liftedTower f g j) ≠ 0
    rw [hs]
    exact Complex.ofReal_ne_zero.mpr (Finset.prod_pos fun i _ =>
      gramValue_pos (rootInHalf_pow512 _) hcop).ne'
  apply mul_left_cancel₀ hn
  rw [h, hfull]
  change _ = integralEval (rootInHalf_pow512 a) (liftedTower f g j) * _
  rw [hs, ← Complex.ofReal_mul, mul_comm, Finset.prod_sdiff (towerFiber_subset hj)]

private theorem product_bound_of_sum {ι : Type*} (s : Finset ι) (a : ι → ℝ) (S : ℝ)
    (hs : 0 < s.card) (ha : ∀ i ∈ s, 0 ≤ a i) (hS : ∑ i ∈ s, a i ≤ S) :
    (∏ i ∈ s, a i) ≤ (S / (s.card : ℝ)) ^ s.card := by
  have hsc : (0 : ℝ) < s.card := by exact_mod_cast hs
  have h := Real.geom_mean_le_arith_mean s (fun _ => 1) a
    (by intros; positivity) (by simpa using hsc) ha
  have hmean : (∏ i ∈ s, a i) ^ ((s.card : ℝ)⁻¹) ≤ (∑ i ∈ s, a i) / s.card := by
    simpa [Real.rpow_one] using h
  have hn := Finset.prod_nonneg ha
  have hp := pow_le_pow_left₀ (Real.rpow_nonneg hn _)
    (hmean.trans (div_le_div_of_nonneg_right hS hsc.le)) s.card
  rwa [← Real.rpow_natCast, ← Real.rpow_mul hn, inv_mul_cancel₀ hsc.ne', Real.rpow_one] at hp

private theorem halfGram_product_bound {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822)
    (a : Fin 256) (s : Finset ℕ) (hs : s ⊆ Finset.range 256) (hcard : 0 < s.card) :
    (∏ i ∈ s, halfGram f g ((a : ℕ) + i)) ≤
      ((256 : ℝ) * 16822 / (s.card : ℝ)) ^ s.card := by
  have hnonneg (i : ℕ) : 0 ≤ halfGram f g ((a : ℕ) + i) := by
    unfold halfGram gramValue
    positivity
  apply product_bound_of_sum _ _ _ hcard (fun i _ => hnonneg i)
  calc
    _ ≤ ∑ i ∈ Finset.range 256, halfGram f g ((a : ℕ) + i) :=
      Finset.sum_le_sum_of_subset_of_nonneg hs (fun i _ _ => hnonneg i)
    _ = 256 * inputEnergy f g := sum_shifted_halfGram f g a
    _ ≤ _ := mul_le_mul_of_nonneg_left hshort (by positivity)

theorem eval_bound_from_half (b : IntegralRing) {M : ℝ}
    (h : ∀ a : Fin 256, ‖integralEval (rootInHalf_pow512 a) b‖ ≤ M) (i : Fin 512) :
    ‖integralEval (negacyclicRoot_pow512 i) b‖ ≤ M := by
  have hi : (i : ℕ) < 512 := i.isLt
  let a := (i : ℕ) / 2
  have ha : a < 256 := by omega
  have hparity : (i : ℕ) = 2 * a ∨ (i : ℕ) = 2 * a + 1 := by omega
  rcases hparity with he | ho
  · have hz : negacyclicRoot i = rootInHalf a := by rw [he, negacyclicRoot_even]
    rw [evaluate_eq_of_root_eq hz _ (rootInHalf_pow512 a) b]
    exact h ⟨a, ha⟩
  · let c : Fin 256 := ⟨255 - a, by omega⟩
    have hc : 511 - 2 * (c : ℕ) = (i : ℕ) := by dsimp [c]; omega
    have hz := negacyclicRoot_reflect (i := 2 * (c : ℕ)) (by omega)
    rw [hc, negacyclicRoot_even] at hz
    have hroot : (conj (rootInHalf c)) ^ 512 = -1 := hz ▸ negacyclicRoot_pow512 i
    have hv := integralEval_conjugate (rootInHalf_pow512 c) hroot b
    rw [evaluate_eq_of_root_eq hz _ hroot b, hv, Complex.norm_conj]
    exact h c

theorem liftedTower_spectral {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822)
    {j : ℕ} (hj : j ≤ 8) (i : Fin 512) :
    ‖integralEval (negacyclicRoot_pow512 i) (liftedTower f g j)‖ ≤
      ((256 : ℝ) * 16822 / ((2 ^ j : ℕ) : ℝ)) ^ (2 ^ j : ℕ) := by
  apply eval_bound_from_half _ _ i
  intro a
  rw [liftedTower_halfGram f g hj, Complex.norm_real, Real.norm_eq_abs, abs_of_nonneg]
  · have hcard := towerFiber_card j
    have h := halfGram_product_bound hshort a (towerFiber j) (towerFiber_subset hj)
      (hcard.symm ▸ (by positivity : 0 < (2 : ℕ)^j))
    simpa only [hcard] using h
  · exact Finset.prod_nonneg fun _ _ => add_nonneg (sq_nonneg _) (sq_nonneg _)

theorem towerTail_spectral {f g : IntegralRing} (hcop : IsCoprime f g)
    (hshort : inputEnergy f g ≤ 16822) {j : ℕ} (hj : j < 8) (i : Fin 512) :
    ‖integralEval (negacyclicRoot_pow512 i) (towerTail f g j)‖ ≤
      ((256 : ℝ) * 16822 / ((256 - 2 ^ j : ℕ) : ℝ)) ^ (256 - 2 ^ j : ℕ) := by
  apply eval_bound_from_half _ _ i
  intro a
  rw [liftedTail_halfGram hcop hj.le, Complex.norm_real, Real.norm_eq_abs, abs_of_nonneg]
  · let s := Finset.range 256 \ towerFiber j
    have hs : s ⊆ Finset.range 256 := Finset.sdiff_subset
    have hcard : s.card = 256 - 2 ^ j := by
      dsimp only [s]
      rw [Finset.card_sdiff_of_subset (towerFiber_subset hj.le), towerFiber_card, Finset.card_range]
    have ht : (2 : ℕ)^j < 256 := pow_lt_pow_right₀ (by decide : (1 : ℕ) < 2) hj
    have h := halfGram_product_bound hshort a s hs (hcard.symm ▸ Nat.sub_pos_of_lt ht)
    simpa only [s, hcard] using h
  · exact Finset.prod_nonneg fun _ _ => add_nonneg (sq_nonneg _) (sq_nonneg _)

theorem integralCoeff_bound_of_spectral (b : IntegralRing) (M : ℤ)
    (h : ∀ i : Fin 512, ‖integralEval (negacyclicRoot_pow512 i) b‖ ≤ (M : ℝ)) (i : Fin 512) :
    |integralCoeffs b i| ≤ M := by
  have hv := coefficient_norm_le_of_eval_bound (Int.castRingHom ℂ) b h i
  simpa only [Int.coe_castRingHom, Complex.norm_intCast, ← Int.cast_abs, Int.cast_le] using hv

theorem tower_limb_width {t bits : ℕ} (ht : 0 < t)
    (h : (256 * 16822 : ℕ)^t < 2 ^ bits * t ^ t) :
    ((256 : ℝ) * 16822 / (t : ℝ)) ^ t < ((2 : ℤ)^bits : ℝ) := by
  have hR : ((256 : ℝ) * 16822) ^ t < ((2 : ℤ)^bits : ℝ) * (t : ℝ) ^ t := by
    exact_mod_cast h
  rw [div_pow]
  exact (div_lt_iff₀ (by positivity)).mpr hR

end

end LambeFormal
