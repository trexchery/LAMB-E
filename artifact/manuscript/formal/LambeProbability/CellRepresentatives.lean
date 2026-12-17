import Mathlib.Algebra.Group.Pi.Basic
import Mathlib.Algebra.Order.Floor.Ring
import Mathlib.Algebra.Order.Archimedean.Real.Basic
import Mathlib.Data.Fintype.Card
import Mathlib.Tactic.Abel
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum

/-! Fixed-threshold integer representatives for the half-open cell in
Theorem 1. The coordinate map sends a lattice shift to the corresponding
integer coordinate shift. The resulting cell has one representative per
coset, including for boundaries where a threshold is attained exactly. -/

namespace LambeProbability

variable {ι G : Type*} [AddCommGroup G]

def maskShiftSetoid (A : (ι → ℤ) →+ G) : Setoid G where
  r x y := ∃ v, y = x + A v
  iseqv := by
    constructor
    · intro x
      exact ⟨0, by simp⟩
    · rintro x y ⟨v, hv⟩
      refine ⟨-v, ?_⟩
      rw [hv, map_neg]
      abel
    · rintro x y z ⟨v, hv⟩ ⟨w, hw⟩
      refine ⟨v + w, ?_⟩
      rw [hw, hv, map_add, add_assoc]

def inMaskCell (F : G → ι → ℝ) (threshold : ι → ℝ) (z : G) : Prop :=
  ∀ i, 0 ≤ F z i + threshold i ∧ F z i + threshold i < 1

private noncomputable def cellFloor (F : G → ι → ℝ) (threshold : ι → ℝ) (z : G) :
    ι → ℤ := fun i => ⌊F z i + threshold i⌋

private theorem mask_cell_exists (A : (ι → ℤ) →+ G) (F : G → ι → ℝ)
    (hShift : ∀ z v i, F (z + A v) i = F z i + (v i : ℝ)) (threshold : ι → ℝ)
    (z : G) : ∃ w, inMaskCell F threshold w ∧ (maskShiftSetoid A).r z w := by
  let v := cellFloor F threshold z
  refine ⟨z + A (-v), ?_, ⟨-v, rfl⟩⟩
  intro i
  rw [hShift]
  have hcoord : (((-v) i : ℤ) : ℝ) = -(⌊F z i + threshold i⌋ : ℝ) := by
    simp [v, cellFloor]
  rw [hcoord]
  constructor
  · linarith only [Int.floor_le (F z i + threshold i)]
  · linarith only [Int.lt_floor_add_one (F z i + threshold i)]

private theorem mask_cell_unique (A : (ι → ℤ) →+ G) (F : G → ι → ℝ)
    (hShift : ∀ z v i, F (z + A v) i = F z i + (v i : ℝ)) (threshold : ι → ℝ)
    {x y : G} (hx : inMaskCell F threshold x) (hy : inMaskCell F threshold y)
    (hxy : (maskShiftSetoid A).r x y) : x = y := by
  obtain ⟨v, hv⟩ := hxy
  have hv0 : v = 0 := by
    funext i
    have hf : F y i = F x i + (v i : ℝ) := by rw [hv, hShift]
    have hlo : (-1 : ℝ) < (v i : ℝ) := by linarith only [hf, (hx i).2, (hy i).1]
    have hhi : (v i : ℝ) < 1 := by linarith only [hf, (hx i).1, (hy i).2]
    have hlo' : (-1 : ℤ) < v i := by exact_mod_cast hlo
    have hhi' : v i < 1 := by exact_mod_cast hhi
    change v i = 0
    omega
  simpa [hv0] using hv.symm

private def maskCellToCoset (A : (ι → ℤ) →+ G) (F : G → ι → ℝ)
    (threshold : ι → ℝ) (z : { z // inMaskCell F threshold z }) :
    Quotient (maskShiftSetoid A) := Quotient.mk _ z.val

/-- At each fixed threshold, the kept cell is equivalent to the quotient
of the ambient integer-output group by the mask lattice. -/
noncomputable def maskCellEquiv (A : (ι → ℤ) →+ G) (F : G → ι → ℝ)
    (hShift : ∀ z v i, F (z + A v) i = F z i + (v i : ℝ)) (threshold : ι → ℝ) :
    { z // inMaskCell F threshold z } ≃ Quotient (maskShiftSetoid A) := by
  apply Equiv.ofBijective (maskCellToCoset A F threshold)
  constructor
  · intro x y h
    apply Subtype.ext
    exact mask_cell_unique A F hShift threshold x.property y.property (Quotient.exact h)
  · intro c
    induction c using Quotient.inductionOn with
    | _ z =>
      obtain ⟨w, hw, hzw⟩ := mask_cell_exists A F hShift threshold z
      exact ⟨⟨w, hw⟩, (Quotient.sound hzw).symm⟩

/-- The lattice-point count is independent of the chosen thresholds.
To obtain the determinant expression, use the index of the particular
integer lattice in Theorem 1. -/
theorem mask_cell_card (A : (ι → ℤ) →+ G) (F : G → ι → ℝ)
    (hShift : ∀ z v i, F (z + A v) i = F z i + (v i : ℝ)) (threshold : ι → ℝ)
    [Fintype { z // inMaskCell F threshold z }] [Fintype (Quotient (maskShiftSetoid A))] :
    Fintype.card { z // inMaskCell F threshold z } =
      Fintype.card (Quotient (maskShiftSetoid A)) :=
  Fintype.card_congr (maskCellEquiv A F hShift threshold)

end LambeProbability
