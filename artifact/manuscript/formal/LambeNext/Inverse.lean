import LambeNext.Residue

/-! Explicit adjugate calculations used by the next LAMB-E handoff.

The inverse below is deliberately a concrete formula: the only analytic
interface left to a geometry is agreement of its coordinate map with the
integer basis.  Thus the shift theorem does not postulate an inverse-shift
axiom.
-/

namespace LambeNext

section

variable {R F : Type*} [CommRing R] [Field F]

def adjugateRows (f g fs gs : F) :
    F × F →+ F × F where
  toFun z :=
    ((fs * z.1 - g * z.2) / (f * fs + g * gs),
      (gs * z.1 + f * z.2) / (f * fs + g * gs))
  map_zero' := by simp
  map_add' x y := by
    apply Prod.ext <;> simp only [Prod.fst_add, Prod.snd_add]
    · ring
    · ring

theorem adjugateRows_left_inverse (f g fs gs : F) (hD : f * fs + g * gs ≠ 0)
    (z : F × F) :
    adjugateRows f g fs gs (maskRows f g fs gs z) = z := by
  apply Prod.ext
  · change (fs * (f * z.1 + g * z.2) - g * (fs * z.2 - gs * z.1)) /
      (f * fs + g * gs) = z.1
    apply (div_eq_iff hD).2
    ring
  · change (gs * (f * z.1 + g * z.2) + f * (fs * z.2 - gs * z.1)) /
      (f * fs + g * gs) = z.2
    apply (div_eq_iff hD).2
    ring

theorem maskRows_right_inverse (f g fs gs : F) (hD : f * fs + g * gs ≠ 0)
    (z : F × F) :
    maskRows f g fs gs (adjugateRows f g fs gs z) = z := by
  apply Prod.ext
  · change f * ((fs * z.1 - g * z.2) / (f * fs + g * gs)) +
      g * ((gs * z.1 + f * z.2) / (f * fs + g * gs)) = z.1
    simp only [← mul_div_assoc, ← add_div]
    apply (div_eq_iff hD).2
    ring
  · change fs * ((gs * z.1 + f * z.2) / (f * fs + g * gs)) -
      gs * ((fs * z.1 - g * z.2) / (f * fs + g * gs)) = z.2
    simp only [← mul_div_assoc, ← sub_div]
    apply (div_eq_iff hD).2
    ring

def mapPair (φ : R →+* F) : R × R →+ F × F where
  toFun z := (φ z.1, φ z.2)
  map_zero' := by simp
  map_add' x y := by simp

theorem mapPair_maskRows (φ : R →+* F) (f g fs gs : R) (z : R × R) :
    mapPair φ (maskRows f g fs gs z) =
      maskRows (φ f) (φ g) (φ fs) (φ gs) (mapPair φ z) := by
  apply Prod.ext <;> simp [mapPair, maskRows]

end

section Shift

variable {R ι F : Type*} [CommRing R] [Field F]

/-- A field-valued explicit inverse supplies the coordinate shift whenever
the coordinates agree on the image of the integer basis. -/
noncomputable def fieldResidueGeometry (f g fs gs u v : R) (bez : f * u + g * v = 1)
    (inputs : (ι → ℤ) ≃+ R × R) (φ : R →+* F) (coords : F × F →+ (ι → ℝ))
    (hD : φ f * φ fs + φ g * φ gs ≠ 0)
    (hcoords : ∀ t : ι → ℤ, coords (mapPair φ (inputs t)) = fun i => (t i : ℝ)) :
    ResidueGeometry ι R where
  f := f
  g := g
  fs := fs
  gs := gs
  u := u
  v := v
  bezout := bez
  inputs := inputs
  inverse w := coords (adjugateRows (φ f) (φ g) (φ fs) (φ gs) (mapPair φ w))
  inverse_shift w t i := by
    rw [map_add (mapPair φ), mapPair_maskRows,
      map_add (adjugateRows (φ f) (φ g) (φ fs) (φ gs)),
      adjugateRows_left_inverse _ _ _ _ hD, map_add coords, hcoords]
    rfl

end Shift
end LambeNext
