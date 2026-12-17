import LambeClosure.RingMask
import Mathlib.Topology.Algebra.InfiniteSum.ENNReal

/-! Theorem 1 for any discrete law of the independent second input. -/

namespace LambeClosure

open LambeFormal LambeNext Finset
open scoped ENNReal

noncomputable section

set_option exponentiation.threshold 1024

private theorem weighted_indicator_count {X Y : Type*} [Fintype X] [Fintype Y]
    (P : X → Prop) (Q : Y → Prop) (w : ℝ≥0∞) : by
    classical
    exact (∑ x, if P x then (1 : ℚ) else 0) = (∑ y, if Q y then 1 else 0) →
      (∑ x, if P x then w else 0) = (∑ y, if Q y then w else 0) := by
  classical
  intro h
  have hn : (∑ x, if P x then (1 : ℕ) else 0) = (∑ y, if Q y then 1 else 0) := by
    exact_mod_cast h
  have he := congrArg (fun n : ℕ => (n : ℝ≥0∞) * w) hn
  simpa only [Nat.cast_sum, Nat.cast_ite, Nat.cast_one, Nat.cast_zero, sum_mul,
    ite_mul, one_mul, zero_mul] using he

theorem countable_residue_sum {κ ι R : Type*} [CommRing R]
    [Fintype ι] [DecidableEq ι] (M : ResidueGeometry κ R) [Fintype M.Residue]
    (τ : κ → ℝ) (W b : ℤ) (coords : R ≃+ (ι → ℤ)) (p : R → ℝ≥0∞) (c : R)
    (hc : ∀ i, coords c i ∈ Ico (-(W - b)) (W - b))
    (he : ∀ e : M.Cell τ, ∀ i, |coords e.val.1 i| ≤ b) : by
    classical
    let first := firstBoxEmbedding W coords
    let target (q : M.Residue) := M.project (((M.cellResidueEquiv τ).symm q).val.2 + M.phase * c)
    exact (∑' y : R, ∑ x, if (M.rounded τ (first x, y)).1 = c then p y else 0) =
      ∑ q : M.Residue, ∑' y : R, if M.project y = target q then p y else 0 := by
  classical
  let first := firstBoxEmbedding W coords
  let target (q : M.Residue) := M.project (((M.cellResidueEquiv τ).symm q).val.2 + M.phase * c)
  have hpoint (y : R) : (∑ x, if (M.rounded τ (first x, y)).1 = c then p y else 0) =
      ∑ q : M.Residue, if M.project y = target q then p y else 0 := by
    apply weighted_indicator_count
    have h := M.finite_residue_formula τ first (fun _ : Unit => y) (fun _ => 1) c
      (fun e => firstBox_margin coords W b c e.val.1 hc (he e))
    simpa only [Fintype.sum_unique, ResidueGeometry.secondResidueMass, target] using h
  calc
    (∑' y : R, ∑ x, if (M.rounded τ (first x, y)).1 = c then p y else 0) =
        ∑' y : R, ∑ q : M.Residue, if M.project y = target q then p y else 0 :=
      tsum_congr hpoint
    _ = _ := Summable.tsum_finsetSum (fun _ _ => CompleteLattice.summable)

/-- The usual uniform first box followed by an arbitrary independent
discrete second-input law, with no finite-support assumption. -/
theorem manuscript_fixed_threshold_discrete (f g u v : IntegralRing)
    (bezout : f * u + g * v = 1) (τ : MaskIndex → ℝ)
    (hτ : ∀ i, τ i ∈ Set.Ico 0 1)
    (hshort : (∑ i : Fin 512, integralCoeffs f i ^ 2) +
      ∑ i : Fin 512, integralCoeffs g i ^ 2 ≤ 16822)
    (p : IntegralRing → ℝ≥0∞) (c : IntegralRing)
    (hc : ∀ i, integralCoeffs c i ∈ Ico (-(2 ^ 26 - 4151)) (2 ^ 26 - 4151)) : by
    classical
    let M := ringMaskGeometry f g u v bezout
    let first := firstBoxEmbedding (2 ^ 26) integralCoeffs.toAddEquiv
    let size : ℝ≥0∞ := (((2 * (2 ^ 26 : ℤ)).toNat ^ 512 : ℕ) : ℝ≥0∞)
    let mass := (∑' y, ∑ x, if (M.rounded τ (first x, y)).1 = c then p y else 0) / size
    exact size * mass = ∑ q : M.Residue, ∑' y,
      if M.project y = M.project (((M.cellResidueEquiv τ).symm q).val.2 + M.phase * c)
      then p y else 0 := by
  classical
  dsimp only
  have hbase : ((2 * (2 ^ 26 : ℤ)).toNat : ℕ) ≠ 0 := by norm_num
  have hc₀ : ((((2 * (2 ^ 26 : ℤ)).toNat ^ 512 : ℕ) : ℝ≥0∞)) ≠ 0 := by
    exact_mod_cast pow_ne_zero 512 hbase
  rw [mul_comm, ENNReal.div_mul_cancel hc₀ (ENNReal.natCast_ne_top _)]
  exact countable_residue_sum (ringMaskGeometry f g u v bezout) τ (2 ^ 26) 4151
    integralCoeffs.toAddEquiv p c hc (fun e i =>
      (ringMask_first_offset f g u v bezout τ hτ e i).trans
        (firstOffsetRadius_le_4151 f g hshort))

end

end LambeClosure
