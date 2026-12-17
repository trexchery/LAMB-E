import Wings.MaskedBezout
import LambeFormal.CanonicalCorrection
import Mathlib.Tactic.Ring

/-!
# Canonical completion class

Manuscript Theorem 2 concludes by subtracting `k (f, g)`. Preservation of the NTRU
equation is `Wings.reduce_keeps_ntru`. Uniqueness of the class in a domain is
`Wings.completion_unique`. The half-open cell contains at most one integer vector, so
a completion class has at most one representative whose center lies in that cell.

`Z[X]/(X^512 + 1)` is a domain because `X^512 + 1 = Φ_1024` is irreducible over `ℚ`.
Cyclotomic irreducibility is not proved in this development; the ring lemmas are stated
for an arbitrary integral domain, which is the hypothesis `completion_unique` already uses.
-/

namespace LambeFormal

theorem center_numerator_shift {R : Type*} [CommRing R] (D U c k : R) (h : U = c * D) :
    U - k * D = (c - k) * D := by
  rw [h]
  ring

theorem theorem2_preserves_ntru {R : Type*} [CommRing R] (f g F G k q : R)
    (h : f * G - g * F = q) :
    f * (G - k * g) - g * (F - k * f) = q :=
  Wings.reduce_keeps_ntru f g F G k q h

theorem theorem2_solutions_differ_by_k {R : Type*} [CommRing R] [IsDomain R]
    (f g F G F' G' q : R) (hf : f ≠ 0) (hc : IsCoprime f g)
    (h₁ : f * G - g * F = q) (h₂ : f * G' - g * F' = q) :
    ∃ k, F' = F + k * f ∧ G' = G + k * g :=
  Wings.completion_unique f g F G F' G' q hf hc h₁ h₂

theorem half_open_cell_vectors_unique {n : ℕ} (c : Fin n → ℚ) (k k' : Fin n → ℤ)
    (hk : ∀ i, (k i : ℚ) - (1 : ℚ) / 2 ≤ c i ∧ c i < (k i : ℚ) + (1 : ℚ) / 2)
    (hk' : ∀ i, (k' i : ℚ) - (1 : ℚ) / 2 ≤ c i ∧ c i < (k' i : ℚ) + (1 : ℚ) / 2) :
    k = k' := by
  funext i
  exact (exists_unique_half_open_cell (c i)).unique (hk i) (hk' i)

/-- At most one integer vector sends every coefficient of `c` into `[-1/2, 1/2)`. -/
theorem at_most_one_canonical_offset {n : ℕ} (c : Fin n → ℚ) (k k' : Fin n → ℤ)
    (hk : ∀ i, -((1 : ℚ) / 2) ≤ c i - (k i : ℚ) ∧ c i - (k i : ℚ) < (1 : ℚ) / 2)
    (hk' : ∀ i, -((1 : ℚ) / 2) ≤ c i - (k' i : ℚ) ∧ c i - (k' i : ℚ) < (1 : ℚ) / 2) :
    k = k' := by
  funext i
  have hkcell : (k i : ℚ) - (1 : ℚ) / 2 ≤ c i ∧ c i < (k i : ℚ) + (1 : ℚ) / 2 := by
    constructor <;> linarith [hk i]
  have hk'cell : (k' i : ℚ) - (1 : ℚ) / 2 ≤ c i ∧ c i < (k' i : ℚ) + (1 : ℚ) / 2 := by
    constructor <;> linarith [hk' i]
  exact (exists_unique_half_open_cell (c i)).unique hkcell hk'cell

end LambeFormal
