import LambeFormal.CanonicalSolution

/-! Integral adjugates and the coprime-resultant premise of Section 2. -/

open Polynomial

namespace LambeFormal

noncomputable section

def ringRepresentative (a : IntegralRing) : ℤ[X] :=
  Negacyclic.representative (by decide) a

def resultant (a : IntegralRing) : ℤ :=
  (normTower 9 (ringRepresentative a) 9).coeff 0

theorem ninth_scalar (a : IntegralRing) :
    normTower 9 (ringRepresentative a) 9 = C (resultant a) := by
  let P := normTower 9 (ringRepresentative a) 9
  have hd : P.degree < (1 : ℕ) := normTower_succ_degree_lt (ringRepresentative a) 9 8
  have hnat : P.natDegree = 0 := by
    by_cases hp : P = 0
    · simp [hp]
    · exact Nat.lt_one_iff.mp ((natDegree_lt_iff_degree_lt hp).mpr hd)
  exact eq_C_of_natDegree_eq_zero hnat

def resultantComplement (a : IntegralRing) : IntegralRing :=
  ∏ j ∈ Finset.range 9,
    (normTower 9 (ringRepresentative a) j).eval₂ (AdjoinRoot.of (negacyclicModulus ℤ 512))
      (-(Negacyclic.generator ℤ 512 ^ (2 ^ j)))

theorem mul_resultantComplement (a : IntegralRing) :
    a * resultantComplement a = (resultant a : IntegralRing) := by
  have h := normTower_eval_mul_complement (AdjoinRoot.of (negacyclicModulus ℤ 512))
    (ringRepresentative a) 9 9 (by decide) (Negacyclic.generator_pow (A := ℤ) (n := 512))
  rw [ninth_scalar, eval₂_C] at h
  change _ = Polynomial.aeval (Negacyclic.generator ℤ 512) (ringRepresentative a) *
    resultantComplement a at h
  rw [AdjoinRoot.aeval_eq, ringRepresentative, Negacyclic.mk_representative] at h
  simpa using h.symm

theorem isCoprime_of_coprime_resultants {f g : IntegralRing}
    (h : IsCoprime (resultant f) (resultant g)) : IsCoprime f g := by
  obtain ⟨u, v, huv⟩ := h
  refine ⟨(u : IntegralRing) * resultantComplement f,
    (v : IntegralRing) * resultantComplement g, ?_⟩
  have hcast := congrArg (Int.castRingHom IntegralRing) huv
  simp only [map_add, map_mul, map_one, Int.coe_castRingHom, ← mul_resultantComplement] at hcast
  linear_combination hcast

theorem canonical_completion_of_coprime_resultants {f g : IntegralRing}
    (h : IsCoprime (resultant f) (resultant g)) (q : ℤ) :
    ∃! P : IntegralRing × IntegralRing,
      f * P.2 - g * P.1 = (q : IntegralRing) ∧ IsCanonical f g P.1 P.2 :=
  canonical_completion_existsUnique (isCoprime_of_coprime_resultants h) q

end

end LambeFormal
