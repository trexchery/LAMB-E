import LambeFormal.CanonicalCorrection
import LambeFormal.CarryFusion

/-!
Link the sign approximation, the high digit of the boundary numerator
and the unique half-open cell. The spectral error and digit-size premises
are the explicit inputs from Sections 6 and 9 of the paper.
-/

namespace LambeFormal

def approxBit (H a : ℤ) (δ : ℚ) : ℕ :=
  if (a : ℚ) / (H : ℚ) + δ < 0 then 1 else 0

def boundaryNumerator (H a : ℤ) (s : ℕ) : ℤ :=
  2 * a + ((2 * (s : ℤ) - 1) * H)

def fusedCorrection (H a B : ℤ) (δ : ℚ) : ℤ :=
  let s := approxBit H a δ
  let x := boundaryNumerator H a s
  1 - (s : ℤ) - (if centeredMod manuscriptPrime (x / B) < 0 then 1 else 0)

theorem approxBit_correct (H a : ℤ) (δ : ℚ)
    (hH : 0 < H) (err : |δ| ≤ (768 : ℚ) * ((2 : ℚ)⁻¹)^154)
    (outer : H ≤ |2 * a|) :
    approxBit H a δ = if a < 0 then 1 else 0 := by
  have hHq : (0 : ℚ) < H := by exact_mod_cast hH
  have h : (H : ℚ) ≤ |2 * (a : ℚ)| := by exact_mod_cast outer
  have hc : (1 : ℚ) / 2 ≤ |(a : ℚ) / (H : ℚ)| := by
    rw [abs_div, abs_of_pos hHq, le_div_iff₀ hHq]
    rw [abs_mul, abs_of_pos (by norm_num : (0 : ℚ) < 2)] at h
    linarith only [h]
  have hneg : (a : ℚ) / (H : ℚ) < 0 ↔ a < 0 := by
    rw [div_lt_iff₀ hHq, zero_mul]
    simp
  simp only [approxBit, sign_bit_of_manuscript_error _ _ hc err, hneg]

/-- B is the positive combined radix below the highest digit. The theorem
    covers both ties and arbitrary sign estimates near zero. -/
theorem fused_correct (H a B : ℤ) (δ : ℚ)
    (hH : 0 < H) (hB : 0 < B) (hdom : -3 * H < 2 * a ∧ 2 * a < 3 * H)
    (err : |δ| ≤ (768 : ℚ) * ((2 : ℚ)⁻¹)^154)
    (high : |boundaryNumerator H a (approxBit H a δ) / B| < (2 : ℤ)^141) :
    fusedCorrection H a B δ = rnd ((a : ℚ) / (H : ℚ)) := by
  let s := approxBit H a δ
  have bit : s = 0 ∨ s = 1 := by
    unfold s approxBit
    split <;> simp
  have hr := boundary_eq_rnd H a s hH hdom bit (approxBit_correct H a δ hH err)
  have hd := (centered_high_digit_of_pow141 B (boundaryNumerator H a s) hB high).2
  rw [← hr]
  change 1 - (s : ℤ) - (if centeredMod manuscriptPrime (boundaryNumerator H a s / B)
    < 0 then 1 else 0) = boundaryCorrection H a s
  simp only [hd]
  rfl

theorem fused_unique_cell (H a B : ℤ) (δ : ℚ)
    (hH : 0 < H) (hB : 0 < B) (hdom : -3 * H < 2 * a ∧ 2 * a < 3 * H)
    (err : |δ| ≤ (768 : ℚ) * ((2 : ℚ)⁻¹)^154)
    (high : |boundaryNumerator H a (approxBit H a δ) / B| < (2 : ℤ)^141) (k : ℤ) :
    fusedCorrection H a B δ = k ↔
      (2*k-1)*H ≤ 2*a ∧ 2*a < (2*k+1)*H := by
  rw [fused_correct H a B δ hH hB hdom err high]
  exact floor_div_add_half_iff H a k hH

end LambeFormal
