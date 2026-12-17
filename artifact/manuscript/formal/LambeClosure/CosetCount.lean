import LambeNext.FirstBox

/-! Counting box points in a finite additive quotient by translations with
a bounded section. -/

namespace LambeClosure

open LambeNext Finset

noncomputable section

variable {ι R Q : Type*} [Fintype ι] [DecidableEq ι] [AddCommGroup R] [AddCommGroup Q]

abbrev FiberBox (coords : R ≃+ (ι → ℤ)) (W : ℤ) (π : R →+ Q) (q : Q) :=
  {x : FirstBox ι W // π (firstBoxEmbedding W coords x) = q}

noncomputable instance (coords : R ≃+ (ι → ℤ)) (W : ℤ) (π : R →+ Q) (q : Q) :
    Fintype (FiberBox coords W π q) := Fintype.ofFinite _

private def translatedBox (coords : R ≃+ (ι → ℤ)) (W V M : ℤ) (x : FirstBox ι W)
    (u : R) (hwidth : W + M ≤ V) (hu : ∀ i, |coords u i| ≤ M) : FirstBox ι V :=
  fun i => ⟨(x i).val + coords u i, by
    rw [mem_Ico]
    obtain ⟨hl, hh⟩ := mem_Ico.mp (x i).property
    obtain ⟨hul, huh⟩ := abs_le.mp (hu i)
    constructor <;> omega⟩

omit [Fintype ι] [DecidableEq ι] in
private theorem translatedBox_value (coords : R ≃+ (ι → ℤ)) {W V M : ℤ}
    (x : FirstBox ι W) (u : R) (hwidth : W + M ≤ V) (hu : ∀ i, |coords u i| ≤ M) :
    firstBoxEmbedding V coords (translatedBox coords W V M x u hwidth hu) =
      firstBoxEmbedding W coords x + u := by
  apply coords.injective
  rw [map_add]
  change coords (coords.symm _) = coords (coords.symm _) + coords u
  simp only [AddEquiv.apply_symm_apply]
  rfl

/-- Upper side of the discrete coset bound. Each fibre point and residue
give a distinct point of the enlarged box. -/
theorem fiberBox_card_upper [Fintype Q] (coords : R ≃+ (ι → ℤ))
    (π : R →+ Q) (q : Q) (s : Q → R) (hπ : ∀ r, π (s r) = r)
    (W M : ℤ) (hs : ∀ r i, |coords (s r) i| ≤ M) :
    Fintype.card (FiberBox coords W π q) * Fintype.card Q ≤
      (2 * (W + M)).toNat ^ Fintype.card ι := by
  let f (x : FiberBox coords W π q × Q) : FirstBox ι (W + M) :=
    translatedBox coords W (W + M) M x.1.val (s x.2) le_rfl (hs x.2)
  have hfin : Function.Injective f := by
    intro x y he
    have h := congrArg (firstBoxEmbedding (W + M) coords) he
    dsimp only [f] at h
    rw [translatedBox_value, translatedBox_value] at h
    have hres := congrArg π h
    simp only [map_add, x.1.property, y.1.property, hπ] at hres
    have hr : x.2 = y.2 := add_left_cancel hres
    refine Prod.ext (Subtype.ext ((firstBoxEmbedding W coords).injective ?_)) hr
    rw [hr] at h
    exact add_right_cancel h
  simpa only [firstBox_card, Fintype.card_prod] using Fintype.card_le_of_injective f hfin

/-- Lower side of the discrete coset bound. A point of the eroded box
can be translated into the specified fibre and recovered from its residue. -/
theorem fiberBox_card_lower [Fintype Q] (coords : R ≃+ (ι → ℤ))
    (π : R →+ Q) (q : Q) (s : Q → R) (hπ : ∀ r, π (s r) = r)
    (W M : ℤ) (hs : ∀ r i, |coords (s r) i| ≤ M) :
    (2 * (W - M)).toNat ^ Fintype.card ι ≤
      Fintype.card (FiberBox coords W π q) * Fintype.card Q := by
  let decoded := firstBoxEmbedding (W - M) coords
  let r (x : FirstBox ι (W - M)) : Q := π (decoded x) - q
  let z (x : FirstBox ι (W - M)) :=
    translatedBox coords (W - M) W M x (-s (r x)) (by omega)
      (by intro i; simpa only [map_neg, Pi.neg_apply, abs_neg] using hs (r x) i)
  have hz (x : FirstBox ι (W - M)) :
      firstBoxEmbedding W coords (z x) = decoded x - s (r x) := by
    dsimp only [decoded, z]
    simp only [translatedBox_value, sub_eq_add_neg]
  have hlabel (x : FirstBox ι (W - M)) : π (firstBoxEmbedding W coords (z x)) = q := by
    rw [hz, map_sub, hπ]
    simp only [r, sub_sub_cancel]
  let f (x : FirstBox ι (W - M)) : FiberBox coords W π q × Q :=
    (⟨z x, hlabel x⟩, r x)
  have hinj : Function.Injective f := by
    intro x y he
    have hez := congrArg (fun v : FiberBox coords W π q × Q =>
      firstBoxEmbedding W coords v.1.val) he
    have hr : r x = r y := congrArg Prod.snd he
    change firstBoxEmbedding W coords (z x) = firstBoxEmbedding W coords (z y) at hez
    rw [hz, hz, hr] at hez
    exact decoded.injective (sub_left_inj.mp hez)
  simpa only [firstBox_card, Fintype.card_prod] using Fintype.card_le_of_injective f hinj

end

end LambeClosure
