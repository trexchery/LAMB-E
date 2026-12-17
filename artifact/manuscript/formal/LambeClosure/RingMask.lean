import LambeNext.Inverse
import LambeNext.FirstBox
import LambeFormal.CanonicalSolution
import LambeFormal.LimbConvolution

/-! The fixed-threshold residue law in the degree-512 integer negacyclic ring. -/

namespace LambeClosure

open LambeFormal LambeNext Finset

noncomputable section

set_option maxRecDepth 1600

abbrev MaskIndex := Fin 512 ⊕ Fin 512

def integerMaskInputs : (MaskIndex → ℤ) ≃+ IntegralRing × IntegralRing :=
  { toFun := fun t =>
      (integralCoeffs.symm (fun j => t (Sum.inl j)),
        integralCoeffs.symm (fun j => t (Sum.inr j)))
    invFun := fun z => Sum.elim (integralCoeffs z.1) (integralCoeffs z.2)
    left_inv := by
      intro t
      funext i
      cases i <;> simp only [Sum.elim_inl, Sum.elim_inr, LinearEquiv.apply_symm_apply]
    right_inv := by
      intro z
      simp only [Sum.elim_inl, Sum.elim_inr, LinearEquiv.symm_apply_apply, Prod.eta]
    map_add' := by
      intro s t
      simp only [Pi.add_apply, Prod.mk_add_mk, ← map_add]
      rfl }

def rationalMaskCoordinates : RationalRing × RationalRing →+ (MaskIndex → ℝ) where
  toFun z := Sum.elim (fun i => (rationalCoeffs z.1 i : ℝ))
    (fun i => (rationalCoeffs z.2 i : ℝ))
  map_zero' := by
    funext i
    cases i <;> simp
  map_add' x y := by
    funext i
    cases i <;> simp

private theorem integerMaskCoordinates (t : MaskIndex → ℤ) :
    rationalMaskCoordinates (mapPair rationalize (integerMaskInputs t)) =
      fun i => (t i : ℝ) := by
  funext i
  cases i <;>
    simp only [rationalMaskCoordinates, mapPair, integerMaskInputs, AddEquiv.coe_mk,
      Equiv.coe_fn_mk, AddMonoidHom.coe_mk, ZeroHom.coe_mk, Sum.elim_inl, Sum.elim_inr,
      rationalCoeffs_rationalize, LinearEquiv.apply_symm_apply, Rat.cast_intCast]

private theorem maskDeterminant_ne_zero {f g : IntegralRing} (hcop : IsCoprime f g) :
    rationalize f * rationalize (Negacyclic.adjoint (by decide) f) +
      rationalize g * rationalize (Negacyclic.adjoint (by decide) g) ≠ 0 := by
  simpa only [LambeFormal.gram, map_add, map_mul] using rationalize_gram_ne_zero hcop

private theorem coprime_of_bezout {f g u v : IntegralRing} (h : f * u + g * v = 1) :
    IsCoprime f g :=
  ⟨u, v, by simpa only [mul_comm u f, mul_comm v g] using h⟩

def ringMaskGeometry (f g u v : IntegralRing) (bezout : f * u + g * v = 1) :
    ResidueGeometry MaskIndex IntegralRing :=
  fieldResidueGeometry f g (Negacyclic.adjoint (by decide) f)
    (Negacyclic.adjoint (by decide) g) u v bezout integerMaskInputs rationalize
    rationalMaskCoordinates (maskDeterminant_ne_zero (coprime_of_bezout bezout)) integerMaskCoordinates

def firstOffsetRadius (f g : IntegralRing) : ℤ :=
  (∑ i : Fin 512, |integralCoeffs f i|) + ∑ i : Fin 512, |integralCoeffs g i|

private theorem rationalCoordinateBound {x : ℚ} {t : ℝ} (ht : t ∈ Set.Ico 0 1)
    (hx : 0 ≤ (x : ℝ) + t ∧ (x : ℝ) + t < 1) : |x| ≤ 1 := by
  have h : |(x : ℝ)| ≤ 1 := abs_le.mpr
    ⟨by linarith only [ht.2, hx.1], by linarith only [ht.1, hx.2]⟩
  exact_mod_cast h

theorem ringMask_first_offset (f g u v : IntegralRing) (bezout : f * u + g * v = 1)
    (τ : MaskIndex → ℝ) (hτ : ∀ i, τ i ∈ Set.Ico 0 1)
    (e : (ringMaskGeometry f g u v bezout).Cell τ) (i : Fin 512) :
    |integralCoeffs e.val.1 i| ≤ firstOffsetRadius f g := by
  let a := rationalize f
  let b := rationalize g
  let aStar := rationalize (Negacyclic.adjoint (by decide) f)
  let bStar := rationalize (Negacyclic.adjoint (by decide) g)
  let r := adjugateRows a b aStar bStar (mapPair rationalize e.val)
  have hr₁ (j : Fin 512) : |rationalCoeffs r.1 j| ≤ 1 := by
    apply rationalCoordinateBound (hτ (.inl j))
    exact e.property (.inl j)
  have hr₂ (j : Fin 512) : |rationalCoeffs r.2 j| ≤ 1 := by
    apply rationalCoordinateBound (hτ (.inr j))
    exact e.property (.inr j)
  have hrow := maskRows_right_inverse a b aStar bStar
    (maskDeterminant_ne_zero (coprime_of_bezout bezout)) (mapPair rationalize e.val)
  have he : rationalize e.val.1 = a * r.1 + b * r.2 := (congrArg Prod.fst hrow).symm
  have hcoeff : (integralCoeffs e.val.1 i : ℚ) =
      rationalCoeffs (a * r.1) i + rationalCoeffs (b * r.2) i := by
    simp only [← rationalCoeffs_rationalize, he, map_add, Pi.add_apply]
  have h₁ := Negacyclic.coeff_mul_abs_le_l1 (by decide : 0 < 512) a r.1 hr₁ i
  have h₂ := Negacyclic.coeff_mul_abs_le_l1 (by decide : 0 < 512) b r.2 hr₂ i
  have h : |(integralCoeffs e.val.1 i : ℚ)| ≤
      (∑ j : Fin 512, |(integralCoeffs f j : ℚ)|) +
        ∑ j : Fin 512, |(integralCoeffs g j : ℚ)| := by
    rw [hcoeff]
    refine (abs_add_le _ _).trans (add_le_add ?_ ?_)
    · simpa only [a, mul_one, rationalCoeffs_rationalize] using h₁
    · simpa only [b, mul_one, rationalCoeffs_rationalize] using h₂
  unfold firstOffsetRadius
  exact_mod_cast h

def maskCoefficientBasis : Module.Basis (Fin 512) ℤ IntegralRing :=
  Module.Basis.ofEquivFun integralCoeffs

private local instance : Module.Free ℤ IntegralRing := Module.Free.of_basis maskCoefficientBasis

private local instance : Module.Finite ℤ IntegralRing := Module.Finite.of_basis maskCoefficientBasis

theorem ringMask_cell_card (f g u v : IntegralRing) (bezout : f * u + g * v = 1)
    (τ : MaskIndex → ℝ) :
    Nat.card ((ringMaskGeometry f g u v bezout).Cell τ) =
      (Algebra.norm ℤ (LambeFormal.gram f g)).natAbs :=
  (ringMaskGeometry f g u v bezout).cell_card_norm τ (gram_ne_zero (coprime_of_bezout bezout))

instance ringMaskResidueFinite (f g u v : IntegralRing) (bezout : f * u + g * v = 1) :
    Finite (ringMaskGeometry f g u v bezout).Residue := by
  apply Nat.finite_of_card_ne_zero
  rw [← (ringMaskGeometry f g u v bezout).cell_card (fun _ => 0),
    ringMask_cell_card]
  exact fun h => (Algebra.norm_ne_zero_iff.mpr (gram_ne_zero (coprime_of_bezout bezout)))
    (Int.natAbs_eq_zero.mp h)

instance ringMaskResidueFintype (f g u v : IntegralRing) (bezout : f * u + g * v = 1) :
    Fintype (ringMaskGeometry f g u v bezout).Residue := Fintype.ofFinite _

/-- The concrete ring formula at a fixed threshold for any independent finite
weighted second tape. The weights can in particular be its probability masses. -/
theorem ringMask_fixed_threshold_residue {Y : Type*} [Fintype Y]
    (f g u v : IntegralRing) (bezout : f * u + g * v = 1)
    (τ : MaskIndex → ℝ) (hτ : ∀ i, τ i ∈ Set.Ico 0 1)
    (W b : ℤ) (hW : 0 < W) (hmargin : firstOffsetRadius f g ≤ b)
    (second : Y → IntegralRing) (mass : Y → ℚ) (c : IntegralRing)
    (hc : ∀ i, integralCoeffs c i ∈ Ico (-(W - b)) (W - b)) :
    let M := ringMaskGeometry f g u v bezout
    (((2 * W).toNat ^ 512 : ℕ) : ℚ) *
        firstBoxKeepMass M τ W integralCoeffs.toAddEquiv second mass c =
      ∑ q : M.Residue, M.secondResidueMass second mass
        (M.project (((M.cellResidueEquiv τ).symm q).val.2 + M.phase * c)) := by
  simpa only [Fintype.card_fin] using
    firstBox_residue_formula (ringMaskGeometry f g u v bezout) τ W b hW
      integralCoeffs.toAddEquiv second mass c hc
      (fun e i => (ringMask_first_offset f g u v bezout τ hτ e i).trans hmargin)

/-- The manuscript's shortness cut gives the specified first-box margin. -/
theorem firstOffsetRadius_le_4151 (f g : IntegralRing)
    (hshort : (∑ i : Fin 512, integralCoeffs f i ^ 2) +
      ∑ i : Fin 512, integralCoeffs g i ^ 2 ≤ 16822) :
    firstOffsetRadius f g ≤ 4151 := by
  let x : MaskIndex → ℤ := Sum.elim (integralCoeffs f) (integralCoeffs g)
  have hsum : (∑ i : MaskIndex, |x i|) = firstOffsetRadius f g := by
    simp [Fintype.sum_sum_type, x, firstOffsetRadius]
  have hsq : (∑ i : MaskIndex, x i ^ 2) ≤ 16822 := by
    simpa [Fintype.sum_sum_type, x] using hshort
  have h := Finset.sum_mul_sq_le_sq_mul_sq (Finset.univ : Finset MaskIndex)
    (fun i => |x i|) (fun _ => (1 : ℤ))
  have hcard : Fintype.card MaskIndex = 1024 := by simp [MaskIndex]
  have hones : (∑ _ : MaskIndex, (1 : ℤ)) = 1024 := by
    simp [hcard]
  simp only [mul_one, one_pow, sq_abs, hones, hsum] at h
  have hb : (firstOffsetRadius f g)^2 ≤ 16822 * 1024 :=
    h.trans (mul_le_mul_of_nonneg_right hsq (by norm_num))
  by_contra hnot
  have hv : 4151 ≤ firstOffsetRadius f g := by omega
  nlinarith only [hb, hv, mul_nonneg (by omega : 0 ≤ firstOffsetRadius f g - 4151)
    (by omega : 0 ≤ firstOffsetRadius f g + 4151)]

theorem manuscript_fixed_threshold_residue {Y : Type*} [Fintype Y]
    (f g u v : IntegralRing) (bezout : f * u + g * v = 1)
    (τ : MaskIndex → ℝ) (hτ : ∀ i, τ i ∈ Set.Ico 0 1)
    (hshort : (∑ i : Fin 512, integralCoeffs f i ^ 2) +
      ∑ i : Fin 512, integralCoeffs g i ^ 2 ≤ 16822)
    (second : Y → IntegralRing) (mass : Y → ℚ) (c : IntegralRing)
    (hc : ∀ i, integralCoeffs c i ∈ Ico (-(2 ^ 26 - 4151)) (2 ^ 26 - 4151)) :
    let M := ringMaskGeometry f g u v bezout
    (((2 * (2 ^ 26 : ℤ)).toNat ^ 512 : ℕ) : ℚ) *
        firstBoxKeepMass M τ (2 ^ 26) integralCoeffs.toAddEquiv second mass c =
      ∑ q : M.Residue, M.secondResidueMass second mass
        (M.project (((M.cellResidueEquiv τ).symm q).val.2 + M.phase * c)) :=
  ringMask_fixed_threshold_residue f g u v bezout τ hτ (2 ^ 26) 4151
    (by norm_num) (firstOffsetRadius_le_4151 f g hshort) second mass c hc

end

end LambeClosure
