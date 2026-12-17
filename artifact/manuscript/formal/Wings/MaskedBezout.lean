/-
Wings: algebra of the masked-Bezout NTRU trapdoor completion and of the mod-q signing identity.

Everything here is pure commutative-ring algebra, so it holds in Z[x]/(x^n + 1) in particular.
What is NOT proved here (and is stated as such in research/threshold-falcon/wings/):
the statistical claim that the opened values gamma_i are independent of the key, and every
Renyi-divergence bound. Those are paper proofs with numerical checks, not Lean theorems.

Checked on the Mac mini with Lean 4.36.0 and the pinned Mathlib; the `#print axioms` lines at
the end must list only propext, Classical.choice and Quot.sound.
-/
import Mathlib.Tactic.LinearCombination
import Mathlib.Tactic.Ring
import Mathlib.RingTheory.Coprime.Basic
import Mathlib.Algebra.GroupWithZero.Basic
import Mathlib.Algebra.Ring.Basic

namespace Wings

variable {R : Type*} [CommRing R]

/-- Theorem 1(a). The public Bezout pair `(x, y)` for the opened values
`gamma_i = f r_i + g l_i` gives a Bezout pair for the secret `(f, g)` by a computation that is
linear in the masks, hence local on additive shares. -/
theorem masked_bezout (f g r₁ l₁ r₂ l₂ x y : R)
    (h : x * (f * r₁ + g * l₁) + y * (f * r₂ + g * l₂) = 1) :
    (x * r₁ + y * r₂) * f + (x * l₁ + y * l₂) * g = 1 := by
  linear_combination h

/-- Theorem 1(b). A Bezout pair gives a solution of the NTRU equation. -/
theorem ntru_of_bezout (q u v f g : R) (h : u * f + v * g = 1) :
    f * (q * u) - g * (-(q * v)) = q := by
  linear_combination q * h

/-- Theorem 1(c). Size reduction by any `k` keeps the NTRU equation, so an inexact Babai
quotient costs size, never correctness. -/
theorem reduce_keeps_ntru (f g F G k q : R) (h : f * G - g * F = q) :
    f * (G - k * g) - g * (F - k * f) = q := by
  linear_combination h

/-- End to end: masks, public Bezout pair, any reduction quotient. -/
theorem masked_bezout_ntru (f g r₁ l₁ r₂ l₂ x y k q : R)
    (h : x * (f * r₁ + g * l₁) + y * (f * r₂ + g * l₂) = 1) :
    f * (q * (x * r₁ + y * r₂) - k * g) - g * (-(q * (x * l₁ + y * l₂)) - k * f) = q := by
  linear_combination q * h

/-- Theorem 2(a). If the opened values are shifted by `d₁, d₂` (an active attack on the
opening), the derived pair misses the Bezout identity by exactly `x d₁ + y d₂`. -/
theorem tampered_opening (f g r₁ l₁ r₂ l₂ x y d₁ d₂ : R)
    (h : x * (f * r₁ + g * l₁ + d₁) + y * (f * r₂ + g * l₂ + d₂) = 1) :
    (x * r₁ + y * r₂) * f + (x * l₁ + y * l₂) * g = 1 - (x * d₁ + y * d₂) := by
  linear_combination h

/-- Theorem 2(b). So the final check `f G - g F = q` passes exactly when `q (x d₁ + y d₂) = 0`:
a condition on public values and the shifts. What is proved is this equivalence, for shifts
`d₁, d₂` of the two opened values. That the abort bit is harmless is an argument made in the
notes (it needs the shifts to be chosen independently of the secrets); it is not a Lean
theorem, and it is FALSE for the shifts a real multiplication protocol allows: see
`beaver_shifted_opening` below. -/
theorem tampered_check_iff (f g r₁ l₁ r₂ l₂ x y d₁ d₂ q : R)
    (h : x * (f * r₁ + g * l₁ + d₁) + y * (f * r₂ + g * l₂ + d₂) = 1) :
    f * (q * (x * r₁ + y * r₂)) - g * (-(q * (x * l₁ + y * l₂))) = q ↔
      q * (x * d₁ + y * d₂) = 0 := by
  have key : f * (q * (x * r₁ + y * r₂)) - g * (-(q * (x * l₁ + y * l₂)))
      = q - q * (x * d₁ + y * d₂) := by
    linear_combination q * h
  rw [key]
  constructor
  · intro h1
    linear_combination -h1
  · intro h1
    rw [h1, sub_zero]

/-- In a domain with `q ≠ 0` the condition is `x d₁ + y d₂ = 0`. -/
theorem tampered_check_iff_domain [IsDomain R] (f g r₁ l₁ r₂ l₂ x y d₁ d₂ q : R) (hq : q ≠ 0)
    (h : x * (f * r₁ + g * l₁ + d₁) + y * (f * r₂ + g * l₂ + d₂) = 1) :
    f * (q * (x * r₁ + y * r₂)) - g * (-(q * (x * l₁ + y * l₂))) = q ↔
      x * d₁ + y * d₂ = 0 := by
  rw [tampered_check_iff f g r₁ l₁ r₂ l₂ x y d₁ d₂ q h]
  constructor
  · intro h1
    rcases mul_eq_zero.mp h1 with h2 | h2
    · exact absurd h2 hq
    · exact h2
  · intro h1
    rw [h1, mul_zero]

/-- A single shifted opening with a nonzero Bezout coefficient is always caught. -/
theorem single_tamper_caught [IsDomain R] (f g r₁ l₁ r₂ l₂ x y d q : R)
    (hq : q ≠ 0) (hx : x ≠ 0) (hd : d ≠ 0)
    (h : x * (f * r₁ + g * l₁ + d) + y * (f * r₂ + g * l₂) = 1) :
    f * (q * (x * r₁ + y * r₂)) - g * (-(q * (x * l₁ + y * l₂))) ≠ q := by
  intro hpass
  have h' : x * (f * r₁ + g * l₁ + d) + y * (f * r₂ + g * l₂ + 0) = 1 := by
    linear_combination h
  have := (tampered_check_iff_domain f g r₁ l₁ r₂ l₂ x y d 0 q hq h').mp hpass
  have hxd : x * d = 0 := by linear_combination this
  exact (mul_ne_zero hx hd) hxd

/-- The same for a shift of the second opened value. -/
theorem single_tamper_caught_right [IsDomain R] (f g r₁ l₁ r₂ l₂ x y d q : R)
    (hq : q ≠ 0) (hy : y ≠ 0) (hd : d ≠ 0)
    (h : x * (f * r₁ + g * l₁) + y * (f * r₂ + g * l₂ + d) = 1) :
    f * (q * (x * r₁ + y * r₂)) - g * (-(q * (x * l₁ + y * l₂))) ≠ q := by
  intro hpass
  have h' : x * (f * r₁ + g * l₁ + 0) + y * (f * r₂ + g * l₂ + d) = 1 := by
    linear_combination h
  have := (tampered_check_iff_domain f g r₁ l₁ r₂ l₂ x y 0 d q hq h').mp hpass
  have hyd : y * d = 0 := by linear_combination this
  exact (mul_ne_zero hy hd) hyd

/-- The attack found in review (experiment E9). In a Beaver multiplication of `x` and `y` with
triple `(a, b, a b)` the parties open `x - a` and `y - b`. If the second opened value is
shifted by `δ`, the "product" is `x y + δ x`: the error is the attacker's number times a
secret. With `x = f` and a large `δ` the opened `gamma` reveals `f`. So everything `gamma`
depends on must pass the MAC check before `gamma` is opened. -/
theorem beaver_shifted_opening (x y a b δ : R) :
    a * b + (x - a) * b + (y - b + δ) * a + (x - a) * (y - b + δ) = x * y + δ * x := by
  ring

/-- A shift of the derived pair `(u, v)` (or of the shares of the masks) is not a public
predicate either: the Bezout identity is then off by `du f + dv g`, which depends on the key. -/
theorem shifted_pair_defect (f g u v du dv : R) (h : u * f + v * g = 1) :
    (u + du) * f + (v + dv) * g = 1 + (du * f + dv * g) := by
  linear_combination h

/-- Theorem 1(d). The completion is unique up to multiples of `(f, g)`: two solutions of the
NTRU equation for coprime `f, g` differ by `k (f, g)`. The class of `(F, G)` modulo `(f, g)`
is therefore an invariant of the key; the reduced `(F, G)` is its canonical representative. -/
theorem completion_unique [IsDomain R] (f g F G F' G' q : R) (hf : f ≠ 0)
    (hc : IsCoprime f g) (h₁ : f * G - g * F = q) (h₂ : f * G' - g * F' = q) :
    ∃ k, F' = F + k * f ∧ G' = G + k * g := by
  have e : f * (G' - G) = g * (F' - F) := by linear_combination h₂ - h₁
  have hdvd : f ∣ g * (F' - F) := ⟨G' - G, e.symm⟩
  obtain ⟨k, hk⟩ := hc.dvd_of_dvd_mul_left hdvd
  refine ⟨k, by linear_combination hk, ?_⟩
  have e2 : f * (G' - G) = f * (k * g) := by
    rw [e, hk]; ring
  have := mul_left_cancel₀ hf e2
  linear_combination this

/-- Signing identity. With integer vectors `eps₁ = -c F - q z₁`, `eps₂ = c f - q z₂` (the
basis coordinates of the signature, scaled by `q`), the signature computed from the basis is
`q` times `(c - z₁ g - z₂ G, z₁ f + z₂ F)`. So only `z₁, z₂` and the basis modulo `q` are
needed to output `s₂ = z₁ f + z₂ F mod q`. -/
theorem signature_from_coordinates (f g F G c z₁ z₂ q : R) (h : f * G - g * F = q) :
    (-(c * F) - q * z₁) * g + (c * f - q * z₂) * G = q * (c - z₁ * g - z₂ * G) ∧
    -((-(c * F) - q * z₁) * f + (c * f - q * z₂) * F) = q * (z₁ * f + z₂ * F) := by
  constructor
  · linear_combination c * h
  · ring

/-- The basis coordinates are recovered from the signature by the secret key alone:
`f s₁ + g s₂ = q eps₂` and `F s₁ + G s₂ = -q eps₁` for `(s₁, s₂) = eps₁ (g, -f) + eps₂ (G, -F)`.
(The converse remark, that known coordinates of two signatures give the key, is argued in
note 02 section 1 and is not proved here.) -/
theorem coordinates_from_signature (f g F G e₁ e₂ q : R) (h : f * G - g * F = q) :
    f * (e₁ * g + e₂ * G) + g * (-(e₁ * f + e₂ * F)) = q * e₂ ∧
    F * (e₁ * g + e₂ * G) + G * (-(e₁ * f + e₂ * F)) = -(q * e₁) := by
  constructor
  · linear_combination e₂ * h
  · linear_combination -e₁ * h

/-- A flat key `f f* + g g* = q` completes itself: `(F, G) = (-g*, f*)`. Here `fs, gs` are
arbitrary ring elements standing for the adjoints (the adjoint is not modelled), so this is
only the one-line identity behind the remark. -/
theorem flat_key_completes (f g fs gs q : R) (h : f * fs + g * gs = q) :
    f * fs - g * (-gs) = q := by
  linear_combination h

end Wings
