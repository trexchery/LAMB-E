import Mathlib.Data.Int.Basic
import Mathlib.Data.Nat.Prime.Basic
import Mathlib.RingTheory.Coprime.Lemmas
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring

/-! Appendix K's private divisibility test at the integer arithmetic level. -/

namespace LambeClosure

private theorem undo_public_inverse (m Q u k : ℤ) (hu : (m * u) % Q = 1 % Q) :
    ((m * k) * u) % Q = k % Q := by
  calc
    _ = (k * (m * u)) % Q := congrArg (· % Q) (by ring)
    _ = (k * 1) % Q := by rw [Int.mul_emod k (m * u), hu, ← Int.mul_emod]
    _ = _ := by rw [mul_one]

/-- A modular inverse makes the difference of the two exact truncations
the indicator that the public divisor divides the input. -/
theorem appendixK_divisor_bit (m Q u x : ℤ) (hm : 1 < m) (hQ : 0 < Q)
    (hx : 0 ≤ x) (hxQ : x < Q) (hu : (m * u) % Q = 1 % Q) :
    let h := (Q - 1) / m
    let z := Q - 1 - h
    1 + (x * u) / Q - (x * u + z) / Q = if m ∣ x then 1 else 0 := by
  dsimp only
  let h := (Q - 1) / m
  let z := Q - 1 - h
  let v := (x * u) % Q
  have hm₀ : 0 < m := by omega
  have hv₀ : 0 ≤ v := Int.emod_nonneg _ hQ.ne'
  have hvQ : v < Q := Int.emod_lt_of_pos _ hQ
  have hh₀ : 0 ≤ h := Int.ediv_nonneg (by omega) hm₀.le
  have hh : h * m ≤ Q - 1 := (Int.le_ediv_iff_mul_le hm₀).mp le_rfl
  have hz₀ : 0 ≤ z := by
    dsimp [z]
    nlinarith only [hh, mul_nonneg hh₀ (show 0 ≤ m - 1 by omega)]
  have hzQ : z < Q := by dsimp [z]; omega
  have hvmod : (v * m) % Q = x := by
    dsimp only [v]
    calc
      _ = ((x * u) * m) % Q := by
        rw [Int.mul_emod ((x * u) % Q) m Q, Int.emod_emod, ← Int.mul_emod]
      _ = (x * (m * u)) % Q := congrArg (· % Q) (by ring)
      _ = (x * 1) % Q := by rw [Int.mul_emod x (m * u) Q, hu, ← Int.mul_emod]
      _ = x := by rw [mul_one, Int.emod_eq_of_lt hx hxQ]
  have hiff : v ≤ h ↔ m ∣ x := by
    constructor
    · intro hv
      have hvbound := (Int.le_ediv_iff_mul_le hm₀).mp hv
      rw [Int.emod_eq_of_lt (mul_nonneg hv₀ hm₀.le) (by omega)] at hvmod
      exact ⟨v, by rw [← hvmod, mul_comm]⟩
    · rintro ⟨k, hk⟩
      have hmk : 0 ≤ k * m := by simpa only [mul_comm k m, ← hk] using hx
      have hk₀ : 0 ≤ k := nonneg_of_mul_nonneg_left hmk hm₀
      have hkQ : k < Q := by
        rw [hk] at hxQ
        nlinarith only [hxQ, mul_nonneg hk₀ (show 0 ≤ m - 1 by omega)]
      have hvk : v = k := by
        dsimp only [v]
        rw [hk, undo_public_inverse _ _ _ _ hu, Int.emod_eq_of_lt hk₀ hkQ]
      apply (Int.le_ediv_iff_mul_le hm₀).mpr
      rw [hvk, mul_comm, ← hk]
      omega
  have hdiv : (x * u + z) / Q = (v + z) / Q + (x * u) / Q := by
    have hsplit : x * u + z = v + z + Q * ((x * u) / Q) := by
      have hdecomp : Q * ((x * u) / Q) + v = x * u := Int.mul_ediv_add_emod _ _
      omega
    rw [hsplit, Int.add_mul_ediv_left _ _ hQ.ne']
  change 1 + (x * u) / Q - (x * u + z) / Q = if m ∣ x then 1 else 0
  rw [hdiv]
  by_cases hv : v ≤ h
  · have hcarry : (v + z) / Q = 0 :=
      Int.ediv_eq_zero_of_lt (by omega) (by dsimp [z]; omega)
    rw [ite_eq_left (hiff.mp hv), hcarry]
    omega
  · have hcarry : (v + z) / Q = 1 := by
      apply (Int.ediv_eq_iff_of_pos hQ).mpr
      simp only [one_mul]
      constructor
      · dsimp [z]
        omega
      · omega
    rw [ite_eq_right (fun hd => hv (hiff.mpr hd)), hcarry]
    omega

/-- An odd divisor has a representative inverse at every word width. -/
theorem appendixK_odd_inverse (m bits : ℕ) (hm : Odd m) :
    let Q : ℤ := 2 ^ bits
    ∃ u : ℤ, 0 ≤ u ∧ u < Q ∧ ((m : ℤ) * u) % Q = 1 % Q := by
  let Q : ℤ := 2 ^ bits
  have hQ : 0 < Q := by positivity
  obtain ⟨a, b, h⟩ := (Nat.Coprime.pow_right bits hm.coprime_two_right).isCoprime
  have hbez : (m : ℤ) * a + Q * b = 1 := by
    simpa only [Q, mul_comm (m : ℤ) a, mul_comm ((2 : ℤ) ^ bits) b,
      Nat.cast_pow, Nat.cast_ofNat] using h
  have hmod : ((m : ℤ) * a) % Q = 1 % Q := by
    simpa only [Int.add_mul_emod_self_left] using congrArg (· % Q) hbez
  refine ⟨a % Q, Int.emod_nonneg _ hQ.ne', Int.emod_lt_of_pos _ hQ, ?_⟩
  rw [Int.mul_emod (m : ℤ) (a % Q) Q, Int.emod_emod, ← Int.mul_emod]
  exact hmod

end LambeClosure
