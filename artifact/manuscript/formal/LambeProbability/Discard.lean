import Mathlib.Algebra.BigOperators.Field
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Data.Fintype.Card
import Mathlib.Basic.Real.Basic
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Ring

namespace LambeProbability

open Finset

variable {K : Type*} [Fintype K]

noncomputable def discardNormalizer (μ p : K → ℝ) : ℝ := ∑ j, μ j * p j

noncomputable def discardLaw (μ p : K → ℝ) (k : K) : ℝ :=
  μ k * p k / discardNormalizer μ p

theorem discard_normalizer_bounds
    (μ p : K → ℝ) (p₀ H : ℝ)
    (hμ : (∑ j, μ j) = 1) (hμ0 : ∀ j, 0 ≤ μ j)
    (hp : ∀ j, |p j - p₀| ≤ H) :
    p₀ - H ≤ discardNormalizer μ p ∧
      discardNormalizer μ p ≤ p₀ + H := by
  have hlo : ∀ j, p₀ - H ≤ p j := by
    intro j
    have h := (abs_le.mp (hp j)).1
    linarith
  have hhi : ∀ j, p j ≤ p₀ + H := by
    intro j
    have h := (abs_le.mp (hp j)).2
    linarith
  constructor
  · unfold discardNormalizer
    have hs : (∑ j, μ j * (p₀ - H)) = p₀ - H := by
      rw [← sum_mul, hμ, one_mul]
    rw [← hs]
    exact Finset.sum_le_sum (fun j _ =>
      mul_le_mul_of_nonneg_left (hlo j) (hμ0 j))
  · unfold discardNormalizer
    have hs : (∑ j, μ j * (p₀ + H)) = p₀ + H := by
      rw [← sum_mul, hμ, one_mul]
    rw [← hs]
    exact Finset.sum_le_sum (fun j _ =>
      mul_le_mul_of_nonneg_left (hhi j) (hμ0 j))

theorem discard_pointwise_bound
    (μ p : K → ℝ) (p₀ H : ℝ)
    (hμ : (∑ j, μ j) = 1) (hμ0 : ∀ j, 0 ≤ μ j)
    (hH0 : 0 ≤ H) (hHp : H < p₀)
    (hp : ∀ j, |p j - p₀| ≤ H) :
    ∀ k, |discardLaw μ p k - μ k| ≤
      (2 * H / (p₀ - H)) * μ k := by
  intro k
  have hb := discard_normalizer_bounds μ p p₀ H hμ hμ0 hp
  have hz : 0 < discardNormalizer μ p :=
    lt_of_lt_of_le (sub_pos.mpr hHp) hb.1
  have hdiff : |p k - discardNormalizer μ p| ≤ 2 * H := by
    apply (abs_le).2
    constructor
    · have hk := (abs_le.mp (hp k)).1
      linarith [hb.2]
    · have hk := (abs_le.mp (hp k)).2
      linarith [hb.1]
  unfold discardLaw
  rw [show μ k * p k / discardNormalizer μ p - μ k =
      μ k * (p k - discardNormalizer μ p) / discardNormalizer μ p by
        field_simp [hz.ne']]
  rw [abs_div, abs_mul, abs_of_pos hz]
  have hμk : 0 ≤ μ k := hμ0 k
  rw [abs_of_nonneg hμk]
  have hden : p₀ - H ≤ discardNormalizer μ p := hb.1
  have hfrac : |p k - discardNormalizer μ p| / discardNormalizer μ p ≤
      2 * H / (p₀ - H) := by
    exact (div_le_div_of_nonneg_right hdiff hz.le).trans
      (div_le_div_of_nonneg_left (by positivity) (sub_pos.mpr hHp) hden)
  rw [mul_div_assoc, mul_comm _ (μ k)]
  exact mul_le_mul_of_nonneg_left hfrac hμk

theorem discard_pointwise_bound_of_law
    (μ p : K → ℝ) (p₀ H : ℝ)
    (hμ : (∑ j, μ j) = 1) (hμ0 : ∀ j, 0 ≤ μ j)
    (hH0 : 0 ≤ H) (hHp : H < p₀)
    (hp : ∀ j, |p j - p₀| ≤ H) :
    ∀ k, |discardLaw μ p k - μ k| ≤
      (2 * H / (p₀ - H)) * discardLaw μ p k := by
  intro k
  have hb := discard_normalizer_bounds μ p p₀ H hμ hμ0 hp
  have hz : 0 < discardNormalizer μ p :=
    lt_of_lt_of_le (sub_pos.mpr hHp) hb.1
  have hpk : 0 < p k := by
    have hk := (abs_le.mp (hp k)).1
    linarith
  have hdiff : |p k - discardNormalizer μ p| ≤ 2 * H := by
    apply (abs_le).2
    constructor
    · have hk := (abs_le.mp (hp k)).1
      linarith [hb.2]
    · have hk := (abs_le.mp (hp k)).2
      linarith [hb.1]
  unfold discardLaw
  rw [show μ k * p k / discardNormalizer μ p - μ k =
      μ k * (p k - discardNormalizer μ p) / discardNormalizer μ p by
        field_simp [hz.ne']]
  rw [abs_div, abs_mul, abs_of_nonneg (hμ0 k), abs_of_pos hz]
  have hratio : |p k - discardNormalizer μ p| / p k ≤
      2 * H / (p₀ - H) := by
    have hden : p₀ - H ≤ p k := by linarith [(abs_le.mp (hp k)).1]
    exact (div_le_div_of_nonneg_right hdiff hpk.le).trans
      (div_le_div_of_nonneg_left (by positivity) (sub_pos.mpr hHp) hden)
  calc
    μ k * |p k - discardNormalizer μ p| / discardNormalizer μ p =
        (μ k * p k / discardNormalizer μ p) *
          (|p k - discardNormalizer μ p| / p k) := by
            field_simp [hz.ne', hpk.ne']
    _ ≤ discardLaw μ p k * (2 * H / (p₀ - H)) := by
      apply mul_le_mul_of_nonneg_left hratio
      exact div_nonneg (mul_nonneg (hμ0 k) (le_of_lt hpk)) (le_of_lt hz)
    _ = (2 * H / (p₀ - H)) * discardLaw μ p k := by ring

end LambeProbability
