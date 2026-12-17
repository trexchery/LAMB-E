import Mathlib.Data.Rat.Floor
import Mathlib.Algebra.Order.Field.Basic
import Mathlib.Algebra.BigOperators.Group.Finset.Basic
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Data.Fintype.Card
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Ring

/-!
# Theorem 2 · Exact canonical correction

Manuscript `LAMB-E.typ` at commit `8fde8a844964d6ee78511e7b533efc08c5fd5df1`,
section “A short solution with exact rounding”, claim **Theorem 2 · Exact correction**.

The private correction, for one coefficient `c = a / H` with `H > 0` and `|c| < 3/2`, is

* `X = 2 a + (2 s - 1) H`
* `k = 1 - s - [X < 0]`

where `s ∈ {0,1}` equals `[c < 0]` whenever `|c| ≥ 1/2`, and may be either bit when
`|c| < 1/2`. The manuscript rounds by `rnd(c) = ⌊c + 1/2⌋`, ties toward the larger
integer: the value at `-1/2` is `0` and the value at `+1/2` is `1`. That integer is
the unique `k` with `c - k ∈ [-1/2, 1/2)`.

The Newton sign estimate `‖E U / 2^p - c‖_∞ ≤ 2^{-154} sp(c) < 768 · 2^{-154}` is not
re-proved as a spectral-norm statement. What is proved is the numerical comparison
`768 · 2^{-154} < 1/2`, the `ℓ₁` bound behind the constant `768`, and the sign
stability lemma the manuscript applies once that error is smaller than `1/2`.
-/

open Finset

namespace LambeFormal

/-- Nearest integer, ties toward `+∞`. Manuscript: `rnd(a) = ⌊a + 1/2⌋`. -/
def rnd (c : ℚ) : ℤ := ⌊c + (1 : ℚ) / 2⌋

/-- The three-way index of the half-open cell of length 1 inside `(-3/2, 3/2)`. -/
def canonicalIndex (H a : ℤ) : ℤ :=
  if 2 * a < -H then -1 else if 2 * a < H then 0 else 1

/-- Manuscript boundary bit. `s = 0` or `s = 1`. -/
def boundaryCorrection (H a : ℤ) (s : ℕ) : ℤ :=
  let X := 2 * a + ((2 * (s : ℤ) - 1) * H)
  (1 - (s : ℤ)) - (if X < 0 then (1 : ℤ) else 0)

theorem floor_div_add_half_iff (H a m : ℤ) (hH : 0 < H) :
    ⌊(a : ℚ) / (H : ℚ) + (1 : ℚ) / 2⌋ = m ↔
      (2 * m - 1) * H ≤ 2 * a ∧ 2 * a < (2 * m + 1) * H := by
  have hHq : (0 : ℚ) < (H : ℚ) := by exact_mod_cast hH
  rw [Int.floor_eq_iff]
  constructor
  · intro ⟨hlo, hhi⟩
    constructor
    · have h2 : (2 : ℚ) * ((a : ℚ) / H) = (2 * (a : ℚ)) / H := by field_simp
      have h1 : ((2 * m - 1 : ℤ) : ℚ) ≤ (2 : ℚ) * ((a : ℚ) / H) := by
        have hmul := mul_le_mul_of_nonneg_left hlo (show (0 : ℚ) ≤ 2 by norm_num)
        push_cast
        linarith
      rw [h2] at h1
      have h3 : ((2 * m - 1 : ℤ) : ℚ) * H ≤ 2 * (a : ℚ) :=
        (le_div_iff₀ hHq).mp h1
      exact_mod_cast h3
    · have h2 : (2 : ℚ) * ((a : ℚ) / H) = (2 * (a : ℚ)) / H := by field_simp
      have h1 : (2 : ℚ) * ((a : ℚ) / H) < ((2 * m + 1 : ℤ) : ℚ) := by
        have hmul := mul_lt_mul_of_pos_left hhi (show (0 : ℚ) < 2 by norm_num)
        push_cast
        linarith
      rw [h2] at h1
      have h3 : 2 * (a : ℚ) < ((2 * m + 1 : ℤ) : ℚ) * H :=
        (div_lt_iff₀ hHq).mp h1
      exact_mod_cast h3
  · intro ⟨hlo, hhi⟩
    have hloq : ((2 * m - 1 : ℤ) : ℚ) * (H : ℚ) ≤ 2 * (a : ℚ) := by exact_mod_cast hlo
    have hhiq : 2 * (a : ℚ) < ((2 * m + 1 : ℤ) : ℚ) * (H : ℚ) := by exact_mod_cast hhi
    have h2 : (2 : ℚ) * ((a : ℚ) / H) = (2 * (a : ℚ)) / H := by field_simp
    have hlo' : ((2 * m - 1 : ℤ) : ℚ) ≤ (2 : ℚ) * ((a : ℚ) / H) := by
      rw [h2]
      exact (le_div_iff₀ hHq).mpr hloq
    have hhi' : (2 : ℚ) * ((a : ℚ) / H) < ((2 * m + 1 : ℤ) : ℚ) := by
      rw [h2]
      exact (div_lt_iff₀ hHq).mpr hhiq
    push_cast at hlo' hhi'
    constructor <;> linarith

theorem canonicalIndex_scaled (H a : ℤ) (_hH : 0 < H)
    (hdom : -3 * H < 2 * a ∧ 2 * a < 3 * H) :
    (2 * canonicalIndex H a - 1) * H ≤ 2 * a ∧
      2 * a < (2 * canonicalIndex H a + 1) * H := by
  unfold canonicalIndex
  split_ifs with hlt hmid
  · have hl : (2 * (-1 : ℤ) - 1) * H = -3 * H := by ring
    have hr : (2 * (-1 : ℤ) + 1) * H = -H := by ring
    rw [hl, hr]
    constructor
    · omega
    · exact hlt
  · have hl : (2 * (0 : ℤ) - 1) * H = -H := by ring
    have hr : (2 * (0 : ℤ) + 1) * H = H := by ring
    rw [hl, hr]
    constructor
    · omega
    · exact hmid
  · have hl : (2 * (1 : ℤ) - 1) * H = H := by ring
    have hr : (2 * (1 : ℤ) + 1) * H = 3 * H := by ring
    rw [hl, hr]
    constructor
    · omega
    · exact hdom.2

theorem cell_forces_index (H a m : ℤ) (hH : 0 < H)
    (hdom : -3 * H < 2 * a ∧ 2 * a < 3 * H)
    (hm : (2 * m - 1) * H ≤ 2 * a ∧ 2 * a < (2 * m + 1) * H) :
    m = canonicalIndex H a := by
  have hlt2 : m < 2 := by
    by_contra h
    have hm2 : 2 ≤ m := by omega
    have hcoe : (3 : ℤ) ≤ 2 * m - 1 := by omega
    have hmul : 3 * H ≤ (2 * m - 1) * H :=
      mul_le_mul_of_nonneg_right hcoe (Int.le_of_lt hH)
    have hle : 3 * H ≤ 2 * a := le_trans hmul hm.1
    omega
  have hgt : -2 < m := by
    by_contra h
    have hm2 : m ≤ -2 := by omega
    have hcoe : 2 * m + 1 ≤ -3 := by omega
    have hmul : (2 * m + 1) * H ≤ -3 * H :=
      mul_le_mul_of_nonneg_right hcoe (Int.le_of_lt hH)
    have : 2 * a < -3 * H := lt_of_lt_of_le hm.2 hmul
    omega
  have hmval : m = -1 ∨ m = 0 ∨ m = 1 := by omega
  rcases hmval with rfl | rfl | rfl
  · have hr : (2 * (-1 : ℤ) + 1) * H = -H := by ring
    have hlt : 2 * a < -H := by simpa [hr] using hm.2
    simp [canonicalIndex, hlt]
  · have hl0 : (2 * (0 : ℤ) - 1) * H = -H := by ring
    have hr0 : (2 * (0 : ℤ) + 1) * H = H := by ring
    have hlo : -H ≤ 2 * a := by simpa [hl0] using hm.1
    have hhi : 2 * a < H := by simpa [hr0] using hm.2
    have hnot : ¬ 2 * a < -H := by omega
    simp [canonicalIndex, hnot, hhi]
  · have hl1 : (2 * (1 : ℤ) - 1) * H = H := by ring
    have hlo : H ≤ 2 * a := by simpa [hl1] using hm.1
    have hnot1 : ¬ 2 * a < -H := by omega
    have hnot2 : ¬ 2 * a < H := by omega
    simp [canonicalIndex, hnot1, hnot2]

/-- Unique integer whose translate lands in the half-open cell `[-1/2, 1/2)`. -/
theorem exists_unique_half_open_cell (c : ℚ) :
    ∃! k : ℤ, (k : ℚ) - (1 : ℚ) / 2 ≤ c ∧ c < (k : ℚ) + (1 : ℚ) / 2 := by
  refine ⟨rnd c, ?_, ?_⟩
  · have hk : ⌊c + (1 : ℚ) / 2⌋ = rnd c := rfl
    rw [Int.floor_eq_iff] at hk
    rcases hk with ⟨hlo, hhi⟩
    constructor <;> linarith
  · intro m hm
    have hk : ⌊c + (1 : ℚ) / 2⌋ = rnd c := rfl
    rw [Int.floor_eq_iff] at hk
    rcases hk with ⟨hlo, hhi⟩
    have hcellLo : (rnd c : ℚ) - (1 : ℚ) / 2 ≤ c := by linarith
    have hcellHi : c < (rnd c : ℚ) + (1 : ℚ) / 2 := by linarith
    have h1 : (m : ℚ) < (rnd c : ℚ) + 1 := by linarith [hm.2, hcellLo]
    have h2 : (rnd c : ℚ) < (m : ℚ) + 1 := by linarith [hm.1, hcellHi]
    have h1i : m < rnd c + 1 := by exact_mod_cast h1
    have h2i : rnd c < m + 1 := by exact_mod_cast h2
    have hle1 : m ≤ rnd c := (Int.lt_add_one_iff).mp h1i
    have hle2 : rnd c ≤ m := (Int.lt_add_one_iff).mp h2i
    exact le_antisymm hle1 hle2

theorem rnd_eq_cell (k : ℤ) :
    rnd (k : ℚ) = k := by
  rw [rnd, Int.floor_eq_iff]
  constructor <;> linarith

theorem rnd_pos_half_tie : rnd ((1 : ℚ) / 2) = 1 := by
  rw [rnd, Int.floor_eq_iff]
  norm_num

theorem rnd_neg_half_tie : rnd (-((1 : ℚ) / 2)) = 0 := by
  rw [rnd, Int.floor_eq_iff]
  norm_num

theorem rnd_zero_on_central (c : ℚ) (hlo : -((1 : ℚ) / 2) ≤ c) (hhi : c < (1 : ℚ) / 2) :
    rnd c = 0 := by
  unfold rnd
  rw [Int.floor_eq_iff]
  constructor <;> linarith

theorem rnd_eq_canonicalIndex (H a : ℤ) (hH : 0 < H)
    (hdom : -3 * H < 2 * a ∧ 2 * a < 3 * H) :
    rnd ((a : ℚ) / (H : ℚ)) = canonicalIndex H a := by
  have h := (floor_div_add_half_iff H a (canonicalIndex H a) hH).mpr
    (canonicalIndex_scaled H a hH hdom)
  simpa [rnd] using h

private theorem boundary_s0 (H a : ℤ) :
    boundaryCorrection H a 0 = (if 2 * a < H then 0 else 1) := by
  norm_num [boundaryCorrection]
  split_ifs <;> omega

private theorem boundary_s1 (H a : ℤ) :
    boundaryCorrection H a 1 = (if 2 * a < -H then -1 else 0) := by
  norm_num [boundaryCorrection]
  split_ifs <;> omega

/-- Theorem 2, one coefficient. The boundary formula equals `⌊c + 1/2⌋`. -/
theorem boundary_eq_rnd (H a : ℤ) (s : ℕ) (hH : 0 < H)
    (hdom : -3 * H < 2 * a ∧ 2 * a < 3 * H)
    (hs : s = 0 ∨ s = 1)
    (hsign : H ≤ |2 * a| → s = if a < 0 then 1 else 0) :
    boundaryCorrection H a s = rnd ((a : ℚ) / (H : ℚ)) := by
  rw [rnd_eq_canonicalIndex H a hH hdom]
  rcases hs with rfl | rfl
  · rw [boundary_s0]
    have hgt : -H < 2 * a := by
      by_contra h
      have hle : 2 * a ≤ -H := by omega
      have hneg : 2 * a < 0 := by omega
      have habs : H ≤ |2 * a| := by
        rw [abs_of_neg hneg]
        omega
      have hs' := hsign habs
      have ha : a < 0 := by omega
      simp [ha] at hs'
    by_cases hmid : 2 * a < H
    · have hnot : ¬ 2 * a < -H := by omega
      simp [canonicalIndex, hnot, hmid]
    · have hnot1 : ¬ 2 * a < -H := by omega
      simp [canonicalIndex, hnot1, hmid]
  · rw [boundary_s1]
    have hltH : 2 * a < H := by
      by_contra h
      have hge : H ≤ 2 * a := by omega
      have hnn : 0 ≤ 2 * a := by omega
      have habs : H ≤ |2 * a| := by
        rw [abs_of_nonneg hnn]
        exact hge
      have hs' := hsign habs
      have ha : ¬ a < 0 := by omega
      simp [ha] at hs'
    by_cases hneg : 2 * a < -H
    · simp [canonicalIndex, hneg]
    · simp [canonicalIndex, hneg, hltH]

/-- At the positive tie `c = 1/2` the correction is `1`. -/
theorem boundary_pos_half_tie (a : ℤ) (ha : 0 < a) :
    boundaryCorrection (2 * a) a 0 = 1 ∧ rnd ((a : ℚ) / ((2 * a : ℤ) : ℚ)) = 1 := by
  have hH : 0 < 2 * a := by omega
  have hdom : -3 * (2 * a) < 2 * a ∧ 2 * a < 3 * (2 * a) := by
    constructor <;> omega
  have hsign : 2 * a ≤ |2 * a| → (0 : ℕ) = if a < 0 then 1 else 0 := by
    intro _
    have : ¬ a < 0 := by omega
    simp [this]
  have h := boundary_eq_rnd (2 * a) a 0 hH hdom (Or.inl rfl) hsign
  have hdiv : (a : ℚ) / ((2 * a : ℤ) : ℚ) = (1 : ℚ) / 2 := by
    field_simp
    push_cast
    ring
  exact ⟨by rw [h, hdiv, rnd_pos_half_tie], by rw [hdiv, rnd_pos_half_tie]⟩

/-- At the negative tie `c = -1/2` the correction is `0`. -/
theorem boundary_neg_half_tie (a : ℤ) (ha : 0 < a) :
    boundaryCorrection (2 * a) (-a) 1 = 0 ∧
      rnd (((-a : ℤ) : ℚ) / ((2 * a : ℤ) : ℚ)) = 0 := by
  have hH : 0 < 2 * a := by omega
  have htwice : 2 * (-a) = -(2 * a) := by ring
  have hdom : -3 * (2 * a) < 2 * (-a) ∧ 2 * (-a) < 3 * (2 * a) := by
    rw [htwice]
    constructor <;> omega
  have hsign : 2 * a ≤ |2 * (-a)| → (1 : ℕ) = if -a < 0 then 1 else 0 := by
    intro _
    simp [ha]
  have h := boundary_eq_rnd (2 * a) (-a) 1 hH hdom (Or.inr rfl) hsign
  have hdiv : ((-a : ℤ) : ℚ) / ((2 * a : ℤ) : ℚ) = -((1 : ℚ) / 2) := by
    field_simp
    push_cast
    ring
  exact ⟨by rw [h, hdiv, rnd_neg_half_tie], by rw [hdiv, rnd_neg_half_tie]⟩

/-- `‖c‖₁ < 768` whenever every one of 512 coefficients has absolute value `< 3/2`. -/
theorem ellOne_lt_768 (c : Fin 512 → ℚ) (h : ∀ i, |c i| < (3 : ℚ) / 2) :
    ∑ i : Fin 512, |c i| < 768 := by
  have hlt : ∑ i : Fin 512, |c i| < ∑ i : Fin 512, (3 : ℚ) / 2 := by
    refine Finset.sum_lt_sum ?_ ?_
    · intro i hi
      exact le_of_lt (h i)
    · exact ⟨0, Finset.mem_univ 0, h 0⟩
  have hconst : ∑ i : Fin 512, (3 : ℚ) / 2 = 768 := by
    simp [Finset.sum_const, Finset.card_univ, Fintype.card_fin]
    norm_num
  linarith

theorem manuscript_sign_error_lt_half :
    (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154 < (1 : ℚ) / 2 := by
  have hden : (0 : ℚ) < (2 : ℚ) ^ 154 := by positivity
  have hrew : (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154 = 768 / (2 : ℚ) ^ 154 := by
    rw [inv_pow]
    field_simp
  rw [hrew, div_lt_div_iff₀ hden (by norm_num : (0 : ℚ) < 2)]
  have h11 : (2 : ℚ) ^ 11 = 2048 := by norm_num
  have h1536 : (1536 : ℚ) < 2048 := by norm_num
  have hmono : (2 : ℚ) ^ 11 ≤ (2 : ℚ) ^ 154 :=
    pow_le_pow_right₀ (by norm_num : (1 : ℚ) ≤ 2) (by omega : (11 : ℕ) ≤ 154)
  linarith

/-- A perturbation smaller than `1/2` cannot flip the sign once `|c| ≥ 1/2`. -/
theorem sign_stable_outside_half (c δ : ℚ) (hc : (1 : ℚ) / 2 ≤ |c|)
    (hδ : |δ| < (1 : ℚ) / 2) : c + δ < 0 ↔ c < 0 := by
  have hδabs : -((1 : ℚ) / 2) < δ ∧ δ < (1 : ℚ) / 2 := abs_lt.mp hδ
  have hsplit : c ≤ -((1 : ℚ) / 2) ∨ (1 : ℚ) / 2 ≤ c := by
    rcases le_or_gt 0 c with hnn | hneg
    · right
      rwa [abs_of_nonneg hnn] at hc
    · left
      rw [abs_of_neg hneg] at hc
      linarith
  constructor
  · intro hsum
    rcases hsplit with hle | hge
    · linarith
    · have : 0 < c + δ := by linarith
      exact absurd hsum (not_lt_of_gt this)
  · intro hneg
    rcases hsplit with hle | hge
    · linarith
    · linarith

theorem sign_bit_of_manuscript_error (c δ : ℚ) (hc : (1 : ℚ) / 2 ≤ |c|)
    (hδ : |δ| ≤ (768 : ℚ) * ((2 : ℚ)⁻¹) ^ 154) : c + δ < 0 ↔ c < 0 := by
  exact sign_stable_outside_half c δ hc
    (lt_of_le_of_lt hδ manuscript_sign_error_lt_half)

end LambeFormal
