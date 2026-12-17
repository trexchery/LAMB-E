import LambeFormal.Negacyclic
import Mathlib.Algebra.Polynomial.Expand

/-! Inserting zero coefficients between entries in the negacyclic norm tower. -/

open Polynomial

namespace LambeFormal.Negacyclic

noncomputable section

variable {A S : Type*} [CommRing A] [CommRing S] {m n p d e : ℕ}

def expandRing (h : n = m * d) : Negacyclic A m →+* Negacyclic A n :=
  evaluate (AdjoinRoot.of (negacyclicModulus A n)) (generator A n ^ d)
    (by rw [← pow_mul, mul_comm d m, ← h, generator_pow])

@[simp] theorem expandRing_of (h : n = m * d) (a : A) :
    expandRing h (AdjoinRoot.of (negacyclicModulus A m) a) =
      AdjoinRoot.of (negacyclicModulus A n) a := by simp [expandRing]

@[simp] theorem expandRing_generator (h : n = m * d) :
    expandRing h (generator A m) = generator A n ^ d := by simp [expandRing]

theorem expandRing_mk (h : n = m * d) (a : A[X]) :
    expandRing h (AdjoinRoot.mk (negacyclicModulus A m) a) =
      AdjoinRoot.mk (negacyclicModulus A n) (expand A d a) := by
  have hof : (AdjoinRoot.mk (negacyclicModulus A n)).comp C =
      AdjoinRoot.of (negacyclicModulus A n) := RingHom.ext fun x => AdjoinRoot.mk_C x
  rw [expandRing, evaluate_mk, coe_expand, Polynomial.hom_eval₂, hof, map_pow]
  rfl

theorem expandRing_comp (h₁ : n = m * d) (h₂ : p = n * e) (h₃ : p = m * (d * e)) :
    (expandRing h₂).comp (expandRing h₁) = (expandRing h₃ : Negacyclic A m →+* _) := by
  apply AdjoinRoot.ringHom_ext
  · apply RingHom.ext
    intro x
    simp only [RingHom.comp_apply, expandRing_of]
  · simp only [RingHom.comp_apply, expandRing_generator, map_pow, ← pow_mul, mul_comm e d]

theorem changeCoeffs_expandRing (f : A →+* S) (h : n = m * d) (x : Negacyclic A m) :
    changeCoeffs f n (expandRing h x) = expandRing h (changeCoeffs f m x) := by
  induction x using AdjoinRoot.induction_on with
  | ih a =>
    rw [expandRing_mk, changeCoeffs_mk, changeCoeffs_mk, expandRing_mk, Polynomial.map_expand]

theorem representative_mk_of_degree_lt [Nontrivial A] (hm : 0 < m) {a : A[X]}
    (h : a.degree < m) : representative hm (AdjoinRoot.mk (negacyclicModulus A m) a) = a := by
  rw [representative_mk]
  apply (modByMonic_eq_self_iff (modulus_monic hm)).mpr
  rw [degree_eq_natDegree (modulus_monic (A := A) hm).ne_zero, modulus_natDegree]
  exact h

theorem representative_expandRing [Nontrivial A] (hm : 0 < m) (hd : 0 < d) (h : n = m * d)
    (hn : 0 < n) (x : Negacyclic A m) :
    representative hn (expandRing h x) = expand A d (representative hm x) := by
  rw [← mk_representative hm x, expandRing_mk, mk_representative]
  apply representative_mk_of_degree_lt
  rw [show n = m * d from h]
  have hdg : (representative hm x).natDegree < m := by
    by_cases hx : representative hm x = 0
    · simpa [hx] using hm
    · exact (natDegree_lt_iff_degree_lt hx).mpr (representative_degree_lt hm x)
  apply degree_le_natDegree.trans_lt
  rw [natDegree_expand, Nat.cast_lt]
  exact Nat.mul_lt_mul_of_pos_right hdg hd

theorem coefficients_expandRing [Nontrivial A] (hm : 0 < m) (hd : 0 < d) (h : n = m * d)
    (hn : 0 < n) (x : Negacyclic A m) (i : Fin m) :
    coefficients hn (expandRing h x) ⟨(i : ℕ) * d, h.symm ▸ Nat.mul_lt_mul_of_pos_right i.isLt hd⟩ =
      coefficients hm x i := by
  simp only [coefficients_apply, representative_expandRing hm hd h hn, coeff_expand_mul hd]

theorem coeff_abs_bound_expandRing {A : Type*} [CommRing A] [LinearOrder A] [IsStrictOrderedRing A]
    (hm : 0 < m) (hd : 0 < d) (h : n = m * d) (hn : 0 < n) (x : Negacyclic A m)
    {M : A} (hM : 0 ≤ M) (hx : ∀ j, |coefficients hm x j| ≤ M) (i : Fin n) :
    |coefficients hn (expandRing h x) i| ≤ M := by
  rw [coefficients_apply, representative_expandRing hm hd h hn, coeff_expand hd]
  split_ifs with hdiv
  · have hi : (i : ℕ) < m * d := h ▸ i.isLt
    exact hx ⟨_, (Nat.div_lt_iff_lt_mul hd).mpr hi⟩
  · simpa using hM

end

end LambeFormal.Negacyclic
