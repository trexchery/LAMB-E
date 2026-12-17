import Mathlib.RingTheory.AdjoinRoot
import Mathlib.RingTheory.Polynomial.Cyclotomic.Roots
import Mathlib.Algebra.Polynomial.Eval.Degree
import Mathlib.Tactic.NormNum

/-! The integral and rational coefficient rings used in Theorem 2. -/

open Polynomial Module

namespace LambeFormal

noncomputable section

def negacyclicModulus (A : Type*) [Ring A] (n : ℕ) : A[X] := X ^ n + 1

abbrev Negacyclic (A : Type*) [CommRing A] (n : ℕ) :=
  AdjoinRoot (negacyclicModulus A n)

namespace Negacyclic

variable {A S : Type*} [CommRing A] [CommRing S] {n : ℕ}

theorem modulus_monic (hn : 0 < n) : (negacyclicModulus A n).Monic := by
  simpa [negacyclicModulus] using
    (monic_X_pow_add_C (a := (1 : A)) hn.ne')

@[simp] theorem modulus_natDegree [Nontrivial A] :
    (negacyclicModulus A n).natDegree = n := by
  simp [negacyclicModulus]

@[simp] theorem map_modulus (f : A →+* S) (n : ℕ) :
    (negacyclicModulus A n).map f = negacyclicModulus S n := by
  simp [negacyclicModulus]

@[simp] theorem eval₂_modulus (f : A →+* S) (z : S) (n : ℕ) :
    (negacyclicModulus A n).eval₂ f z = z ^ n + 1 := by
  simp [negacyclicModulus]

abbrev generator (A : Type*) [CommRing A] (n : ℕ) : Negacyclic A n :=
  AdjoinRoot.root (negacyclicModulus A n)

@[simp] theorem generator_pow : generator A n ^ n = -1 := by
  have h := AdjoinRoot.eval₂_root (negacyclicModulus A n)
  rw [eval₂_modulus] at h
  exact eq_neg_of_add_eq_zero_left h

def evaluate (f : A →+* S) (z : S) (hz : z ^ n = -1) : Negacyclic A n →+* S :=
  AdjoinRoot.lift f z (by rw [eval₂_modulus, hz, neg_add_cancel])

@[simp] theorem evaluate_mk (f : A →+* S) (z : S) (hz : z ^ n = -1) (p : A[X]) :
    evaluate f z hz (AdjoinRoot.mk (negacyclicModulus A n) p) = p.eval₂ f z := by
  exact AdjoinRoot.lift_mk _ _

@[simp] theorem evaluate_of (f : A →+* S) (z : S) (hz : z ^ n = -1) (a : A) :
    evaluate f z hz (AdjoinRoot.of (negacyclicModulus A n) a) = f a := by
  rw [← AdjoinRoot.mk_C, evaluate_mk, eval₂_C]

@[simp] theorem evaluate_generator (f : A →+* S) (z : S) (hz : z ^ n = -1) :
    evaluate f z hz (generator A n) = z := by
  unfold evaluate
  exact AdjoinRoot.lift_root _

def representative (hn : 0 < n) : Negacyclic A n →ₗ[A] A[X] :=
  AdjoinRoot.modByMonicHom (modulus_monic hn)

@[simp] theorem representative_mk (hn : 0 < n) (p : A[X]) :
    representative hn (AdjoinRoot.mk (negacyclicModulus A n) p) =
      p %ₘ negacyclicModulus A n :=
  AdjoinRoot.modByMonicHom_mk _ _

@[simp] theorem mk_representative (hn : 0 < n) (a : Negacyclic A n) :
    AdjoinRoot.mk (negacyclicModulus A n) (representative hn a) = a :=
  AdjoinRoot.mk_leftInverse (modulus_monic hn) a

theorem representative_degree_lt [Nontrivial A] (hn : 0 < n) (a : Negacyclic A n) :
    (representative hn a).degree < n := by
  induction a using AdjoinRoot.induction_on with
  | ih p =>
    rw [representative_mk]
    calc
      _ < (negacyclicModulus A n).degree := degree_modByMonic_lt _ (modulus_monic hn)
      _ ≤ n := by simpa using (degree_le_natDegree (p := negacyclicModulus A n))

def coefficients [Nontrivial A] (hn : 0 < n) : Negacyclic A n ≃ₗ[A] (Fin n → A) :=
  ((AdjoinRoot.powerBasisAux' (modulus_monic (A := A) hn)).reindex
    (finCongr modulus_natDegree)).equivFun

@[simp] theorem coefficients_apply [Nontrivial A] (hn : 0 < n) (a : Negacyclic A n)
    (i : Fin n) : coefficients hn a i = (representative hn a).coeff i := by
  simp [coefficients, Basis.equivFun_apply, representative]

def changeCoeffs (f : A →+* S) (n : ℕ) : Negacyclic A n →+* Negacyclic S n :=
  AdjoinRoot.map f _ _ (by rw [map_modulus])

@[simp] theorem changeCoeffs_mk (f : A →+* S) (n : ℕ) (p : A[X]) :
    changeCoeffs f n (AdjoinRoot.mk (negacyclicModulus A n) p) =
      AdjoinRoot.mk (negacyclicModulus S n) (p.map f) := by
  change p.eval₂ ((AdjoinRoot.of (negacyclicModulus S n)).comp f) (generator S n) = _
  rw [← eval₂_map]
  exact AdjoinRoot.aeval_eq _

@[simp] theorem representative_changeCoeffs (f : A →+* S) (hn : 0 < n)
    (a : Negacyclic A n) : representative hn (changeCoeffs f n a) =
      (representative hn a).map f := by
  induction a using AdjoinRoot.induction_on with
  | ih p => simp [map_modByMonic f (modulus_monic hn)]

theorem changeCoeffs_injective (f : A →+* S) (hf : Function.Injective f) (hn : 0 < n) :
    Function.Injective (changeCoeffs f n) := by
  intro a b h
  have hr := congrArg (representative hn) h
  simp only [representative_changeCoeffs] at hr
  have he : representative hn a = representative hn b := by
    ext i
    apply hf
    simpa only [coeff_map] using congrArg (fun p : S[X] => p.coeff i) hr
  simpa only [mk_representative] using congrArg (AdjoinRoot.mk (negacyclicModulus A n)) he

@[simp] theorem coefficients_changeCoeffs [Nontrivial A] [Nontrivial S]
    (f : A →+* S) (hn : 0 < n) (a : Negacyclic A n) (i : Fin n) :
    coefficients hn (changeCoeffs f n a) i = f (coefficients hn a i) := by
  simp

theorem mul_neg_pow_pred {z : S} (hz : z ^ n = -1) (hn : 0 < n) :
    z * -z ^ (n - 1) = 1 := by
  rw [mul_neg, ← pow_succ', Nat.sub_add_cancel hn, hz, neg_neg]

private theorem inv_generator_pow (hn : 0 < n) :
    (-generator A n ^ (n - 1)) ^ n = -1 := by
  have h := congrArg (fun x : Negacyclic A n => x ^ n)
    (mul_neg_pow_pred (generator_pow (A := A) (n := n)) hn)
  rw [mul_pow, one_pow, generator_pow, neg_one_mul] at h
  exact neg_eq_iff_eq_neg.mp h

/-- The ring involution sends the generator to its inverse. -/
def adjoint (hn : 0 < n) : Negacyclic A n →+* Negacyclic A n :=
  evaluate (AdjoinRoot.of (negacyclicModulus A n))
    (-generator A n ^ (n - 1)) (inv_generator_pow hn)

@[simp] theorem adjoint_generator (hn : 0 < n) :
    adjoint hn (generator A n) = -generator A n ^ (n - 1) := by
  simp [adjoint]

@[simp] theorem adjoint_of (hn : 0 < n) (a : A) :
    adjoint hn (AdjoinRoot.of (negacyclicModulus A n) a) =
      AdjoinRoot.of (negacyclicModulus A n) a := by
  simp [adjoint]

end Negacyclic

abbrev IntegralRing := Negacyclic ℤ 512
abbrev RationalRing := Negacyclic ℚ 512

theorem modulus_512_eq_cyclotomic (A : Type*) [CommRing A] :
    negacyclicModulus A 512 = cyclotomic 1024 A := by
  rw [show (1024 : ℕ) = 2 ^ (9 + 1) by decide,
    cyclotomic_prime_pow_eq_geom_sum Nat.prime_two]
  simp [negacyclicModulus, Finset.sum_range_succ, add_comm]

theorem modulus_512_irreducible_rat : Irreducible (negacyclicModulus ℚ 512) := by
  rw [modulus_512_eq_cyclotomic]
  exact cyclotomic.irreducible_rat (by decide)

instance : Fact (Irreducible (negacyclicModulus ℚ 512)) := ⟨modulus_512_irreducible_rat⟩

def rationalize : IntegralRing →+* RationalRing :=
  Negacyclic.changeCoeffs (Int.castRingHom ℚ) 512

theorem rationalize_injective : Function.Injective rationalize :=
  Negacyclic.changeCoeffs_injective _ Int.cast_injective (by decide)

instance : IsDomain IntegralRing :=
  Function.Injective.isDomain rationalize rationalize_injective

end

end LambeFormal
