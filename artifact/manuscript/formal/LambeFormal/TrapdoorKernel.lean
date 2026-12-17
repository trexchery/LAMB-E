import Wings.MaskedBezout
import Mathlib.RingTheory.Ideal.Quotient.Basic
import Mathlib.Algebra.Group.Units.Basic

/-! The two NTRU basis rows give all and only the public-key kernel, with unique coordinates. -/

namespace LambeFormal

variable {R : Type*} [CommRing R]

abbrev QuotientBy (q : R) := R ⧸ Ideal.span ({q} : Set R)

abbrev residue (q : R) : R →+* QuotientBy q := Ideal.Quotient.mk _

theorem residue_zero_iff_dvd (q x : R) : residue q x = 0 ↔ q ∣ x := by
  rw [Ideal.Quotient.eq_zero_iff_mem, Ideal.mem_span_singleton]

theorem residue_modulus (q : R) : residue q q = 0 :=
  (residue_zero_iff_dvd q q).2 dvd_rfl

/-- Section 2's kernel identity. The public key is specified by `f h = g` modulo `q`;
the unit premise makes this equivalent to the manuscript's ratio `h = g/f`. -/
theorem trapdoor_kernel_basis [IsDomain R] (f g F G q a b : R)
    (hq : q ≠ 0) (hdet : f * G - g * F = q) (h : QuotientBy q)
    (hunit : IsUnit (residue q f)) (hkey : residue q f * h = residue q g) :
    residue q a + residue q b * h = 0 ↔
      ∃! xy : R × R, a = xy.1 * g + xy.2 * G ∧ b = -(xy.1 * f + xy.2 * F) := by
  have hdet_mod := congrArg (residue q) hdet
  simp only [map_sub, map_mul, residue_modulus, sub_eq_zero] at hdet_mod
  have hlinear : residue q f * (residue q a + residue q b * h) =
      residue q (f * a + g * b) := by
    simp only [map_add, map_mul]
    linear_combination residue q b * hkey
  have hker : residue q a + residue q b * h = 0 ↔ residue q (f * a + g * b) = 0 := by
    constructor
    · intro hzero
      rw [← hlinear, hzero, mul_zero]
    · intro hzero
      exact hunit.mul_left_cancel (by rw [hlinear, hzero, mul_zero])
  rw [hker]
  constructor
  · intro hzero
    have hFG : residue q (-(F * a + G * b)) = 0 := by
      apply hunit.mul_left_cancel
      rw [mul_zero]
      simp only [map_neg, map_add, map_mul] at hzero ⊢
      linear_combination -(residue q F) * hzero - residue q b * hdet_mod
    obtain ⟨y, hy⟩ := (residue_zero_iff_dvd _ _).1 hzero
    obtain ⟨x, hx⟩ := (residue_zero_iff_dvd _ _).1 hFG
    have ha : a = x * g + y * G := by
      apply mul_left_cancel₀ hq
      linear_combination -a * hdet + g * hx + G * hy
    have hb : b = -(x * f + y * F) := by
      apply mul_left_cancel₀ hq
      linear_combination -b * hdet - f * hx - F * hy
    refine ⟨(x, y), ⟨ha, hb⟩, ?_⟩
    rintro ⟨x', y'⟩ ⟨ha', hb'⟩
    obtain ⟨hy', hx'⟩ := Wings.coordinates_from_signature f g F G x' y' q hdet
    rw [← ha', ← hb'] at hy' hx'
    apply Prod.ext
    · apply mul_left_cancel₀ hq
      linear_combination hx' + hx
    · exact mul_left_cancel₀ hq (hy'.symm.trans hy)
  · rintro ⟨⟨x, y⟩, ⟨ha, hb⟩, _⟩
    have e := (Wings.coordinates_from_signature f g F G x y q hdet).1
    rw [ha, hb, e, map_mul, residue_modulus, zero_mul]

end LambeFormal
