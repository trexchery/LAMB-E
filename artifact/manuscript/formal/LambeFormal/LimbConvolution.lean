import LambeFormal.Negacyclic
import Mathlib.Algebra.BigOperators.NatAntidiagonal
import Mathlib.Algebra.Order.BigOperators.Group.Finset
import Mathlib.Tactic.Linarith

/-! Coefficient bounds with one signed negacyclic term per ring coordinate. -/

open Polynomial

namespace LambeFormal

noncomputable section

theorem coeff_mul_range {A : Type*} [CommRing A] {p q : A[X]} {m : ℕ}
    (hp : p.degree < m) (k : ℕ) :
    (p * q).coeff k = ∑ i ∈ Finset.range m,
      if i ≤ k then p.coeff i * q.coeff (k - i) else 0 := by
  rw [Polynomial.coeff_mul, Finset.Nat.sum_antidiagonal_eq_sum_range_succ_mk]
  let v (i : ℕ) := if i ≤ k then p.coeff i * q.coeff (k - i) else 0
  calc
    _ = ∑ i ∈ Finset.range (k + 1), v i := by
      apply Finset.sum_congr rfl
      intro i hi
      exact (ite_eq_left (Nat.le_of_lt_succ (Finset.mem_range.mp hi))).symm
    _ = ∑ i ∈ Finset.range m, v i := by
      rcases le_total (k + 1) m with h | h
      · apply Finset.sum_subset (Finset.range_mono h)
        intro i _ hi
        exact ite_eq_right (by simpa only [Finset.mem_range, Nat.lt_succ_iff] using hi)
      · symm
        apply Finset.sum_subset (Finset.range_mono h)
        intro i _ hi
        have hm : m ≤ i := Nat.le_of_not_gt (mt Finset.mem_range.mpr hi)
        have hz := coeff_eq_zero_of_degree_lt (hp.trans_le (Nat.cast_le.mpr hm))
        simp only [v, hz, zero_mul, ite_self]

namespace Negacyclic

variable {A : Type*} [CommRing A] [Nontrivial A] {m : ℕ}

theorem representative_mul_coeff (hm : 0 < m) (a b : Negacyclic A m) (i : Fin m) :
    coefficients hm (a * b) i = ((representative hm a) * (representative hm b)).coeff i -
      ((representative hm a) * (representative hm b)).coeff ((i : ℕ) + m) := by
  let M := negacyclicModulus A m
  let v := representative hm a * representative hm b
  let r := representative hm (a * b)
  let d := v /ₘ M
  have hr : r = v %ₘ M := by
    have h : AdjoinRoot.mk M v = a * b := by
      dsimp only [M, v]
      rw [map_mul, mk_representative, mk_representative]
    change representative hm (a * b) = v %ₘ negacyclicModulus A m
    rw [← h, representative_mk]
  have hde : d.natDegree < m := by
    have hnat (x : Negacyclic A m) : (representative hm x).natDegree < m := by
      by_cases hx : representative hm x = 0
      · simpa [hx] using hm
      · exact (natDegree_lt_iff_degree_lt hx).mpr (representative_degree_lt hm x)
    have ha := hnat a
    have hb := hnat b
    have hv := natDegree_mul_le (p := representative hm a) (q := representative hm b)
    dsimp only [d, M]
    rw [natDegree_divByMonic _ (modulus_monic hm), modulus_natDegree]
    dsimp only [v]
    omega
  have hmerge : r + (X ^ m + 1) * d = v := by
    rw [hr]
    exact modByMonic_add_div v M
  have hk := congrArg (fun p : A[X] => p.coeff (i : ℕ)) hmerge
  have hk' := congrArg (fun p : A[X] => p.coeff ((i : ℕ) + m)) hmerge
  have hrz : r.coeff ((i : ℕ) + m) = 0 := coeff_eq_zero_of_degree_lt
    ((representative_degree_lt hm (a * b)).trans_le (Nat.cast_le.mpr (Nat.le_add_left _ _)))
  have hdz : d.coeff ((i : ℕ) + m) = 0 := coeff_eq_zero_of_natDegree_lt (by omega)
  simp only [coeff_add, add_mul, one_mul, coeff_X_pow_mul',
    ite_eq_right (not_le.mpr i.isLt), zero_add] at hk
  simp only [coeff_add, add_mul, one_mul, coeff_X_pow_mul, hrz, hdz, add_zero, zero_add] at hk'
  rw [coefficients_apply]
  change r.coeff i = v.coeff i - v.coeff ((i : ℕ) + m)
  rw [← hk, ← hk', add_sub_cancel_right]

theorem coeff_mul_signed (hm : 0 < m) (a b : Negacyclic A m) (k : Fin m) :
    coefficients hm (a * b) k = ∑ i : Fin m, coefficients hm a i *
      (if i ≤ k then coefficients hm b ⟨(k : ℕ) - (i : ℕ),
        (Nat.sub_le _ _).trans_lt k.isLt⟩ else
        -(representative hm b).coeff ((k : ℕ) + m - (i : ℕ))) := by
  let p := representative hm a
  let q := representative hm b
  have hp : p.degree < m := representative_degree_lt hm a
  have hq : q.degree < m := representative_degree_lt hm b
  rw [representative_mul_coeff, coeff_mul_range hp, coeff_mul_range hp, ← Finset.sum_sub_distrib]
  rw [Finset.sum_range (fun i => (if i ≤ (k : ℕ) then p.coeff i * q.coeff ((k : ℕ) - i) else 0) -
    (if i ≤ (k : ℕ) + m then p.coeff i * q.coeff ((k : ℕ) + m - i) else 0))]
  apply Finset.sum_congr rfl
  intro i _
  have hi : (i : ℕ) < m := i.isLt
  have hbig : (i : ℕ) ≤ (k : ℕ) + m := by omega
  rw [ite_eq_left hbig]
  simp only [coefficients_apply]
  by_cases h : i ≤ k
  · have hi' : (i : ℕ) ≤ (k : ℕ) := h
    have hzero : q.coeff ((k : ℕ) + m - (i : ℕ)) = 0 :=
      coeff_eq_zero_of_degree_lt (hq.trans_le (Nat.cast_le.mpr (by omega)))
    simp only [h, hi', ite_true, hzero, mul_zero, sub_zero]
    rfl
  · have hi' : ¬(i : ℕ) ≤ (k : ℕ) := h
    simp only [h, hi', ite_false, zero_sub, mul_neg]
    rfl

theorem coeff_mul_abs_le_l1 {A : Type*} [CommRing A] [LinearOrder A] [IsStrictOrderedRing A]
    (hm : 0 < m) (a b : Negacyclic A m) {M : A}
    (hb : ∀ j, |coefficients hm b j| ≤ M) (k : Fin m) :
    |coefficients hm (a * b) k| ≤ (∑ i : Fin m, |coefficients hm a i|) * M := by
  rw [coeff_mul_signed, Finset.sum_mul]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply Finset.sum_le_sum
  intro i _
  rw [abs_mul]
  apply mul_le_mul_of_nonneg_left _ (abs_nonneg _)
  split_ifs with hi
  · apply hb
  · have h : (k : ℕ) + m - (i : ℕ) < m := by have := i.isLt; omega
    rw [abs_neg]
    exact hb ⟨_, h⟩

theorem coeff_mul_abs_le {A : Type*} [CommRing A] [LinearOrder A] [IsStrictOrderedRing A]
    (hm : 0 < m) (a b : Negacyclic A m) {M N : A} (hN : 0 ≤ N)
    (ha : ∀ j, |coefficients hm a j| ≤ M) (hb : ∀ j, |coefficients hm b j| ≤ N)
    (k : Fin m) : |coefficients hm (a * b) k| ≤ (m : A) * M * N := by
  apply (coeff_mul_abs_le_l1 hm a b hb k).trans
  apply mul_le_mul_of_nonneg_right _ hN
  calc
    _ ≤ ∑ _ : Fin m, M := Finset.sum_le_sum fun i _ => ha i
    _ = _ := by simp [nsmul_eq_mul]

end Negacyclic

/-- Each output position contains at most `m * l` signed digit products when
the first input has `l` positions. -/
theorem limbConvolution_bound {m l : ℕ} (hm : 0 < m) (A B : (Negacyclic ℤ m)[X])
    (hA : A.degree < l) {M N : ℤ} (hM : 0 ≤ M) (hN : 0 ≤ N)
    (ha : ∀ t i, |Negacyclic.coefficients hm (A.coeff t) i| ≤ M)
    (hb : ∀ t i, |Negacyclic.coefficients hm (B.coeff t) i| ≤ N) (t : ℕ) (i : Fin m) :
    |Negacyclic.coefficients hm ((A * B).coeff t) i| ≤ (l : ℤ) * m * M * N := by
  rw [coeff_mul_range hA]
  simp only [map_sum, Finset.sum_apply]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  calc
    _ ≤ ∑ _ ∈ Finset.range l, (m : ℤ) * M * N := by
      apply Finset.sum_le_sum
      intro k _
      split_ifs with hk
      · exact Negacyclic.coeff_mul_abs_le hm _ _ hN (ha k) (hb (t - k)) i
      · simp only [map_zero, Pi.zero_apply, abs_zero]
        positivity
    _ = _ := by simp only [Finset.sum_const, Finset.card_range, nsmul_eq_mul]; ring

end

end LambeFormal
