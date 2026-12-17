import Mathlib.Algebra.Polynomial.Expand
import Mathlib.Algebra.Polynomial.Coeff
import Mathlib.Algebra.Polynomial.Eval.Defs
import Mathlib.Tactic.Ring

/-!
# One descent step for the norm

Manuscript `LAMB-E.typ` at `8fde8a8`, “Descent and the reciprocal”, and the opening of the
Theorem 2 proof. Split `B = Bₑ(Y) + X Bₒ(Y)` with `Y = X²`. The replacement
`Bₑ² - Y Bₒ²` equals `B(X) B(-X)`. Read in the polynomial ring over `Y`, this is the
step `Bⱼ Bⱼ⁻ = Bⱼ₊₁` after the variable has been reindexed to `X^(2ʲ)`.
-/

open Polynomial

namespace LambeFormal

noncomputable def evenPart {R : Type*} [Semiring R] (p : R[X]) : R[X] :=
  ∑ i ∈ Finset.range (p.natDegree + 1), monomial i (p.coeff (2 * i))

noncomputable def oddPart {R : Type*} [Semiring R] (p : R[X]) : R[X] :=
  ∑ i ∈ Finset.range (p.natDegree + 1), monomial i (p.coeff (2 * i + 1))

variable {R : Type*} [CommRing R]

lemma coeff_comp_X_sq (p : R[X]) (n : ℕ) :
    (p.comp (X ^ 2)).coeff n = if n % 2 = 0 then p.coeff (n / 2) else 0 := by
  rw [← expand_eq_comp_X_pow, coeff_expand (by decide : 0 < 2)]
  simp only [Nat.dvd_iff_mod_eq_zero]

lemma coeff_evenPart (p : R[X]) (k : ℕ) : (evenPart p).coeff k = p.coeff (2 * k) := by
  simp only [evenPart, finsetSum_coeff, coeff_monomial, Finsupp.single_apply,
    Finset.sum_ite_eq', Finset.mem_range, not_lt, ite_eq_left_iff]
  intro h
  exact (coeff_eq_zero_of_natDegree_lt (by omega)).symm

lemma coeff_oddPart (p : R[X]) (k : ℕ) : (oddPart p).coeff k = p.coeff (2 * k + 1) := by
  simp only [oddPart, finsetSum_coeff, coeff_monomial, Finsupp.single_apply,
    Finset.sum_ite_eq', Finset.mem_range, not_lt, ite_eq_left_iff]
  intro h
  exact (coeff_eq_zero_of_natDegree_lt (by omega)).symm

theorem even_odd_decomp (p : R[X]) :
    (evenPart p).comp (X ^ 2) + X * (oddPart p).comp (X ^ 2) = p := by
  ext n
  rw [coeff_add]
  by_cases hn0 : n = 0
  · subst hn0
    rw [coeff_comp_X_sq, coeff_X_mul_zero]
    simp [coeff_evenPart]
  · obtain ⟨m, rfl⟩ := Nat.exists_eq_succ_of_ne_zero hn0
    rw [coeff_X_mul, coeff_comp_X_sq, coeff_comp_X_sq]
    by_cases hm : (m + 1) % 2 = 0
    · have hmodd : m % 2 = 1 := by omega
      have hdiv : 2 * ((m + 1) / 2) = m + 1 := by omega
      simp [hm, hmodd, coeff_evenPart, hdiv]
    · have hmeven : m % 2 = 0 := by omega
      have hdiv : 2 * (m / 2) + 1 = m + 1 := by omega
      simp [hm, hmeven, coeff_oddPart, hdiv]

/-- `B(X) B(-X) = (Bₑ² - Y Bₒ²)` evaluated at `Y = X²`. -/
theorem mul_negX_descent (p : R[X]) :
    p * p.comp (-X) =
      ((evenPart p) ^ 2 - X * (oddPart p) ^ 2).comp (X ^ 2) := by
  have hdecomp : p = (evenPart p).comp (X ^ 2) + X * (oddPart p).comp (X ^ 2) :=
    (even_odd_decomp p).symm
  set e := evenPart p
  set o := oddPart p
  have hsq : ((X : R[X]) ^ 2).comp (-X) = X ^ 2 := by
    rw [pow_comp, X_comp]
    ring
  have hneg : p.comp (-X) = e.comp (X ^ 2) - X * o.comp (X ^ 2) := by
    rw [hdecomp, add_comp, mul_comp, comp_assoc, comp_assoc, hsq, X_comp]
    ring
  rw [hneg, hdecomp, sub_comp, mul_comp, X_comp, pow_comp, pow_comp]
  ring

end LambeFormal
