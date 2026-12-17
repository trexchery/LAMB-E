import LambeClosure.CosetCount
import LambeClosure.RingMask

/-! The ring-half box count in the concrete Gram quotient. -/

namespace LambeClosure

open LambeFormal LambeNext Finset

noncomputable section

set_option maxRecDepth 1600
set_option exponentiation.threshold 1024

/-- Twice the radius of a centered Gram tile is bounded by the
coefficient one-norm of its generator. -/
def halfTileDiameter (d : IntegralRing) : ℤ := ∑ i : Fin 512, |integralCoeffs d i|

private def centeredShift (d x : IntegralRing) : IntegralRing :=
  roundingOffset (rationalize x / rationalize d)

private def centeredRepresentative (d x : IntegralRing) : IntegralRing :=
  x - d * centeredShift d x

private theorem centeredRepresentative_bound (d x : IntegralRing) (hd : d ≠ 0)
    (i : Fin 512) :
    2 * |integralCoeffs (centeredRepresentative d x) i| ≤ halfTileDiameter d := by
  have hD : rationalize d ≠ 0 := by
    intro h
    exact hd (rationalize_injective (h.trans rationalize.map_zero.symm))
  let v := rationalize x / rationalize d
  let k := centeredShift d x
  let r := v - rationalize k
  have hk (j : Fin 512) : integralCoeffs k j = ⌊rationalCoeffs v j + 1 / 2⌋ := by
    simp only [k, centeredShift, roundingOffset, LinearEquiv.apply_symm_apply, rnd, v]
  have hr (j : Fin 512) : |rationalCoeffs r j| ≤ 1 / 2 := by
    have hl := Int.floor_le (rationalCoeffs v j + 1 / 2)
    have hu := Int.lt_floor_add_one (rationalCoeffs v j + 1 / 2)
    simp only [r, map_sub, Pi.sub_apply, rationalCoeffs_rationalize, hk]
    exact abs_le.mpr ⟨by linarith only [hl], by linarith only [hu]⟩
  have he : rationalize (centeredRepresentative d x) = rationalize d * r := by
    rw [centeredRepresentative, map_sub, map_mul]
    change rationalize x - rationalize d * rationalize k =
      rationalize d * (rationalize x / rationalize d - rationalize k)
    rw [mul_sub, mul_comm (rationalize d) (_ / _), div_mul_cancel₀ _ hD]
  have hconv := Negacyclic.coeff_mul_abs_le_l1 (by decide : 0 < 512) (rationalize d) r hr i
  change |rationalCoeffs (rationalize d * r) i| ≤
    (∑ j : Fin 512, |rationalCoeffs (rationalize d) j|) * (1 / 2) at hconv
  rw [← he, rationalCoeffs_rationalize] at hconv
  simp only [rationalCoeffs_rationalize] at hconv
  have h : (2 : ℚ) * |(integralCoeffs (centeredRepresentative d x) i : ℚ)| ≤
      ∑ j : Fin 512, |(integralCoeffs d j : ℚ)| := by
    linarith only [hconv]
  unfold halfTileDiameter
  exact_mod_cast h

/-- The count of a coset times the index is bounded by the volumes
of the manuscript's eroded and enlarged boxes. -/
theorem manuscript_halfMask_coset_card (f g u v : IntegralRing) (bezout : f * u + g * v = 1)
    (W : ℤ) (q : (ringMaskGeometry f g u v bezout).Residue) :
    let M := ringMaskGeometry f g u v bezout
    let d := halfTileDiameter (gram f g)
    let points := Fintype.card (FiberBox integralCoeffs.toAddEquiv W M.project.toAddMonoidHom q)
    (2 * W - d).toNat ^ 512 ≤ points * Fintype.card M.Residue ∧
      points * Fintype.card M.Residue ≤ (2 * W + d).toNat ^ 512 := by
  let M := ringMaskGeometry f g u v bezout
  let d := gram f g
  let r := halfTileDiameter d / 2
  have hD : d ≠ 0 :=
    gram_ne_zero ⟨u, v, by simpa only [mul_comm u f, mul_comm v g] using bezout⟩
  have hsurj : Function.Surjective M.project := Ideal.Quotient.mk_surjective
  let x (p : M.Residue) := Classical.choose (hsurj p)
  let s (p : M.Residue) := centeredRepresentative d (x p)
  have hd0 : M.project d = 0 := by
    apply Ideal.Quotient.eq_zero_iff_mem.mpr
    exact Ideal.subset_span (Set.mem_singleton M.gram)
  have hlabel (p : M.Residue) : M.project (s p) = p := by
    simp only [s, centeredRepresentative, map_sub, map_mul, hd0, zero_mul, sub_zero]
    exact Classical.choose_spec (hsurj p)
  have hs (p : M.Residue) (i : Fin 512) : |integralCoeffs (s p) i| ≤ r := by
    have h := centeredRepresentative_bound d (x p) hD i
    change |integralCoeffs (centeredRepresentative d (x p)) i| ≤ halfTileDiameter d / 2
    omega
  have hr : 2 * r ≤ halfTileDiameter d := by
    dsimp only [r]
    omega
  have hl : (2 * W - halfTileDiameter d).toNat ≤ (2 * (W - r)).toNat :=
    Int.toNat_le_toNat (by omega)
  have hu : (2 * (W + r)).toNat ≤ (2 * W + halfTileDiameter d).toNat :=
    Int.toNat_le_toNat (by omega)
  constructor
  · refine (Nat.pow_le_pow_left hl _).trans ?_
    simpa only [Fintype.card_fin] using
      fiberBox_card_lower integralCoeffs.toAddEquiv M.project.toAddMonoidHom q s hlabel W r hs
  · refine le_trans ?_ (Nat.pow_le_pow_left hu _)
    simpa only [Fintype.card_fin] using
      fiberBox_card_upper integralCoeffs.toAddEquiv M.project.toAddMonoidHom q s hlabel W r hs

end

end LambeClosure
