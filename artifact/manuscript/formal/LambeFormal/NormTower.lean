import LambeFormal.Descent
import LambeFormal.Negacyclic
import Mathlib.RingTheory.RootsOfUnity.PrimitiveRoots

/-! Norm descent with reduction in each smaller negacyclic ring. -/

open Polynomial

namespace LambeFormal

noncomputable section

variable {A S : Type*} [CommRing A] [CommRing S]

def normStep (B : A[X]) : A[X] :=
  evenPart B ^ 2 - X * oddPart B ^ 2

/-- Starting in dimension `2^k`, each step uses the canonical remainder in half the
previous dimension. The theorems use the tower only at levels `j ≤ k`. -/
def normTower (k : ℕ) (B : A[X]) : ℕ → A[X]
  | 0 => B
  | j + 1 => normStep (normTower k B j) %ₘ negacyclicModulus A (2 ^ (k - (j + 1)))

theorem normStep_eval (f : A →+* S) (B : A[X]) (z : S) :
    (normStep B).eval₂ f (z ^ 2) = B.eval₂ f z * B.eval₂ f (-z) := by
  have h := congrArg (eval₂ f z) (mul_negX_descent B)
  simpa [normStep, eval₂_mul, eval₂_comp, eval₂_neg, eval₂_X, eval₂_pow] using h.symm

theorem normTower_succ_eval (f : A →+* S) (B : A[X]) {k j : ℕ} (hj : j < k)
    {z : S} (hz : z ^ (2 ^ (k - j)) = -1) :
    (normTower k B (j + 1)).eval₂ f (z ^ 2) =
      (normTower k B j).eval₂ f z * (normTower k B j).eval₂ f (-z) := by
  have hroot : (negacyclicModulus A (2 ^ (k - (j + 1)))).eval₂ f (z ^ 2) = 0 := by
    rw [Negacyclic.eval₂_modulus, ← pow_mul, ← pow_succ',
      show k - (j + 1) + 1 = k - j by omega, hz, neg_add_cancel]
  rw [normTower, eval₂_modByMonic_eq_self_of_root hroot, normStep_eval]

theorem normTower_succ_degree_lt [Nontrivial A] (B : A[X]) (k j : ℕ) :
    (normTower k B (j + 1)).degree < (2 ^ (k - (j + 1)) : ℕ) := by
  rw [normTower]
  calc
    _ < (negacyclicModulus A (2 ^ (k - (j + 1)))).degree :=
      degree_modByMonic_lt _ (Negacyclic.modulus_monic (by positivity))
    _ ≤ _ := by simpa using
      (degree_le_natDegree (p := negacyclicModulus A (2 ^ (k - (j + 1)))))

private theorem prod_range_double {M : Type*} [CommMonoid M] (f : ℕ → M) (m : ℕ) :
    (∏ i ∈ Finset.range (2 * m), f i) =
      (∏ i ∈ Finset.range m, f (2 * i)) * (∏ i ∈ Finset.range m, f (2 * i + 1)) := by
  induction m with
  | zero => simp
  | succ m ih =>
    rw [show 2 * (m + 1) = 2 * m + 1 + 1 by omega]
    simp only [Finset.prod_range_succ]
    rw [ih]
    ac_rfl

/-- A tower value is the product of the original values over the corresponding square-root
fibre. Multiplication by a primitive `2^j`th root enumerates that fibre. -/
theorem normTower_eval_prod [IsDomain S] (f : A →+* S) (B : A[X]) (k j : ℕ)
    (hj : j ≤ k) {z u : S} (hz : z ^ (2 ^ k) = -1) (hu : IsPrimitiveRoot u (2 ^ j)) :
    (normTower k B j).eval₂ f (z ^ (2 ^ j)) =
      ∏ i ∈ Finset.range (2 ^ j), B.eval₂ f (z * u ^ i) := by
  induction j generalizing z u with
  | zero => simp [normTower]
  | succ j ih =>
    have hj' : j ≤ k := by omega
    have hroot : (z ^ (2 ^ j)) ^ (2 ^ (k - j)) = -1 := by
      rw [← pow_mul, ← pow_add, Nat.add_sub_of_le hj', hz]
    have hpos : 0 < (2 : ℕ) ^ (j + 1) := by positivity
    have hu₂ : IsPrimitiveRoot (u ^ 2) (2 ^ j) := hu.pow hpos (pow_succ' 2 j)
    have hu_neg : u ^ (2 ^ j) = -1 :=
      (hu.pow hpos (pow_succ 2 j)).eq_neg_one_of_two_right
    have hzu : (z * u) ^ (2 ^ k) = -1 := by
      rw [mul_pow, hz, (hu.pow_eq_one_iff_dvd _).mpr (pow_dvd_pow 2 hj), mul_one]
    have hneg : -(z ^ (2 ^ j)) = (z * u) ^ (2 ^ j) := by
      rw [mul_pow, hu_neg, mul_neg_one]
    rw [show z ^ (2 ^ (j + 1)) = (z ^ (2 ^ j)) ^ 2 by rw [← pow_mul, pow_succ],
      normTower_succ_eval f B (by omega : j < k) hroot, hneg,
      ih hj' hz hu₂, ih hj' hzu hu₂, pow_succ' (2 : ℕ) j, prod_range_double]
    congr 1
    · apply Finset.prod_congr rfl
      intro i _
      rw [pow_mul]
    · apply Finset.prod_congr rfl
      intro i _
      rw [pow_succ u (2 * i), pow_mul u 2 i]
      congr 1
      ac_rfl

/-- Iterating the ring identity gives the denominator without the ninth factor. -/
theorem normTower_eval_mul_complement (f : A →+* S) (B : A[X]) (k j : ℕ)
    (hj : j ≤ k) {z : S} (hz : z ^ (2 ^ k) = -1) :
    (normTower k B j).eval₂ f (z ^ (2 ^ j)) =
      B.eval₂ f z * ∏ i ∈ Finset.range j, (normTower k B i).eval₂ f (-(z ^ (2 ^ i))) := by
  induction j with
  | zero => simp [normTower]
  | succ j ih =>
    have hj' : j ≤ k := by omega
    have hroot : (z ^ (2 ^ j)) ^ (2 ^ (k - j)) = -1 := by
      rw [← pow_mul, ← pow_add, Nat.add_sub_of_le hj', hz]
    rw [show z ^ (2 ^ (j + 1)) = (z ^ (2 ^ j)) ^ 2 by rw [← pow_mul, pow_succ],
      normTower_succ_eval f B (by omega : j < k) hroot,
      ih hj', Finset.prod_range_succ, mul_assoc]

end

end LambeFormal
