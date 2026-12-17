import LambeFormal.CarryFusion
import LambeFormal.PrimeCertificate
import Mathlib.FieldTheory.Finite.Basic
import Mathlib.RingTheory.RootsOfUnity.PrimitiveRoots

/-! The 456-bit correction field and the actual twisted-transform roots. -/

namespace LambeFormal

set_option maxRecDepth 8192
set_option maxHeartbeats 150000
set_option exponentiation.threshold 1024
set_option Elab.async false

theorem correctionModulus_int : (correctionModulus : ℤ) = manuscriptPrime := by decide +kernel

attribute [local irreducible] correctionModulus

instance : NeZero correctionModulus := ⟨correctionModulus_pos.ne'⟩

private theorem cast_powMod (b e n : ℕ) :
    (Nat.powMod b e n : ZMod n) = (b : ZMod n) ^ e := by
  rw [Nat.powMod_def, ZMod.natCast_mod, Nat.cast_pow]

private theorem cast_sub_one (n : ℕ) (hn : 1 ≤ n) : ((n - 1 : ℕ) : ZMod n) = -1 := by
  rw [Nat.cast_sub hn, ZMod.natCast_self, Nat.cast_one, zero_sub]

theorem correction_proth_witness :
    (7 : ZMod correctionModulus) ^ (correctionCofactor * 2 ^ 227) = -1 := by
  have hw := (cast_powMod 7 (correctionCofactor * 2 ^ 227) correctionModulus).symm
  have h := congrArg (fun x : ℕ => (x : ZMod correctionModulus)) correction_proth_certificate
  simpa only [Nat.cast_ofNat] using (hw.trans h).trans
    (cast_sub_one correctionModulus correctionModulus_pos)

private theorem primitive_of_half_power {A : Type*} [CommRing A] (u : A) (j : ℕ)
    (hneg : (-1 : A) ≠ 1) (hhalf : u ^ (2 ^ j) = -1) :
    IsPrimitiveRoot u (2 ^ (j + 1)) := by
  have hfull : u ^ (2 ^ (j + 1)) = 1 := by rw [pow_succ (2 : ℕ) j, pow_mul, hhalf, neg_one_sq]
  obtain ⟨k, hk, ho⟩ := (Nat.dvd_prime_pow Nat.prime_two).mp
    (orderOf_dvd_of_pow_eq_one hfull)
  have hlt : j < k := by
    by_contra! hle
    have hd : orderOf u ∣ 2 ^ j := ho.symm ▸ pow_dvd_pow 2 hle
    exact hneg (hhalf.symm.trans (orderOf_dvd_iff_pow_eq_one.mp hd))
  exact IsPrimitiveRoot.iff_orderOf.mpr (ho.trans (congrArg ((2 : ℕ) ^ ·) (by omega)))

private theorem correction_factor_large {p : ℕ} (hp : p.Prime) (hd : p ∣ correctionModulus) :
    (2 : ℕ)^228 ≤ p := by
  have hp₂ : p ≠ 2 := by
    intro e
    exact (by decide +kernel : ¬(2 : ℕ) ∣ correctionModulus) (e ▸ hd)
  letI : Fact p.Prime := ⟨hp⟩
  letI : Fact (2 < p) := ⟨lt_of_le_of_ne hp.two_le (Ne.symm hp₂)⟩
  let u : ZMod p := (7 : ZMod p) ^ correctionCofactor
  have hhalf : u ^ (2 ^ 227) = -1 := by
    change ((7 : ZMod p) ^ correctionCofactor) ^ (2 ^ 227) = -1
    rw [← pow_mul]
    simpa only [map_pow, map_ofNat, map_neg, map_one] using
      congrArg (ZMod.castHom hd (ZMod p)) correction_proth_witness
  have hu : IsPrimitiveRoot u (2 ^ 228) :=
    primitive_of_half_power u 227 ZMod.neg_one_ne_one hhalf
  have hu₀ : u ≠ 0 := by
    intro e
    have hh := hu.pow_eq_one
    rw [e, zero_pow (by decide : (2 : ℕ)^228 ≠ 0)] at hh
    exact zero_ne_one hh
  have hlarge : (2 : ℕ)^228 ∣ p - 1 :=
    hu.dvd_of_pow_eq_one _ (ZMod.pow_card_sub_one_eq_one hu₀)
  exact (Nat.le_of_dvd (by have := hp.two_le; omega) hlarge).trans (Nat.sub_le _ _)

private theorem prime_of_factor_bound (n L : ℕ) (hpos : 0 < n) (h₁ : n ≠ 1) (hsmall : n < L ^ 2)
    (hfactor : ∀ {p : ℕ}, p.Prime → p ∣ n → L ≤ p) : n.Prime := by
  by_contra hn
  have hle := hfactor (Nat.minFac_prime h₁) (Nat.minFac_dvd n)
  exact (not_lt_of_ge ((Nat.pow_le_pow_left hle 2).trans (Nat.minFac_sq_le_self hpos hn))) hsmall

theorem correctionModulus_prime : correctionModulus.Prime :=
  prime_of_factor_bound correctionModulus (2 ^ 228) correctionModulus_pos (by decide +kernel)
    (by decide +kernel) correction_factor_large

instance : Fact correctionModulus.Prime := ⟨correctionModulus_prime⟩

abbrev CorrectionField := ZMod correctionModulus

noncomputable def correctionRoot (s : ℕ) : CorrectionField :=
  ((7 : CorrectionField) ^ correctionCofactor) ^ (2 ^ (227 - s))

theorem correctionRoot_primitive (s : ℕ) (hs : s ≤ 227) :
    IsPrimitiveRoot (correctionRoot s) (2 ^ (s + 1)) := by
  letI : Fact (2 < correctionModulus) := ⟨by decide +kernel⟩
  have hfull : IsPrimitiveRoot ((7 : CorrectionField) ^ correctionCofactor) (2 ^ 228) := by
    apply primitive_of_half_power _ 227 ZMod.neg_one_ne_one
    rw [← pow_mul]
    exact correction_proth_witness
  unfold correctionRoot
  apply hfull.pow (by decide : 0 < (2 : ℕ)^228)
  rw [← pow_add, show 227 - s + (s + 1) = 228 by omega]

theorem correctionRoot_pow (s : ℕ) (hs : s ≤ 227) :
    correctionRoot s ^ (2 ^ s) = -1 :=
  ((correctionRoot_primitive s hs).pow (by positivity) (pow_succ 2 s)).eq_neg_one_of_two_right

def signedRepresentative (v : CorrectionField) : ℤ :=
  centeredMod manuscriptPrime v.val

theorem signedRepresentative_cast (v : ℤ) :
    signedRepresentative (v : CorrectionField) = centeredMod manuscriptPrime v := by
  unfold signedRepresentative centeredMod
  rw [ZMod.val_intCast, correctionModulus_int, Int.emod_emod]

theorem signedRepresentative_cast_of_abs_lt {v : ℤ} (hv : |v| < (2 : ℤ)^400) :
    signedRepresentative (v : CorrectionField) = v := by
  rw [signedRepresentative_cast]
  have h : (2 : ℤ)^400 ≤ (manuscriptPrime - 1) / 2 := by decide
  exact centeredMod_eq_of_mem _ _ (by decide) manuscriptPrime_odd
    ((neg_le_neg h).trans (abs_lt.mp hv).1.le) ((abs_lt.mp hv).2.le.trans h)

end LambeFormal
