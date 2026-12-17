import Mathlib.Data.Nat.Prime.Basic
import Mathlib.Data.Nat.Size

/-! The exact bounded binary gcd in Appendix K. -/

namespace LambeClosure

def binaryGcdStep (a b : ℕ) : ℕ × ℕ :=
  if a = b then (a, b)
  else if a % 2 = 0 then (a / 2, b)
  else if b % 2 = 0 then (a, b / 2)
  else if b < a then ((a - b) / 2, b)
  else (a, (b - a) / 2)

def binaryGcdLoop : ℕ → ℕ → ℕ → ℕ × ℕ
  | 0, a, b => (a, b)
  | fuel + 1, a, b =>
    let t := binaryGcdStep a b
    binaryGcdLoop fuel t.1 t.2

private theorem gcd_halve_left {a b : ℕ} (ha : a % 2 = 0) (hb : b % 2 = 1) :
    (a / 2).gcd b = a.gcd b := by
  have h := (Nat.coprime_two_left.mpr (Nat.odd_iff.mpr hb)).gcd_mul_left_cancel (a / 2)
  rwa [show 2 * (a / 2) = a by omega, eq_comm] at h

private theorem gcd_halve_right {a b : ℕ} (ha : a % 2 = 1) (hb : b % 2 = 0) :
    a.gcd (b / 2) = a.gcd b := by
  simpa only [Nat.gcd_comm a] using gcd_halve_left hb ha

private theorem size_half_lt {a x : ℕ} (ha : 0 < a) (hx : x ≤ a / 2) :
    x.size < a.size := by
  cases hs : a.size with
  | zero => exact False.elim (by have hp := Nat.size_pos.mpr ha; omega)
  | succ k =>
    apply Nat.lt_succ_of_le
    apply Nat.size_le.mpr
    have h := Nat.lt_size_self a
    rw [hs, pow_succ] at h
    omega

private theorem binaryGcdStep_live {a b : ℕ}
    (ha : 0 < a) (hb : 0 < b) (hodd : a % 2 = 1 ∨ b % 2 = 1) (hne : a ≠ b) :
    let t := binaryGcdStep a b
    0 < t.1 ∧ 0 < t.2 ∧ (t.1 % 2 = 1 ∨ t.2 % 2 = 1) ∧
      t.1.gcd t.2 = a.gcd b ∧ t.1.size + t.2.size < a.size + b.size := by
  by_cases hea : a % 2 = 0
  · have hob : b % 2 = 1 := by omega
    simpa only [binaryGcdStep, ite_eq_right hne, ite_eq_left hea] using
      (show 0 < a / 2 ∧ 0 < b ∧ ((a / 2) % 2 = 1 ∨ b % 2 = 1) ∧
          (a / 2).gcd b = a.gcd b ∧ (a / 2).size + b.size < a.size + b.size from
        ⟨by omega, hb, Or.inr hob, gcd_halve_left hea hob,
          Nat.add_lt_add_right (size_half_lt ha le_rfl) _⟩)
  have hoa : a % 2 = 1 := by omega
  by_cases heb : b % 2 = 0
  · simpa only [binaryGcdStep, ite_eq_right hne, ite_eq_right hea, ite_eq_left heb] using
      (show 0 < a ∧ 0 < b / 2 ∧ (a % 2 = 1 ∨ (b / 2) % 2 = 1) ∧
          a.gcd (b / 2) = a.gcd b ∧ a.size + (b / 2).size < a.size + b.size from
        ⟨ha, by omega, Or.inl hoa, gcd_halve_right hoa heb,
          Nat.add_lt_add_left (size_half_lt hb le_rfl) _⟩)
  have hob : b % 2 = 1 := by omega
  by_cases hlt : b < a
  · have hdiff : (a - b) % 2 = 0 := by omega
    have hg := (gcd_halve_left hdiff hob).trans (Nat.gcd_sub_self_left hlt.le)
    have hs := size_half_lt ha (show (a - b) / 2 ≤ a / 2 by omega)
    simpa only [binaryGcdStep, ite_eq_right hne, ite_eq_right hea, ite_eq_right heb, ite_eq_left hlt] using
      (show 0 < (a - b) / 2 ∧ 0 < b ∧ (((a - b) / 2) % 2 = 1 ∨ b % 2 = 1) ∧
          ((a - b) / 2).gcd b = a.gcd b ∧
          ((a - b) / 2).size + b.size < a.size + b.size from
        ⟨by omega, hb, Or.inr hob, hg, Nat.add_lt_add_right hs _⟩)
  · have hdiff : (b - a) % 2 = 0 := by omega
    have hg := (gcd_halve_right hoa hdiff).trans (Nat.gcd_sub_self_right (by omega))
    have hs := size_half_lt hb (show (b - a) / 2 ≤ b / 2 by omega)
    simpa only [binaryGcdStep, ite_eq_right hne, ite_eq_right hea, ite_eq_right heb, ite_eq_right hlt] using
      (show 0 < a ∧ 0 < (b - a) / 2 ∧ (a % 2 = 1 ∨ ((b - a) / 2) % 2 = 1) ∧
          a.gcd ((b - a) / 2) = a.gcd b ∧
          a.size + ((b - a) / 2).size < a.size + b.size from
        ⟨ha, by omega, Or.inl hoa, hg, Nat.add_lt_add_left hs _⟩)

private theorem binaryGcdLoop_equal (fuel a : ℕ) : binaryGcdLoop fuel a a = (a, a) := by
  induction fuel with
  | zero => rfl
  | succ k ih =>
    rw [binaryGcdLoop, binaryGcdStep, ite_eq_left rfl]
    exact ih

theorem binaryGcdLoop_exact (fuel a b : ℕ) (ha : 0 < a) (hb : 0 < b)
    (hodd : a % 2 = 1 ∨ b % 2 = 1) (hfuel : a.size + b.size ≤ fuel) :
    binaryGcdLoop fuel a b = (a.gcd b, a.gcd b) := by
  induction fuel generalizing a b with
  | zero =>
    have hp := Nat.size_pos.mpr ha
    omega
  | succ fuel ih =>
    by_cases he : a = b
    · subst b
      simpa using binaryGcdLoop_equal (fuel + 1) a
    · obtain ⟨hc, hd, hpar, hg, hsz⟩ := binaryGcdStep_live ha hb hodd he
      have step := ih _ _ hc hd hpar (by omega)
      rw [binaryGcdLoop, step, hg]

/-- The manuscript's padded loop returns the exact scalar gcd in each register. -/
theorem appendixK_binary_gcd (bits a b : ℕ) (ha : 0 < a) (hb : 0 < b)
    (haodd : Odd a) (habits : a < 2 ^ bits) (hbbits : b < 2 ^ bits) :
    binaryGcdLoop (2 * bits) a b = (a.gcd b, a.gcd b) :=
  binaryGcdLoop_exact _ _ _ ha hb (Or.inl (Nat.odd_iff.mp haodd))
    (by have ha' := Nat.size_le.mpr habits; have hb' := Nat.size_le.mpr hbbits; omega)

end LambeClosure
