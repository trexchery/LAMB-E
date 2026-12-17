import LambeClosure.CountableMask

/-! The positive-integer specialization in Theorem 1. -/

namespace LambeClosure

open LambeNext Finset
open scoped ENNReal

noncomputable section

private def scalarInputs : (Bool → ℤ) ≃+ ℤ × ℤ where
  toFun v := (v false, v true)
  invFun z i := if i then z.2 else z.1
  left_inv v := by funext i; cases i <;> rfl
  right_inv z := by cases z; rfl
  map_add' _ _ := rfl

private def scalarCoordinates : ℚ × ℚ →+ (Bool → ℝ) where
  toFun z i := if i then (z.2 : ℝ) else (z.1 : ℝ)
  map_zero' := by funext i; cases i <;> simp
  map_add' x y := by funext i; cases i <;> simp

private theorem scalarBasis_agreement (t : Bool → ℤ) :
    scalarCoordinates (mapPair (Int.castRingHom ℚ) (scalarInputs t)) = fun i => (t i : ℝ) := by
  funext i
  cases i
  · change (((t false : ℤ) : ℚ) : ℝ) = (t false : ℝ)
    exact Rat.cast_intCast _
  · change (((t true : ℤ) : ℚ) : ℝ) = (t true : ℝ)
    exact Rat.cast_intCast _

private theorem scalarGram_pos (f g : ℤ) (hf : 0 < f) :
    0 < f * f + g * g := add_pos_of_pos_of_nonneg (mul_pos hf hf) (mul_self_nonneg _)

private theorem scalarDeterminant_ne_zero (f g : ℤ) (hf : 0 < f) :
    (f : ℚ) * f + (g : ℚ) * g ≠ 0 := by
  exact_mod_cast (scalarGram_pos f g hf).ne'

def scalarMaskGeometry (f g u v : ℤ) (hf : 0 < f) (bezout : f * u + g * v = 1) :
    ResidueGeometry Bool ℤ :=
  fieldResidueGeometry f g f g u v bezout scalarInputs (Int.castRingHom ℚ)
    scalarCoordinates (scalarDeterminant_ne_zero f g hf) scalarBasis_agreement

private def scalarFirstCoefficients : ℤ ≃+ (Unit → ℤ) where
  toFun z _ := z
  invFun t := t ()
  left_inv _ := rfl
  right_inv t := by funext i; cases i; rfl
  map_add' _ _ := rfl

theorem scalarMask_cell_card (f g u v : ℤ) (hf : 0 < f) (bezout : f * u + g * v = 1)
    (τ : Bool → ℝ) :
    (Nat.card ((scalarMaskGeometry f g u v hf bezout).Cell τ) : ℤ) = f * f + g * g := by
  have h := (scalarMaskGeometry f g u v hf bezout).cell_card_norm τ
    (scalarGram_pos f g hf).ne'
  change Nat.card ((scalarMaskGeometry f g u v hf bezout).Cell τ) =
    (Algebra.norm ℤ (f * f + g * g)).natAbs at h
  rw [h, Algebra.norm_self, MonoidHom.id_apply, Int.natAbs_of_nonneg (scalarGram_pos f g hf).le]

instance scalarMaskResidueFinite (f g u v : ℤ) (hf : 0 < f) (bezout : f * u + g * v = 1) :
    Finite (scalarMaskGeometry f g u v hf bezout).Residue := by
  apply Nat.finite_of_card_ne_zero
  rw [← (scalarMaskGeometry f g u v hf bezout).cell_card (fun _ => 0)]
  intro h
  have he := scalarMask_cell_card f g u v hf bezout (fun _ => 0)
  rw [h, Nat.cast_zero] at he
  exact (scalarGram_pos f g hf).ne' he.symm

instance scalarMaskResidueFintype (f g u v : ℤ) (hf : 0 < f) (bezout : f * u + g * v = 1) :
    Fintype (scalarMaskGeometry f g u v hf bezout).Residue := Fintype.ofFinite _

private theorem scalarOffset_bound (f g u v : ℤ) (hf : 0 < f) (hg : 0 < g)
    (bezout : f * u + g * v = 1) (τ : Bool → ℝ) (hτ : ∀ i, τ i ∈ Set.Ico 0 1)
    (e : (scalarMaskGeometry f g u v hf bezout).Cell τ) : |e.val.1| ≤ f + g := by
  let w : ℚ × ℚ := ((e.val.1 : ℚ), (e.val.2 : ℚ))
  let z := adjugateRows (f : ℚ) (g : ℚ) (f : ℚ) (g : ℚ) w
  have hcoordinate {x : ℚ} {t : ℝ} (ht : t ∈ Set.Ico 0 1)
      (hx : 0 ≤ (x : ℝ) + t ∧ (x : ℝ) + t < 1) : |x| ≤ 1 := by
    have h : |(x : ℝ)| ≤ 1 := abs_le.mpr
      ⟨by linarith only [ht.2, hx.1], by linarith only [ht.1, hx.2]⟩
    exact_mod_cast h
  have h₁ : |z.1| ≤ 1 := hcoordinate (hτ false) (e.property false)
  have h₂ : |z.2| ≤ 1 := hcoordinate (hτ true) (e.property true)
  have he : (f : ℚ) * z.1 + (g : ℚ) * z.2 = (e.val.1 : ℚ) :=
    congrArg Prod.fst (maskRows_right_inverse (f : ℚ) (g : ℚ) (f : ℚ) (g : ℚ)
      (scalarDeterminant_ne_zero f g hf) w)
  have hf' : (0 : ℚ) ≤ f := by exact_mod_cast hf.le
  have hg' : (0 : ℚ) ≤ g := by exact_mod_cast hg.le
  have h : |(e.val.1 : ℚ)| ≤ (f : ℚ) + (g : ℚ) := by
    rw [← he]
    calc
      _ ≤ |(f : ℚ) * z.1| + |(g : ℚ) * z.2| := abs_add_le _ _
      _ ≤ _ := by
        rw [abs_mul, abs_mul, abs_of_nonneg hf', abs_of_nonneg hg']
        exact add_le_add (mul_le_of_le_one_right hf' h₁) (mul_le_of_le_one_right hg' h₂)
  exact_mod_cast h

/-- The same residue identity with the trivial involution and any
integer margin at least the sum of the positive inputs. -/
theorem scalar_fixed_threshold_discrete (f g u v : ℤ) (hf : 0 < f) (hg : 0 < g)
    (bezout : f * u + g * v = 1) (τ : Bool → ℝ) (hτ : ∀ i, τ i ∈ Set.Ico 0 1)
    (W b : ℤ) (hW : 0 < W) (hb : f + g ≤ b)
    (p : ℤ → ℝ≥0∞) (c : ℤ) (hc : c ∈ Ico (-(W - b)) (W - b)) : by
    classical
    let M := scalarMaskGeometry f g u v hf bezout
    let first := firstBoxEmbedding W scalarFirstCoefficients
    let size : ℝ≥0∞ := ((2 * W).toNat : ℝ≥0∞)
    let mass := (∑' y, ∑ x, @ite ℝ≥0∞ ((M.rounded τ (first x, y)).1 = c)
      (Classical.propDecidable _) (p y) 0) / size
    exact size * mass = ∑ q : M.Residue, ∑' y,
      if M.project y = M.project (((M.cellResidueEquiv τ).symm q).val.2 + M.phase * c)
      then p y else 0 := by
  classical
  dsimp only
  have hwidth : (2 * W).toNat ≠ 0 := by omega
  have hs : ((2 * W).toNat : ℝ≥0∞) ≠ 0 := by exact_mod_cast hwidth
  rw [mul_comm, ENNReal.div_mul_cancel hs (ENNReal.natCast_ne_top _)]
  exact countable_residue_sum (scalarMaskGeometry f g u v hf bezout) τ W b
    scalarFirstCoefficients p c (fun _ => hc)
    (fun e _ => (scalarOffset_bound f g u v hf hg bezout τ hτ e).trans hb)

end

end LambeClosure
