import LambeFormal.Spectrum
import LambeFormal.Resultants
import Mathlib.Algebra.Ring.Parity

/-! Identification of the integer descent with the norm over all degree-512 embeddings. -/

open Polynomial

namespace LambeFormal

theorem negacyclicRoot_eq_pow (i : ℕ) : negacyclicRoot i = root1024 ^ (2 * i + 1) := by
  rw [negacyclicRoot, ← pow_mul, pow_succ, mul_comm]

theorem negacyclicRoot_injective : Function.Injective (fun i : Fin 512 => negacyclicRoot i) := by
  intro i j h
  have hi := i.isLt
  have hj := j.isLt
  simp only [negacyclicRoot_eq_pow] at h
  have he := root1024_primitive.pow_inj (by omega : 2 * (i : ℕ) + 1 < 1024)
    (by omega : 2 * (j : ℕ) + 1 < 1024) h
  exact Fin.ext (by omega)

theorem every_negacyclicRoot {z : ℂ} (hz : z ^ 512 = -1) :
    ∃ i : Fin 512, negacyclicRoot i = z := by
  have h : z ^ 1024 = 1 := by
    rw [show (1024 : ℕ) = 512 * 2 by decide, pow_mul, hz, neg_one_sq]
  obtain ⟨j, hj, rfl⟩ := root1024_primitive.eq_pow_of_pow_eq_one h
  have hodd : Odd j := by
    by_contra hnot
    have heven := Nat.not_odd_iff_even.mp hnot
    rw [pow_right_comm, root1024_pow512, heven.neg_one_pow] at hz
    exact (by norm_num : (1 : ℂ) ≠ -1) hz
  obtain ⟨i, hi⟩ := hodd
  refine ⟨⟨i, by omega⟩, ?_⟩
  simpa [negacyclicRoot_eq_pow, Nat.two_mul] using congrArg (fun m : ℕ => root1024 ^ m) hi.symm

theorem resultant_eq_embedding_product (a : IntegralRing) :
    (resultant a : ℂ) = ∏ i : Fin 512, integralEval (negacyclicRoot_pow512 i) a := by
  have h := normTower_eval_prod (Int.castRingHom ℂ) (ringRepresentative a)
    9 9 (by decide) root1024_pow512 root1024_pow2_primitive
  rw [ninth_scalar, eval₂_C, Int.coe_castRingHom] at h
  rw [← Finset.prod_range (fun i => integralEval (negacyclicRoot_pow512 i) a)]
  refine h.trans (Finset.prod_congr rfl fun i _ => ?_)
  calc
    _ = integralEval (negacyclicRoot_pow512 i)
        (AdjoinRoot.mk (negacyclicModulus ℤ 512) (ringRepresentative a)) :=
      (Negacyclic.evaluate_mk _ _ (negacyclicRoot_pow512 i) _).symm
    _ = _ := by rw [ringRepresentative, Negacyclic.mk_representative]

end LambeFormal
