import LambeNext.Residue
import Mathlib.Data.Int.Interval
import Mathlib.Data.Fintype.BigOperators

/-! Theorem 1's exact first tape and integer interior margin. -/

namespace LambeNext

open Finset

abbrev FirstBox (ι : Type*) (W : ℤ) := ι → ↥(Ico (-W) W)

theorem firstBox_card (ι : Type*) [Fintype ι] [DecidableEq ι] (W : ℤ) :
    Fintype.card (FirstBox ι W) = (2 * W).toNat ^ Fintype.card ι := by
  have hwidth : W - -W = 2 * W := by ring
  simp [FirstBox, Fintype.card_pi, Int.card_Ico, hwidth]

/-- Decoding a first-tape coefficient vector is injective. -/
def firstBoxEmbedding {ι R : Type*} [AddCommGroup R] (W : ℤ)
    (coords : R ≃+ (ι → ℤ)) : FirstBox ι W ↪ R where
  toFun x := coords.symm (fun i => (x i).val)
  inj' x y h := by
    have he := coords.symm.injective h
    funext i
    exact Subtype.ext (congrFun he i)

/-- A point of the kept box plus an offset of size at most the margin
decodes to a word of the full first tape. The upper face is strict and
the lower face is inclusive. -/
theorem firstBox_margin {ι R : Type*} [AddCommGroup R]
    (coords : R ≃+ (ι → ℤ)) (W b : ℤ) (c e : R)
    (hc : ∀ i, coords c i ∈ Ico (-(W - b)) (W - b))
    (he : ∀ i, |coords e i| ≤ b) : c + e ∈ Set.range (firstBoxEmbedding W coords) := by
  let word (i : ι) : ↥(Ico (-W) W) := ⟨coords (c + e) i, by
    rw [mem_Ico, map_add, Pi.add_apply]
    obtain ⟨hcl, hcu⟩ := mem_Ico.mp (hc i)
    obtain ⟨hel, heu⟩ := abs_le.mp (he i)
    constructor <;> omega⟩
  exact ⟨word, coords.symm_apply_apply _⟩

section Probability

variable {κ ι R Y : Type*} [CommRing R] [Fintype ι] [DecidableEq ι] [Fintype Y]
variable (M : ResidueGeometry κ R)

noncomputable def firstBoxKeepMass (threshold : κ → ℝ) (W : ℤ)
    (coords : R ≃+ (ι → ℤ)) (second : Y → R) (mass : Y → ℚ) (c : R) : ℚ := by
  classical
  exact (∑ x : FirstBox ι W, ∑ y, if
      (M.rounded threshold (firstBoxEmbedding W coords x, second y)).1 = c then
        mass y else 0) / (Fintype.card (FirstBox ι W) : ℚ)

/-- The fixed-threshold formula with the manuscript's uniform first box
and its exact cardinality factor. The coordinate bound on offsets is
the geometric input to the integer margin step. -/
theorem firstBox_residue_formula [Fintype M.Residue] (threshold : κ → ℝ)
    (W b : ℤ) (hW : 0 < W) (coords : R ≃+ (ι → ℤ))
    (second : Y → R) (mass : Y → ℚ) (c : R)
    (hc : ∀ i, coords c i ∈ Ico (-(W - b)) (W - b))
    (he : ∀ e : M.Cell threshold, ∀ i, |coords e.val.1 i| ≤ b) :
    (((2 * W).toNat ^ Fintype.card ι : ℕ) : ℚ) *
        firstBoxKeepMass M threshold W coords second mass c =
      ∑ q : M.Residue, M.secondResidueMass second mass
        (M.project (((M.cellResidueEquiv threshold).symm q).val.2 + M.phase * c)) := by
  classical
  have hwidth : 0 < (2 * W).toNat := by omega
  have hcard : Fintype.card (FirstBox ι W) ≠ 0 := by
    rw [firstBox_card]
    exact pow_ne_zero _ hwidth.ne'
  have hden : (Fintype.card (FirstBox ι W) : ℚ) ≠ 0 := by exact_mod_cast hcard
  have h := M.finite_residue_formula threshold (firstBoxEmbedding W coords)
    second mass c (fun e => firstBox_margin coords W b c e.val.1 hc (he e))
  unfold firstBoxKeepMass
  rw [h, ← firstBox_card]
  field_simp

/-- The pointwise comparison with the uniform first tape for the
manuscript's sum of independent second halves. -/
theorem firstBox_tent_pointwise [Fintype M.Residue] (threshold : κ → ℝ)
    (W b : ℤ) (hW : 0 < W) (coords : R ≃+ (ι → ℤ))
    (second : Y → R) (mass : Y → ℚ) (hnorm : ∑ y, mass y = 1) (c : R)
    (hc : ∀ i, coords c i ∈ Ico (-(W - b)) (W - b))
    (he : ∀ e : M.Cell threshold, ∀ i, |coords e.val.1 i| ≤ b) :
    |firstBoxKeepMass M threshold W coords (fun yz : Y × Y => second yz.1 + second yz.2)
          (fun yz => mass yz.1 * mass yz.2) c - 1 / (Fintype.card (FirstBox ι W) : ℚ)| ≤
      (1 / (Fintype.card (FirstBox ι W) : ℚ)) *
        LambeTent.collision (M.secondResidueMass second mass) := by
  classical
  have hwidth : 0 < (2 * W).toNat := by omega
  have hcard : 0 < Fintype.card (FirstBox ι W) := by
    rw [firstBox_card]
    exact pow_pos hwidth _
  have hden : 0 < (Fintype.card (FirstBox ι W) : ℚ) := by exact_mod_cast hcard
  have h := M.tent_tape_relative threshold (firstBoxEmbedding W coords) second mass hnorm c
    (fun e => firstBox_margin coords W b c e.val.1 hc (he e))
  unfold firstBoxKeepMass
  rw [← sub_div, abs_div, abs_of_pos hden, one_div_mul_eq_div]
  exact div_le_div_of_nonneg_right h hden.le

/-- Comparison of the complete observation, including the single
rejection symbol. The sum on the right is weighted by the keep rate
of the uniform first tape. -/
theorem censored_firstBox_tent_bound {K : Type*} [Fintype K] [Fintype M.Residue]
    (threshold : κ → ℝ) (W b : ℤ) (hW : 0 < W) (coords : R ≃+ (ι → ℤ))
    (second : Y → R) (mass : Y → ℚ) (hnorm : ∑ y, mass y = 1) (kept : K ↪ R)
    (hc : ∀ k i, coords (kept k) i ∈ Ico (-(W - b)) (W - b))
    (he : ∀ e : M.Cell threshold, ∀ i, |coords e.val.1 i| ≤ b) :
    let p (k : K) := firstBoxKeepMass M threshold W coords
      (fun yz : Y × Y => second yz.1 + second yz.2) (fun yz => mass yz.1 * mass yz.2) (kept k)
    let q (_ : K) : ℚ := 1 / (Fintype.card (FirstBox ι W) : ℚ)
    ((∑ k, |p k - q k|) + |(1 - ∑ k, p k) - (1 - ∑ k, q k)|) / 2 ≤
      (∑ k, q k) * LambeTent.collision (M.secondResidueMass second mass) := by
  dsimp only
  apply LambeTent.censor_bound
  intro k
  exact firstBox_tent_pointwise M threshold W b hW coords second mass hnorm (kept k) (hc k) he

end Probability

end LambeNext
