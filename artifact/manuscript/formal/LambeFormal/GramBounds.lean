import LambeFormal.Spectrum
import LambeFormal.CanonicalSolution
import Mathlib.Analysis.MeanInequalities
import Mathlib.Tactic.Linarith

/-! The shortness predicate bounds the sum of the Gram values over one root per conjugate pair. -/

open Polynomial
open scoped ComplexConjugate

set_option maxRecDepth 4096

namespace LambeFormal

noncomputable section

def inputEnergy (f g : IntegralRing) : ℝ :=
  ∑ i : Fin 512, ((integralCoeffs f i : ℝ) ^ 2 + (integralCoeffs g i : ℝ) ^ 2)

def halfGram (f g : IntegralRing) (i : ℕ) : ℝ :=
  gramValue (rootInHalf_pow512 i) f g

def fullGram (f g : IntegralRing) (i : ℕ) : ℝ :=
  gramValue (negacyclicRoot_pow512 i) f g

theorem integralEval_conjugate {z : ℂ} (hz : z ^ 512 = -1)
    (hc : (conj z) ^ 512 = -1) (a : IntegralRing) :
    integralEval hc a = conj (integralEval hz a) := by
  have h : integralEval hc = (starRingEnd ℂ).comp (integralEval hz) := by
    apply AdjoinRoot.ringHom_ext
    · ext x
      simp [integralEval]
    · simp [integralEval]
  exact DFunLike.congr_fun h a

theorem gramValue_conjugate {z : ℂ} (hz : z ^ 512 = -1)
    (hc : (conj z) ^ 512 = -1) (f g : IntegralRing) :
    gramValue hc f g = gramValue hz f g := by
  simp [gramValue, integralEval_conjugate hz hc]

theorem negacyclicRoot_even (i : ℕ) : negacyclicRoot (2 * i) = rootInHalf i := by
  rw [negacyclicRoot, rootInHalf, pow_mul, ← pow_mul (root1024 : ℂ) 2 2]

theorem negacyclicRoot_reflect {i : ℕ} (hi : i < 512) :
    negacyclicRoot (511 - i) = conj (negacyclicRoot i) := by
  have h : negacyclicRoot i * negacyclicRoot (511 - i) = 1 := by
    calc
      _ = (root1024 ^ 2) * ((root1024 ^ 2) ^ i * (root1024 ^ 2) ^ (511 - i)) := by
        simp only [negacyclicRoot, pow_two]
        ac_rfl
      _ = (root1024 ^ 2) ^ 512 := by
        rw [← pow_add, show i + (511 - i) = 511 by omega, ← pow_succ']
      _ = 1 := root1024_pow2_primitive.pow_eq_one
  have hn : negacyclicRoot i ≠ 0 := left_ne_zero_of_mul_eq_one h
  exact mul_left_cancel₀ hn (h.trans (negacyclicRoot_mul_conj i).symm)

private theorem gramValue_congr {z w : ℂ} (h : z = w) (hz : z ^ 512 = -1)
    (hw : w ^ 512 = -1) (f g : IntegralRing) : gramValue hz f g = gramValue hw f g := by
  subst w
  rfl

theorem fullGram_even (f g : IntegralRing) (i : ℕ) :
    fullGram f g (2 * i) = halfGram f g i :=
  gramValue_congr (negacyclicRoot_even i) _ _ f g

theorem fullGram_odd (f g : IntegralRing) {i : ℕ} (hi : i < 256) :
    fullGram f g (2 * i + 1) = halfGram f g (255 - i) := by
  have he : 511 - 2 * (255 - i) = 2 * i + 1 := by omega
  have hz := negacyclicRoot_reflect (i := 2 * (255 - i)) (by omega)
  rw [he, negacyclicRoot_even] at hz
  have hc : (conj (rootInHalf (255 - i))) ^ 512 = -1 :=
    hz ▸ negacyclicRoot_pow512 (2 * i + 1)
  exact (gramValue_congr hz _ hc f g).trans
    (gramValue_conjugate (rootInHalf_pow512 (255 - i)) hc f g)

private theorem sum_range_double (a : ℕ → ℝ) (m : ℕ) :
    (∑ i ∈ Finset.range (2 * m), a i) =
      (∑ i ∈ Finset.range m, a (2 * i)) + ∑ i ∈ Finset.range m, a (2 * i + 1) := by
  induction m with
  | zero => simp
  | succ m ih =>
    rw [show 2 * (m + 1) = 2 * m + 1 + 1 by omega]
    simp only [Finset.sum_range_succ]
    rw [ih]
    ac_rfl

theorem sum_over_gram_conjugate_pairs (f g : IntegralRing) (φ : ℝ → ℝ) :
    (∑ i : Fin 512, φ (fullGram f g i)) =
      2 * ∑ i ∈ Finset.range 256, φ (halfGram f g i) := by
  let a (i : ℕ) := φ (fullGram f g i)
  let b (i : ℕ) := φ (halfGram f g i)
  have he : (∑ i ∈ Finset.range 256, a (2 * i)) = ∑ i ∈ Finset.range 256, b i :=
    Finset.sum_congr rfl fun i _ => congrArg φ (fullGram_even f g i)
  have ho : (∑ i ∈ Finset.range 256, a (2 * i + 1)) = ∑ i ∈ Finset.range 256, b i := by
    calc
      _ = ∑ i ∈ Finset.range 256, b (256 - 1 - i) :=
        Finset.sum_congr rfl fun i hi => congrArg φ (fullGram_odd f g (Finset.mem_range.mp hi))
      _ = _ := Finset.sum_range_reflect b 256
  calc
    _ = ∑ i ∈ Finset.range (2 * 256), a i := (Finset.sum_range a).symm
    _ = _ := sum_range_double a 256
    _ = _ := (congrArg₂ (· + ·) he ho).trans (two_mul _).symm

theorem sum_fullGram (f g : IntegralRing) :
    (∑ i : Fin 512, fullGram f g i) = 512 * inputEnergy f g := by
  simp only [fullGram, gramValue, integralEval, inputEnergy, Finset.sum_add_distrib, mul_add]
  rw [parseval_negacyclic, parseval_negacyclic]
  simp only [Int.coe_castRingHom, Complex.norm_intCast, sq_abs]

theorem sum_halfGram (f g : IntegralRing) :
    (∑ i ∈ Finset.range 256, halfGram f g i) = 256 * inputEnergy f g := by
  have h : (∑ i : Fin 512, fullGram f g i) = 2 * ∑ i ∈ Finset.range 256, halfGram f g i :=
    sum_over_gram_conjugate_pairs f g id
  rw [sum_fullGram] at h
  linarith only [h]

theorem realDenominator_le_pow_of_short {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822) :
    (realDenominator f g : ℝ) ≤ (16822 : ℝ) ^ (256 : ℕ) := by
  let s := Finset.range 256
  let a := halfGram f g
  have ha (i : ℕ) (_ : i ∈ s) : 0 ≤ a i := by
    simp only [a, halfGram, gramValue]
    positivity
  have h := Real.geom_mean_le_arith_mean s (fun _ => 1) a
    (by intros; positivity) (by simp [s]) ha
  have hmean : (∏ i ∈ s, a i) ^ ((256 : ℝ)⁻¹) ≤ (∑ i ∈ s, a i) / 256 := by
    simpa [s, Real.rpow_one] using h
  have hbound : (∑ i ∈ s, a i) / 256 ≤ 16822 := by
    change (∑ i ∈ Finset.range 256, halfGram f g i) / 256 ≤ _
    rw [sum_halfGram]
    linarith only [hshort]
  have hn : 0 ≤ ∏ i ∈ s, a i := Finset.prod_nonneg ha
  have hp := pow_le_pow_left₀ (Real.rpow_nonneg hn _) (hmean.trans hbound) 256
  have hr : ((∏ i ∈ s, a i) ^ ((256 : ℝ)⁻¹)) ^ (256 : ℕ) = ∏ i ∈ s, a i := by
    rw [← Real.rpow_natCast, ← Real.rpow_mul hn]
    norm_num [Real.rpow_one]
  rw [hr] at hp
  exact (realDenominator_product f g).trans_le hp

set_option exponentiation.threshold 4096 in
theorem realDenominator_lt_of_short {f g : IntegralRing} (hshort : inputEnergy f g ≤ 16822) :
    realDenominator f g < (2 : ℤ) ^ 3594 := by
  have hn : (16822 : ℤ) ^ 256 < (2 : ℤ) ^ 3594 := by decide
  have hr : (realDenominator f g : ℝ) ≤ (((16822 : ℤ) ^ 256 : ℤ) : ℝ) := by
    simpa only [Int.cast_pow, Int.cast_ofNat] using realDenominator_le_pow_of_short hshort
  exact (Int.cast_le.mp hr).trans_lt hn

end

end LambeFormal
