import LambeFormal.CorrectionField
import LambeFormal.CarryPropagation

/-! Signed floor divisions and the last folded digit of the finite-field circuit. -/

namespace LambeFormal

set_option exponentiation.threshold 1024

def limbBase : ℤ := 2 ^ 128

theorem limbBase_pos : 0 < limbBase := by decide

def fieldTrunc (B : ℤ) (x : CorrectionField) : CorrectionField :=
  (signedRepresentative x / B : ℤ)

def fieldSign (x : CorrectionField) : CorrectionField :=
  if signedRepresentative x < 0 then 1 else 0

def fieldCarry (B : ℤ) (v : ℕ → CorrectionField) : ℕ → CorrectionField
  | 0 => 0
  | i + 1 => fieldTrunc B (v i + fieldCarry B v i)

def fieldDigit (B : ℤ) (v : ℕ → CorrectionField) (i : ℕ) : CorrectionField :=
  v i + fieldCarry B v i - (B : CorrectionField) * fieldCarry B v (i + 1)

theorem fieldSign_of_abs_lt {x : ℤ} (hx : |x| < (2 : ℤ)^400) :
    fieldSign (x : CorrectionField) = if x < 0 then 1 else 0 := by
  rw [fieldSign, signedRepresentative_cast_of_abs_lt hx]

theorem fieldCarry_eq (B : ℤ) (v : ℕ → ℤ) (n : ℕ)
    (h : ∀ i < n, |v i + carryInto B v i| < (2 : ℤ)^400) :
    fieldCarry B (fun i => (v i : CorrectionField)) n = (carryInto B v n : CorrectionField) := by
  induction n with
  | zero => simp [fieldCarry, carryInto]
  | succ n ih =>
    rw [fieldCarry, ih (fun i hi => h i (hi.trans (Nat.lt_succ_self n))), fieldTrunc,
      ← Int.cast_add, signedRepresentative_cast_of_abs_lt (h n (Nat.lt_succ_self n)), carryInto]

theorem fieldDigit_eq (B : ℤ) (v : ℕ → ℤ) (n : ℕ)
    (h : ∀ i < n + 1, |v i + carryInto B v i| < (2 : ℤ)^400) :
    fieldDigit B (fun i => (v i : CorrectionField)) n = (carriedDigit B v n : CorrectionField) := by
  rw [fieldDigit, fieldCarry_eq B v n (fun i hi => h i (hi.trans (Nat.lt_succ_self n))),
    fieldCarry_eq B v (n + 1) h, ← Int.cast_add, ← Int.cast_mul, ← Int.cast_sub, carryInto,
    carriedDigit]
  have hg (x : ℤ) : x - B * (x / B) = x % B := by
    have he := Int.emod_add_mul_ediv x B
    omega
  rw [hg]

theorem floor_abs_le {B C x : ℤ} (hB : 0 < B) (hx : |x| < B * C) :
    |x / B| ≤ C := by
  have hn := abs_lt.mp hx
  apply abs_le.mpr
  constructor
  · apply (Int.le_ediv_iff_mul_le hB).mpr
    calc
      -C * B = -(B * C) := by ring
      _ ≤ x := hn.1.le
  · exact ((Int.ediv_lt_iff_lt_mul hB).mpr (hn.2.trans_eq (mul_comm _ _))).le

/-- A single strict bound controls the entire carry chain, including negative carries. -/
theorem carry_ranges {B C M : ℤ} (hB : 0 < B) (hC : 0 ≤ C) (hM : M + C < B * C)
    (v : ℕ → ℤ) (n : ℕ) (hv : ∀ i < n, |v i| ≤ M) :
    |carryInto B v n| ≤ C ∧ ∀ i < n, |v i + carryInto B v i| < B * C := by
  induction n with
  | zero => simp [carryInto, hC]
  | succ n ih =>
    obtain ⟨hc, hp⟩ := ih (fun i hi => hv i (hi.trans (Nat.lt_succ_self n)))
    have hn : |v n + carryInto B v n| < B * C :=
      ((abs_add_le _ _).trans (add_le_add (hv n (Nat.lt_succ_self n)) hc)).trans_lt hM
    refine ⟨floor_abs_le hB hn, fun i hi => ?_⟩
    rcases Nat.lt_or_eq_of_le (Nat.le_of_lt_succ hi) with hil | rfl
    · exact hp i hil
    · exact hn

theorem tail_carry_ranges (v : ℕ → ℤ) (n : ℕ)
    (hv : ∀ i < n, |v i| ≤ 128 * limbBase ^ 2) :
    |carryInto limbBase v n| ≤ (2 : ℤ)^136 ∧
      ∀ i < n, |v i + carryInto limbBase v i| < (2 : ℤ)^264 := by
  have h := carry_ranges (C := (2 : ℤ)^136) limbBase_pos (by positivity)
    (by decide : 128 * limbBase ^ 2 + (2 : ℤ)^136 < limbBase * (2 : ℤ)^136) v n hv
  have heq : limbBase * (2 : ℤ)^136 = (2 : ℤ)^264 := by decide
  rwa [heq] at h

def boundaryPositionBound : ℤ := 2 * 512 * 768 * (2 : ℤ)^153 * limbBase + limbBase

theorem boundary_carry_ranges (v : ℕ → ℤ) (n : ℕ)
    (hv : ∀ i < n, |v i| ≤ boundaryPositionBound) :
    |carryInto limbBase v n| ≤ (2 : ℤ)^173 ∧
      ∀ i < n, |v i + carryInto limbBase v i| < (2 : ℤ)^301 := by
  have h := carry_ranges (C := (2 : ℤ)^173) limbBase_pos (by positivity)
    (by decide : boundaryPositionBound + (2 : ℤ)^173 < limbBase * (2 : ℤ)^173) v n hv
  have heq : limbBase * (2 : ℤ)^173 = (2 : ℤ)^301 := by decide
  rwa [heq] at h

def lowDigit (B x : ℤ) (i : ℕ) : ℤ := (x / B ^ i) % B

theorem lowDigit_bounds {B : ℤ} (hB : 0 < B) (x : ℤ) (i : ℕ) :
    0 ≤ lowDigit B x i ∧ lowDigit B x i < B :=
  ⟨Int.emod_nonneg _ hB.ne', Int.emod_lt_of_pos _ hB⟩

theorem lowDigits_value {B : ℤ} (hB : 0 < B) (x : ℤ) (n : ℕ) :
    radixValue B (lowDigit B x) n + B ^ n * (x / B ^ n) = x := by
  induction n with
  | zero => simp [radixValue]
  | succ n ih =>
    have hd := Int.emod_add_mul_ediv (x / B ^ n) B
    rw [Int.ediv_ediv_of_nonneg (pow_nonneg hB.le n)] at hd
    rw [radixValue_succ, lowDigit, pow_succ]
    linear_combination ih + B ^ n * hd

theorem lowDigits_value_of_range {B : ℤ} (hB : 0 < B) {x : ℤ} (n : ℕ)
    (hx₀ : 0 ≤ x) (hx : x < B ^ n) : radixValue B (lowDigit B x) n = x := by
  simpa only [Int.ediv_eq_zero_of_lt hx₀ hx, mul_zero, add_zero] using lowDigits_value hB x n

def signedDigit (B x : ℤ) (n i : ℕ) : ℤ :=
  if i < n then lowDigit B x i else if i = n then x / B ^ n else 0

theorem signedDigits_value {B : ℤ} (hB : 0 < B) (x : ℤ) (n : ℕ) :
    radixValue B (signedDigit B x n) (n + 1) = x := by
  rw [radixValue_succ]
  have h : radixValue B (signedDigit B x n) n = radixValue B (lowDigit B x) n := by
    apply Finset.sum_congr rfl
    intro i hi
    rw [signedDigit, ite_eq_left (Finset.mem_range.mp hi)]
  rw [h, signedDigit, ite_eq_right (Nat.lt_irrefl _), ite_eq_left rfl, mul_comm (x / B ^ n)]
  exact lowDigits_value hB x n

theorem signedDigit_abs_le {B : ℤ} (hB : 0 < B) {x : ℤ} {n : ℕ}
    (hx : |x| < B ^ (n + 1)) (i : ℕ) : |signedDigit B x n i| ≤ B := by
  by_cases hi : i < n
  · have hd := lowDigit_bounds hB x i
    rw [signedDigit, ite_eq_left hi, abs_of_nonneg hd.1]
    exact hd.2.le
  · rw [signedDigit, ite_eq_right hi]
    split_ifs with he
    · exact floor_abs_le (pow_pos hB n) (by rwa [← pow_succ])
    · simpa using hB.le

/-- Linearly fold all positions after the `n`th low digit into the signed top. -/
def foldedTop (B : ℤ) (v : ℕ → ℤ) (n l : ℕ) : ℤ :=
  carryInto B v n + radixValue B (fun j => v (n + j)) l

theorem fold_preserves_value (B : ℤ) (v : ℕ → ℤ) (n l : ℕ) :
    radixValue B v (n + l) = radixValue B v n + B ^ n * radixValue B (fun j => v (n + j)) l := by
  induction l with
  | zero => simp [radixValue]
  | succ l ih =>
    rw [show n + (l + 1) = (n + l) + 1 by omega, radixValue_succ B v, ih,
      radixValue_succ, pow_add]
    ring

theorem foldedTop_eq_div {B : ℤ} (hB : 0 < B) (v : ℕ → ℤ) (n l : ℕ) :
    foldedTop B v n l = radixValue B v (n + l) / B ^ n := by
  have h := carried_prefix_bounds hB v n
  symm
  refine ((Int.ediv_emod_unique (pow_pos hB n)).mpr ⟨?_, h.1, h.2⟩).1
  rw [fold_preserves_value, carries_preserve_value B v n, foldedTop]
  ring

def fieldFold (B : ℤ) (v : ℕ → CorrectionField) (n l : ℕ) : CorrectionField :=
  fieldCarry B v n + ∑ i ∈ Finset.range l, v (n + i) * (B : CorrectionField) ^ i

theorem fieldFold_eq (B : ℤ) (v : ℕ → ℤ) (n l : ℕ)
    (h : ∀ i < n, |v i + carryInto B v i| < (2 : ℤ)^400) :
    fieldFold B (fun i => (v i : CorrectionField)) n l = (foldedTop B v n l : CorrectionField) := by
  rw [fieldFold, fieldCarry_eq B v n h, foldedTop, radixValue, Int.cast_add, Int.cast_sum]
  simp only [Int.cast_mul, Int.cast_pow]

/-- The field boundary positions are already residues of integer convolution
positions. The 27 truncations and the final sign give the integer boundary bit. -/
theorem boundary_field_bit (v : ℕ → ℤ) (X : ℤ)
    (hv : ∀ i < 27, |v i| ≤ boundaryPositionBound)
    (hX : radixValue limbBase v 29 = X)
    (ht : |X / (2 : ℤ)^3456| < (2 : ℤ)^141) :
    fieldSign (fieldFold limbBase (fun i => (v i : CorrectionField)) 27 2) =
      if X < 0 then 1 else 0 := by
  have hcarry (i : ℕ) (hi : i < 27) : |v i + carryInto limbBase v i| < (2 : ℤ)^400 :=
    ((boundary_carry_ranges v 27 hv).2 i hi).trans (by decide)
  have hbase : limbBase ^ 27 = (2 : ℤ)^3456 := by
    unfold limbBase
    rw [← pow_mul]
  rw [fieldFold_eq limbBase v 27 2 hcarry, foldedTop_eq_div limbBase_pos, hX, hbase,
    fieldSign_of_abs_lt (ht.trans (by decide))]
  simp only [floor_div_neg_iff (by positivity : 0 < (2 : ℤ)^3456)]

end LambeFormal
