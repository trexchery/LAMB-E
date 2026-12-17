import LambeTent
import LambeProbability.CellRepresentatives
import Mathlib.RingTheory.Ideal.Norm.AbsNorm
import Mathlib.RingTheory.Ideal.Quotient.Basic

/-! The fixed-threshold residue calculation for LAMB-E Theorem 1. The
integer-coordinate equivalence and the inverse-coordinate equation are
the interfaces supplied by a concrete ring basis and the inverse of L. -/

namespace LambeNext

open Finset
open LambeProbability

variable {R ι : Type*} [CommRing R]

def maskRows (f g fs gs : R) : R × R →+ R × R where
  toFun z := (f * z.1 + g * z.2, fs * z.2 - gs * z.1)
  map_zero' := by simp
  map_add' x y := by
    apply Prod.ext <;> simp only [Prod.fst_add, Prod.snd_add] <;> ring

/-- Data for the two rows and their inverse on output coordinates. -/
structure ResidueGeometry (ι R : Type*) [CommRing R] where
  f : R
  g : R
  fs : R
  gs : R
  u : R
  v : R
  bezout : f * u + g * v = 1
  inputs : (ι → ℤ) ≃+ R × R
  inverse : R × R → ι → ℝ
  inverse_shift : ∀ w t i,
    inverse (w + maskRows f g fs gs (inputs t)) i = inverse w i + (t i : ℝ)

namespace ResidueGeometry

variable (M : ResidueGeometry ι R)

def gram : R := M.f * M.fs + M.g * M.gs

def phase : R := M.fs * M.v - M.gs * M.u

def gramIdeal : Ideal R := Ideal.span ({M.gram} : Set R)

abbrev Residue := R ⧸ M.gramIdeal

def project : R →+* M.Residue := Ideal.Quotient.mk _

def label (w : R × R) : M.Residue := M.project (w.2 - M.phase * w.1)

def lattice : (ι → ℤ) →+ R × R :=
  (maskRows M.f M.g M.fs M.gs).comp M.inputs.toAddMonoidHom

private theorem shift_equation (w : R × R) (t : ι → ℤ) (i : ι) :
    M.inverse (w + M.lattice t) i = M.inverse w i + (t i : ℝ) :=
  M.inverse_shift w t i

/-- Translating by an image of the two rows preserves exactly the indicated
residue. This uses the verified Bézout fibre calculation. -/
theorem shift_iff_residue (e w : R × R) :
    (maskShiftSetoid M.lattice).r e w ↔ M.label w = M.label e := by
  have hlabel : M.label w = M.label e ↔
      ∃ k, w.2 = e.2 + M.phase * (w.1 - e.1) + M.gram * k := by
    change Ideal.Quotient.mk M.gramIdeal (w.2 - M.phase * w.1) =
      Ideal.Quotient.mk M.gramIdeal (e.2 - M.phase * e.1) ↔ _
    rw [Ideal.Quotient.eq]
    change (w.2 - M.phase * w.1) - (e.2 - M.phase * e.1) ∈
      Ideal.span ({M.gram} : Set R) ↔ _
    rw [Ideal.mem_span_singleton]
    constructor
    · rintro ⟨k, hk⟩
      exact ⟨k, by linear_combination hk⟩
    · rintro ⟨k, hk⟩
      exact ⟨k, by linear_combination hk⟩
  rw [hlabel]
  have hfibre := LambeTent.kept_fiber M.f M.g M.fs M.gs M.u M.v
    e.1 e.2 w.1 w.2 (w.1 - e.1) M.bezout
  constructor
  · rintro ⟨t, ht⟩
    let z := M.inputs t
    have h₁ : w.1 = e.1 + (M.f * z.1 + M.g * z.2) := congrArg Prod.fst ht
    have h₂ : w.2 = e.2 + (M.fs * z.2 - M.gs * z.1) := congrArg Prod.snd ht
    exact (hfibre.mp ⟨z.1, z.2, by linear_combination -h₁,
      by linear_combination h₁, by linear_combination h₂⟩).2
  · intro h
    obtain ⟨r, l, _, h₁, h₂⟩ := hfibre.mpr ⟨by ring, h⟩
    refine ⟨M.inputs.symm (r, l), Prod.ext ?_ ?_⟩
    · change w.1 = e.1 + (maskRows M.f M.g M.fs M.gs (M.inputs (M.inputs.symm (r, l)))).1
      rw [M.inputs.apply_symm_apply]
      change w.1 = e.1 + (M.f * r + M.g * l)
      linear_combination h₁
    · change w.2 = e.2 + (maskRows M.f M.g M.fs M.gs (M.inputs (M.inputs.symm (r, l)))).2
      rw [M.inputs.apply_symm_apply]
      change w.2 = e.2 + (M.fs * l - M.gs * r)
      linear_combination h₂

private def quotientLabel : Quotient (maskShiftSetoid M.lattice) → M.Residue :=
  Quotient.lift M.label (fun e w h => (M.shift_iff_residue e w).mp h |>.symm)

private theorem quotientLabel_bijective : Function.Bijective M.quotientLabel := by
  constructor
  · intro a b h
    induction a using Quotient.inductionOn with
    | _ e =>
      induction b using Quotient.inductionOn with
      | _ w =>
        exact Quotient.sound ((M.shift_iff_residue e w).mpr h.symm)
  · intro q
    obtain ⟨z, hz⟩ := Ideal.Quotient.mk_surjective q
    refine ⟨Quotient.mk _ (0, z), ?_⟩
    change M.label (0, z) = q
    simpa [label, project] using hz

abbrev Cell (threshold : ι → ℝ) := {w : R × R // inMaskCell M.inverse threshold w}

/-- The actual Gram quotient labels the integer offsets bijectively. -/
noncomputable def cellResidueEquiv (threshold : ι → ℝ) : M.Cell threshold ≃ M.Residue :=
  (maskCellEquiv M.lattice M.inverse M.shift_equation threshold).trans
    (Equiv.ofBijective M.quotientLabel M.quotientLabel_bijective)

theorem cellResidueEquiv_apply (threshold : ι → ℝ) (e : M.Cell threshold) :
    M.cellResidueEquiv threshold e = M.label e.val := rfl

theorem cell_card (threshold : ι → ℝ) :
    Nat.card (M.Cell threshold) = Nat.card M.Residue :=
  Nat.card_congr (M.cellResidueEquiv threshold)

/-- In a finite free integer domain the quotient cardinality is the
absolute value of the algebra norm of the Gram element. -/
theorem cell_card_norm [IsDomain R] [Module.Free ℤ R] [Module.Finite ℤ R]
    (threshold : ι → ℝ) (hgram : M.gram ≠ 0) :
    Nat.card (M.Cell threshold) = (Algebra.norm ℤ M.gram).natAbs := by
  rw [M.cell_card threshold]
  let N := M.gramIdeal.restrictScalars ℤ
  let d : R →ₗ[ℤ] R := LinearMap.mulLeft ℤ M.gram
  let into : R →ₗ[ℤ] N := d.codRestrict N (fun x =>
    Ideal.mem_span_singleton.mpr ⟨x, rfl⟩)
  have hbij : Function.Bijective into.toAddMonoidHom := by
    constructor
    · intro x y h
      have hmul : M.gram * x = M.gram * y := congrArg Subtype.val h
      exact mul_left_cancel₀ hgram hmul
    · intro x
      obtain ⟨k, hk⟩ := Ideal.mem_span_singleton.mp x.property
      exact ⟨k, Subtype.ext hk.symm⟩
  let e := AddEquiv.ofBijective into.toAddMonoidHom hbij
  have hdet := Submodule.natAbs_det_equiv N e
  have hm : N.subtype ∘ₗ AddMonoidHom.toIntLinearMap (e : R →+ N) = d := by
    ext x
    rfl
  rw [hm] at hdet
  exact hdet.symm

noncomputable def floorInput (threshold : ι → ℝ) (w : R × R) : ι → ℤ :=
  fun i => ⌊M.inverse w i + threshold i⌋

noncomputable def rounded (threshold : ι → ℝ) (w : R × R) : R × R :=
  M.lattice (M.floorInput threshold w)

private theorem floor_add_shift (threshold : ι → ℝ) (e : R × R) (t : ι → ℤ) :
    M.floorInput threshold (e + M.lattice t) = M.floorInput threshold e + t := by
  funext i
  change ⌊M.inverse (e + M.lattice t) i + threshold i⌋ =
    ⌊M.inverse e i + threshold i⌋ + t i
  rw [M.shift_equation]
  rw [show M.inverse e i + (t i : ℝ) + threshold i =
    (M.inverse e i + threshold i) + (t i : ℝ) by ring, Int.floor_add_intCast]

private theorem cell_floor_zero {threshold : ι → ℝ} (e : M.Cell threshold) :
    M.floorInput threshold e.val = 0 := by
  funext i
  change ⌊M.inverse e.val i + threshold i⌋ = 0
  apply Int.floor_eq_iff.mpr
  simpa using e.property i

noncomputable def roundedOffset (threshold : ι → ℝ) (w : R × R) : M.Cell threshold := by
  let t := M.floorInput threshold w
  refine ⟨w + M.lattice (-t), ?_⟩
  intro i
  rw [M.shift_equation]
  have ht : (((-t) i : ℤ) : ℝ) = -(⌊M.inverse w i + threshold i⌋ : ℝ) := by
    simp [t, floorInput]
  rw [ht]
  constructor
  · linarith only [Int.floor_le (M.inverse w i + threshold i)]
  · linarith only [Int.lt_floor_add_one (M.inverse w i + threshold i)]

private theorem roundedOffset_decomp (threshold : ι → ℝ) (w : R × R) :
    w = (M.roundedOffset threshold w).val + M.rounded threshold w := by
  simp [roundedOffset, rounded, map_neg, add_assoc]

private theorem rounded_eq_difference (threshold : ι → ℝ) {e : M.Cell threshold} {w : R × R}
    (h : M.label w = M.label e.val) : M.rounded threshold w = w - e.val := by
  obtain ⟨t, ht⟩ := (M.shift_iff_residue e.val w).mpr h
  rw [ht, rounded, M.floor_add_shift, M.cell_floor_zero, zero_add]
  abel

private theorem residue_match {threshold : ι → ℝ} (e : M.Cell threshold) (w : R × R)
    (c : R) (h₁ : w.1 = c + e.val.1) :
    M.label w = M.label e.val ↔ M.project w.2 = M.project (e.val.2 + M.phase * c) := by
  simp only [label, map_sub, map_mul, h₁, map_add]
  constructor <;> intro h <;> linear_combination h

/-- The rounding event above a kept value is the disjoint union of the
offset events. The two equalities describe the first input and the residue
of the independent second input exactly. -/
theorem rounded_fibre (threshold : ι → ℝ) (w : R × R) (c : R) :
    (M.rounded threshold w).1 = c ↔ ∃! e : M.Cell threshold,
      w.1 = c + e.val.1 ∧ M.project w.2 = M.project (e.val.2 + M.phase * c) := by
  have hd := M.roundedOffset_decomp threshold w
  have hl : M.label w = M.label (M.roundedOffset threshold w).val :=
    (M.shift_iff_residue _ _).mp ⟨M.floorInput threshold w, hd⟩
  constructor
  · intro hc
    refine ⟨M.roundedOffset threshold w, ?_, ?_⟩
    · have h₁ : w.1 = c + (M.roundedOffset threshold w).val.1 := by
        have h := congrArg Prod.fst hd
        change w.1 = (M.roundedOffset threshold w).val.1 + (M.rounded threshold w).1 at h
        simpa [hc, add_comm] using h
      exact ⟨h₁, (M.residue_match _ _ _ h₁).mp hl⟩
    · intro e he
      apply (M.cellResidueEquiv threshold).injective
      rw [M.cellResidueEquiv_apply, M.cellResidueEquiv_apply, ← hl]
      exact ((M.residue_match _ _ _ he.1).mpr he.2).symm
  · rintro ⟨e, h, _⟩
    rw [M.rounded_eq_difference threshold ((M.residue_match _ _ _ h.1).mpr h.2)]
    change w.1 - e.val.1 = c
    rw [h.1]
    abel

/-- The pushed-forward second-tape weight at a residue. -/
noncomputable def secondResidueMass {Y : Type*} [Fintype Y]
    (second : Y → R) (mass : Y → ℚ) (q : M.Residue) : ℚ := by
  classical
  exact ∑ y, if M.project (second y) = q then mass y else 0

/-- The finite-tape residue formula. The left sum is the observation mass
times the size of the first tape, when its words are uniform. The
interior margin enters by requiring each offset's first input in the box.
The second tape can have arbitrary weights. -/
theorem finite_residue_formula {X Y : Type*} [Fintype X] [Fintype Y] [Fintype M.Residue]
    (threshold : ι → ℝ) (first : X ↪ R) (second : Y → R) (mass : Y → ℚ) (c : R)
    (hInside : ∀ e : M.Cell threshold, c + e.val.1 ∈ Set.range first) : by
    classical
    exact (∑ x, ∑ y, if (M.rounded threshold (first x, second y)).1 = c then mass y else 0) =
      ∑ q : M.Residue, M.secondResidueMass second mass
        (M.project (((M.cellResidueEquiv threshold).symm q).val.2 + M.phase * c)) := by
  classical
  let E := M.cellResidueEquiv threshold
  let P (x : X) (y : Y) (q : M.Residue) : Prop :=
    first x = c + (E.symm q).val.1 ∧
      M.project (second y) = M.project ((E.symm q).val.2 + M.phase * c)
  let value (x : X) (y : Y) (q : M.Residue) : ℚ :=
    if P x y q then mass y else 0
  have hpoint (x : X) (y : Y) :
      (if (M.rounded threshold (first x, second y)).1 = c then mass y else 0) =
        ∑ q, value x y q := by
    have h := M.rounded_fibre threshold (first x, second y) c
    by_cases hs : (M.rounded threshold (first x, second y)).1 = c
    · obtain ⟨e, he, hu⟩ := h.mp hs
      have hp : P x y (E e) := by simpa [P] using he
      have hzero (q : M.Residue) (hq : q ≠ E e) : value x y q = 0 := by
        apply ite_eq_right
        intro hp'
        have heq := hu (E.symm q) hp'
        exact hq (by simpa using congrArg E heq)
      rw [ite_eq_left hs, sum_eq_single (E e)]
      · exact (ite_eq_left hp).symm
      · intro q _ hq
        exact hzero q hq
      · simp
    · have hp (q : M.Residue) : ¬ P x y q := by
        intro hp'
        exact hs (h.mpr ⟨E.symm q, hp', fun e he => by
          have hRound := M.rounded_eq_difference threshold
            ((M.residue_match e (first x, second y) c he.1).mpr he.2)
          have hRound' := M.rounded_eq_difference threshold
            ((M.residue_match (E.symm q) (first x, second y) c hp'.1).mpr hp'.2)
          apply Subtype.ext
          exact sub_right_inj.mp (hRound.symm.trans hRound')⟩)
      simp [hs, value, hp]
  have hsum (q : M.Residue) (y : Y) :
      (∑ x, value x y q) =
        if M.project (second y) = M.project ((E.symm q).val.2 + M.phase * c)
        then mass y else 0 := by
    obtain ⟨x₀, hx₀⟩ := hInside (E.symm q)
    rw [sum_eq_single x₀]
    · simp [value, P, hx₀]
    · intro x _ hx
      have hne : first x ≠ c + (E.symm q).val.1 := fun h =>
        hx (first.injective (h.trans hx₀.symm))
      simp [value, P, hne]
    · simp
  calc
    _ = ∑ x, ∑ y, ∑ q, value x y q := by simp_rw [hpoint]
    _ = ∑ x, ∑ q, ∑ y, value x y q := by
      apply sum_congr rfl
      intro x _
      exact sum_comm
    _ = ∑ q, ∑ x, ∑ y, value x y q := sum_comm
    _ = ∑ q, ∑ y, ∑ x, value x y q := by
      apply sum_congr rfl
      intro q _
      exact sum_comm
    _ = _ := by
      simp_rw [hsum]
      rfl

theorem secondResidueMass_sum {Y : Type*} [Fintype Y] [Fintype M.Residue]
    (second : Y → R) (mass : Y → ℚ) :
    (∑ q, M.secondResidueMass second mass q) = ∑ y, mass y := by
  classical
  unfold secondResidueMass
  rw [sum_comm]
  apply sum_congr rfl
  intro y _
  simp

/-- Adding two independent second tapes gives quotient convolution, with
the addition performed over the integer ring before taking its residue. -/
theorem secondResidueMass_pair {Y : Type*} [Fintype Y] [Fintype M.Residue]
    (second : Y → R) (mass : Y → ℚ) (q : M.Residue) :
    M.secondResidueMass (fun yz : Y × Y => second yz.1 + second yz.2)
        (fun yz => mass yz.1 * mass yz.2) q =
      LambeTent.tent (M.secondResidueMass second mass) q := by
  classical
  let p := M.secondResidueMass second mass
  calc
    _ = ∑ x, mass x * p (q - M.project (second x)) := by
      simp only [secondResidueMass, Fintype.sum_prod_type]
      apply sum_congr rfl
      intro x _
      unfold p secondResidueMass
      rw [mul_sum]
      apply sum_congr rfl
      intro y _
      have h : M.project (second x + second y) = q ↔
          M.project (second y) = q - M.project (second x) := by
        rw [map_add, eq_sub_iff_add_eq, add_comm (M.project (second x))]
      rw [h]
      split <;> simp_all
    _ = _ := by
      change (∑ x, mass x * p (q - M.project (second x))) = ∑ d, p d * p (q - d)
      symm
      change (∑ d, M.secondResidueMass second mass d * p (q - d)) = _
      simp only [secondResidueMass, sum_mul]
      rw [sum_comm]
      apply sum_congr rfl
      intro x _
      simp [ite_mul]

/-- For two identical independent halves, the actual scaled finite-tape
mass at any interior value has the pointwise collision-error bound. -/
theorem tent_tape_relative {X Y : Type*} [Fintype X] [Fintype Y] [Fintype M.Residue]
    (threshold : ι → ℝ) (first : X ↪ R) (second : Y → R) (mass : Y → ℚ)
    (hnorm : ∑ y, mass y = 1) (c : R)
    (hInside : ∀ e : M.Cell threshold, c + e.val.1 ∈ Set.range first) : by
    classical
    exact |(∑ x, ∑ yz : Y × Y, if
        (M.rounded threshold (first x, second yz.1 + second yz.2)).1 = c then
          mass yz.1 * mass yz.2 else 0) - 1| ≤
      LambeTent.collision (M.secondResidueMass second mass) := by
  classical
  rw [M.finite_residue_formula threshold first
    (fun yz : Y × Y => second yz.1 + second yz.2) (fun yz => mass yz.1 * mass yz.2) c hInside]
  simp_rw [M.secondResidueMass_pair]
  exact LambeTent.tent_offsets _ (M.secondResidueMass second mass)
    ((M.secondResidueMass_sum second mass).trans hnorm) rfl

end ResidueGeometry
end LambeNext
