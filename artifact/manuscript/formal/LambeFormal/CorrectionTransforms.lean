import LambeFormal.CorrectionField
import LambeFormal.Negacyclic
import Mathlib.LinearAlgebra.Lagrange
import Mathlib.Algebra.Ring.GeomSum

/-! The two public transforms used to multiply limb polynomials in §6. -/

open Polynomial

namespace LambeFormal

noncomputable section

namespace CorrectionTransform

variable {m : ℕ}

abbrev RingAt (m : ℕ) := Negacyclic CorrectionField m

def oddNode (ρ : CorrectionField) (i : Fin m) : CorrectionField := ρ * (ρ ^ 2) ^ (i : ℕ)

theorem oddNode_pow {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (i : Fin m) : oddNode ρ i ^ m = -1 := by
  have h : (ρ ^ 2) ^ m = 1 := by rw [← pow_mul, mul_comm 2 m, hfull.pow_eq_one]
  rw [oddNode, mul_pow, hhalf, pow_right_comm _ (i : ℕ) m, h, one_pow, mul_one]

def twistedEval {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (i : Fin m) : RingAt m →+* CorrectionField :=
  Negacyclic.evaluate (RingHom.id _) (oddNode ρ i) (oddNode_pow hhalf hfull i)

theorem twistedEval_coeff_sum {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (hm : 0 < m) (a : RingAt m) (i : Fin m) :
    twistedEval hhalf hfull i a =
      ∑ j : Fin m, Negacyclic.coefficients hm a j * oddNode ρ i ^ (j : ℕ) := by
  simp only [Negacyclic.coefficients_apply, twistedEval]
  rw [← Negacyclic.mk_representative hm a, Negacyclic.evaluate_mk]
  simp only [Negacyclic.mk_representative]
  rw [eval₂_eq_sum, ← Polynomial.sum_fin _ _ (Negacyclic.representative_degree_lt hm a)] <;>
    simp only [RingHom.id_apply, zero_mul, implies_true]

private theorem oddNode_sum {ρ : CorrectionField} (hfull : IsPrimitiveRoot ρ (m * 2))
    (hm : 0 < m) {d : ℕ} (hd : 0 < d) (hsmall : d < m) :
    ∑ i : Fin m, oddNode ρ i ^ d = 0 := by
  have hbase : IsPrimitiveRoot (ρ ^ 2) m := hfull.pow (by omega) (mul_comm m 2)
  let t := (ρ ^ 2) ^ d
  have ht : t ≠ 1 := hbase.pow_ne_one_of_pos_of_lt hd.ne' hsmall
  have htₘ : t ^ m = 1 := by dsimp [t]; rw [pow_right_comm _ d m, hbase.pow_eq_one, one_pow]
  have hsum : (∑ i ∈ Finset.range m, t ^ i) = 0 := by
    have h := geom_sum_mul t m
    rw [htₘ, sub_self] at h
    exact (mul_eq_zero.mp h).resolve_right (sub_ne_zero.mpr ht)
  change (∑ i : Fin m, (ρ * (ρ ^ 2) ^ (i : ℕ)) ^ d) = 0
  rw [← Finset.sum_range (fun i => (ρ * (ρ ^ 2) ^ i) ^ d)]
  calc
    _ = ρ ^ d * ∑ i ∈ Finset.range m, t ^ i := by
      rw [Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro i _
      dsimp only [t]
      rw [mul_pow, pow_right_comm _ i d]
    _ = 0 := by rw [hsum, mul_zero]

theorem oddNode_ne_zero {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (hm : 0 < m) (i : Fin m) : oddNode ρ i ≠ 0 := by
  intro h
  have hv := oddNode_pow hhalf hfull i
  rw [h, zero_pow hm.ne'] at hv
  exact neg_ne_zero.mpr one_ne_zero hv.symm

private theorem oddNode_cross {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (hm : 0 < m) (j k : Fin m) :
    (∑ i : Fin m, oddNode ρ i ^ (j : ℕ) * (oddNode ρ i ^ (k : ℕ))⁻¹) =
      if j = k then (m : CorrectionField) else 0 := by
  have hn (i : Fin m) := oddNode_ne_zero hhalf hfull hm i
  by_cases hjk : j = k
  · subst k
    have hh (i : Fin m) : oddNode ρ i ^ (j : ℕ) * (oddNode ρ i ^ (j : ℕ))⁻¹ = 1 :=
      mul_inv_cancel₀ (pow_ne_zero _ (hn i))
    simp [hh]
  · rw [ite_eq_right hjk]
    rcases lt_or_gt_of_ne hjk with h | h
    · have hle : (j : ℕ) ≤ (k : ℕ) := h.le
      let d := m - ((k : ℕ) - (j : ℕ))
      have hd : 0 < d := by dsimp [d]; have := k.isLt; omega
      have hdm : d < m := by dsimp [d]; change (j : ℕ) < (k : ℕ) at h; omega
      calc
        _ = ∑ i : Fin m, -oddNode ρ i ^ d := by
          apply Finset.sum_congr rfl
          intro i _
          rw [show d = (m + (j : ℕ)) - (k : ℕ) by dsimp [d]; have := k.isLt; omega,
            pow_sub₀ _ (hn i) (by have := k.isLt; omega), pow_add, oddNode_pow hhalf hfull,
            neg_one_mul, neg_mul]
          simp
        _ = 0 := by rw [Finset.sum_neg_distrib, oddNode_sum hfull hm hd hdm, neg_zero]
    · have hle : (k : ℕ) ≤ (j : ℕ) := h.le
      calc
        _ = ∑ i : Fin m, oddNode ρ i ^ ((j : ℕ) - (k : ℕ)) := by
          apply Finset.sum_congr rfl
          intro i _
          rw [pow_sub₀ _ (hn i) hle]
        _ = 0 := by
          apply oddNode_sum hfull hm
          · exact Nat.sub_pos_of_lt h
          · exact (Nat.sub_le _ _).trans_lt j.isLt

/-- The normalized inverse twisted transform, in the coefficient basis. -/
def inverseTwisted (ρ : CorrectionField) (hm : 0 < m) (v : Fin m → CorrectionField) : RingAt m :=
  (Negacyclic.coefficients hm).symm fun k => (m : CorrectionField)⁻¹ *
    ∑ i : Fin m, v i * (oddNode ρ i ^ (k : ℕ))⁻¹

theorem inverseTwisted_eval {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (hm : 0 < m) (hmP : m < correctionModulus)
    (a : RingAt m) : inverseTwisted ρ hm (fun i => twistedEval hhalf hfull i a) = a := by
  have hn : (m : CorrectionField) ≠ 0 := by
    intro h
    have hv := congrArg ZMod.val h
    rw [ZMod.val_natCast_of_lt hmP, ZMod.val_zero] at hv
    omega
  apply (Negacyclic.coefficients hm).injective
  funext k
  simp only [inverseTwisted, LinearEquiv.apply_symm_apply]
  simp_rw [twistedEval_coeff_sum hhalf hfull hm, Finset.sum_mul, mul_assoc]
  rw [Finset.sum_comm]
  simp_rw [← Finset.mul_sum, oddNode_cross hhalf hfull hm, mul_ite, mul_zero]
  simp [← mul_assoc]
  rw [mul_right_comm, inv_mul_cancel₀ hn, one_mul]

def ringProduct {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (hm : 0 < m) (a b : RingAt m) : RingAt m :=
  inverseTwisted ρ hm fun i => twistedEval hhalf hfull i a * twistedEval hhalf hfull i b

theorem ringProduct_eq_mul {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (hm : 0 < m) (hmP : m < correctionModulus)
    (a b : RingAt m) : ringProduct hhalf hfull hm a b = a * b := by
  simp only [ringProduct, ← map_mul]
  exact inverseTwisted_eval hhalf hfull hm hmP _

def digitNode {K : ℕ} (e : Fin K) : CorrectionField := (e : ℕ)

theorem digitNode_injective {K : ℕ} (hK : K ≤ correctionModulus) :
    Function.Injective (digitNode (K := K)) := by
  intro e f h
  apply Fin.ext
  have hv := congrArg ZMod.val h
  simpa only [digitNode, ZMod.val_natCast_of_lt (e.isLt.trans_le hK),
    ZMod.val_natCast_of_lt (f.isLt.trans_le hK)] using hv

/-- Evaluation, pointwise products, inverse twisting, and limb interpolation on
the grid of `K` consecutive public points. -/
def limbProduct {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (hm : 0 < m) (K : ℕ)
    (A B : (RingAt m)[X]) : (RingAt m)[X] :=
  let ofField := AdjoinRoot.of (negacyclicModulus CorrectionField m)
  ∑ e : Fin K, C (ringProduct hhalf hfull hm (A.eval (ofField (digitNode e)))
      (B.eval (ofField (digitNode e)))) * (Lagrange.basis Finset.univ digitNode e).map ofField

theorem limbProduct_eq_mul {ρ : CorrectionField} (hhalf : ρ ^ m = -1)
    (hfull : IsPrimitiveRoot ρ (m * 2)) (hm : 0 < m) (hmP : m < correctionModulus)
    {K : ℕ} (hK : K ≤ correctionModulus) (A B : (RingAt m)[X])
    (hd : (A * B).degree < K) : limbProduct hhalf hfull hm K A B = A * B := by
  have he (i : Fin m) : (limbProduct hhalf hfull hm K A B).map
      (twistedEval hhalf hfull i) = (A * B).map (twistedEval hhalf hfull i) := by
    let E := twistedEval hhalf hfull i
    let ofField := AdjoinRoot.of (negacyclicModulus CorrectionField m)
    have hcomp : E.comp ofField = RingHom.id _ :=
      RingHom.ext fun z => Negacyclic.evaluate_of _ _ (oddNode_pow hhalf hfull i) z
    have hmap (p : CorrectionField[X]) : (p.map ofField).map E = p := by
      rw [Polynomial.map_map, hcomp, Polynomial.map_id]
    have hinj : Set.InjOn (@digitNode K) (Finset.univ : Finset (Fin K)) :=
      (digitNode_injective hK).injOn
    change (limbProduct hhalf hfull hm K A B).map E = (A * B).map E
    have hsum : (limbProduct hhalf hfull hm K A B).map E =
        ∑ e : Fin K, C (E ((A * B).eval (ofField (digitNode e)))) *
          Lagrange.basis Finset.univ digitNode e := by
      rw [limbProduct, Polynomial.map_sum]
      apply Finset.sum_congr rfl
      intro e _
      simp only [Polynomial.map_mul, Polynomial.map_C, ringProduct_eq_mul hhalf hfull hm hmP,
        Polynomial.eval_mul]
      have hb : ((Lagrange.basis Finset.univ digitNode e).map
        (AdjoinRoot.of (negacyclicModulus CorrectionField m))).map E =
          Lagrange.basis Finset.univ digitNode e := hmap _
      rw [hb]
    rw [hsum]
    rw [← Lagrange.interpolate_apply]
    symm
    apply Lagrange.eq_interpolate_of_eval_eq _ hinj
    · simpa only [Finset.card_univ, Fintype.card_fin] using
        (Polynomial.degree_map_le.trans_lt hd : ((A * B).map E).degree < K)
    · intro e _
      have hh : E (ofField (digitNode e)) = digitNode e := by
        exact DFunLike.congr_fun hcomp (digitNode e)
      conv_lhs => rw [← hh, Polynomial.eval_map_apply]
  have hcompare (a b : RingAt m) (h : ∀ i, twistedEval hhalf hfull i a = twistedEval hhalf hfull i b) :
      a = b := by
    exact (inverseTwisted_eval hhalf hfull hm hmP a).symm.trans
      ((congrArg (inverseTwisted ρ hm) (funext h)).trans (inverseTwisted_eval hhalf hfull hm hmP b))
  apply AddMonoidAlgebra.ext
  apply Finsupp.ext
  intro t
  apply hcompare
  intro i
  simpa only [Polynomial.coeff_map] using congrArg (fun p : CorrectionField[X] => p.coeff t) (he i)

theorem correctionRoot_length (s : ℕ) (hs : s ≤ 9) :
    IsPrimitiveRoot (correctionRoot s) ((2 : ℕ)^s * 2) := by
  rw [← pow_succ]
  exact correctionRoot_primitive s (hs.trans (by decide))

end CorrectionTransform

end

end LambeFormal
