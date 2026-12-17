import LambeTent
import Mathlib.Data.Fintype.BigOperators
import Mathlib.Data.Nat.Prime.Basic
import Mathlib.Tactic.FieldSimp

/-!
The honest recovery experiment of Appendix K at the fresh-attempt interface.
An attempt has two failure transitions and a live delivery branch. Its
delivery mass at key k is u * μ k. This is the interface obtained when a
fresh independent blinder tape permits entry and the recovery procedure
returns the canonical key of every good proposal. The recurrences below
make both counters and the total-start cap explicit.
-/

open Finset

namespace LambeProbability

/-- The scalar recovery decision after the public gcd `G` of the keeps.
The optional cofactor test is used only for a nontrivial cofactor. If the
factor list has left any larger prime unresolved, a private gcd settles the
decision. A public gcd of zero also goes to that fallback. -/
def recoveryCoprime (a b G : ℕ) (cofactor : Option ℕ) : Prop :=
  ¬ (∃ p, Nat.Prime p ∧ 2 < p ∧ p < 65536 ∧ p ∣ G ∧ p ∣ a ∧ p ∣ b) ∧
    (∀ L ∈ cofactor, 1 < L → ¬ (L ∣ a ∧ L ∣ b)) ∧
    ((G ≠ 0 ∧ ∀ p, Nat.Prime p → p ∣ G → p = 2 ∨ p < 65536) ∨ Nat.Coprime a b)

/-- The scalar recovery decision agrees with exact coprimality. Each scalar
opening is an integer combination of the two norms. Consequently their gcd
divides the public gcd; the premise records this invariant. -/
theorem recoveryCoprime_iff (a b G : ℕ) (cofactor : Option ℕ)
    (hodd : ¬ 2 ∣ a) (hG : a.gcd b ∣ G) :
    recoveryCoprime a b G cofactor ↔ Nat.Coprime a b := by
  constructor
  · rintro ⟨htrial, _, ⟨_, hcomplete⟩ | hcoprime⟩
    · by_contra h
      have hne : Nat.gcd a b ≠ 1 := h
      obtain ⟨p, hp, hpd⟩ := Nat.exists_prime_and_dvd hne
      have ha := hpd.trans (Nat.gcd_dvd_left a b)
      have hb := hpd.trans (Nat.gcd_dvd_right a b)
      have hpg := hpd.trans hG
      have h2 : p ≠ 2 := fun he => hodd (he ▸ ha)
      exact htrial ⟨p, hp, by have := hp.two_le; omega,
        (hcomplete p hp hpg).resolve_left h2, hpg, ha, hb⟩
    · exact hcoprime
  · intro hc
    have hdiv {d : ℕ} (h : 1 < d) (ha : d ∣ a) (hb : d ∣ b) : False := by
      have hd := Nat.dvd_gcd ha hb
      rw [show Nat.gcd a b = 1 from hc] at hd
      have h1 := Nat.dvd_one.mp hd
      omega
    refine ⟨?_, ?_, Or.inr hc⟩
    · rintro ⟨p, _, hp, _, _, ha, hb⟩
      exact hdiv (by omega) ha hb
    · rintro L _ hL ⟨ha, hb⟩
      exact hdiv hL ha hb

/-- Unconditional delivery probability with the specified remaining budgets. -/
def recoveryDelivery (e b u : ℚ) : ℕ → ℕ → ℕ → ℚ
  | fuel + 1, early + 1, late + 1 =>
    u + (e * recoveryDelivery e b u fuel early (late + 1) +
      b * recoveryDelivery e b u fuel (early + 1) late)
  | _, _, _ => 0

/-- Unconditional mass assigned to a specified key. -/
def recoveryKeyMass {K : Type*} (μ : K → ℚ) (e b u : ℚ) :
    ℕ → ℕ → ℕ → K → ℚ
  | fuel + 1, early + 1, late + 1, k =>
    u * μ k + (e * recoveryKeyMass μ e b u fuel early (late + 1) k +
      b * recoveryKeyMass μ e b u fuel (early + 1) late k)
  | _, _, _, _ => 0

private theorem recovery_comparison {K : Type} (μ : K → ℚ) (e b u : ℚ)
    (he : 0 ≤ e) (hb : 0 ≤ b) (hu : 0 ≤ u) (hs : u + (e + b) ≤ 1)
    (fuel early late : ℕ) :
    LambeTent.Recovery μ (recoveryKeyMass μ e b u fuel early late)
      (recoveryDelivery e b u fuel early late) := by
  induction fuel generalizing early late with
  | zero =>
    exact LambeTent.Recovery.dead
  | succ fuel ih =>
    cases early with
    | zero => exact LambeTent.Recovery.dead
    | succ early =>
      cases late with
      | zero => exact LambeTent.Recovery.dead
      | succ late =>
        let p : Bool → ℚ := fun isLate => if isLate then b else e
        let r : Bool → K → ℚ := fun isLate => if isLate then
          recoveryKeyMass μ e b u fuel (early + 1) late
          else recoveryKeyMass μ e b u fuel early (late + 1)
        let t : Bool → ℚ := fun isLate => if isLate then
          recoveryDelivery e b u fuel (early + 1) late
          else recoveryDelivery e b u fuel early (late + 1)
        have hp : ∀ i, 0 ≤ p i := by
          intro i
          cases i <;> simp [p, he, hb]
        have hsum : u + ∑ i, p i ≤ 1 := by
          simpa [Fintype.sum_bool, p, add_comm e b] using hs
        have hchild : ∀ i, LambeTent.Recovery μ (r i) (t i) := by
          intro i
          cases i
          · exact ih early (late + 1)
          · exact ih (early + 1) late
        simpa [recoveryKeyMass, recoveryDelivery, Fintype.sum_bool, p, r, t,
          add_comm] using LambeTent.Recovery.live p u r t hp hu hsum hchild

/-- Recovery preserves the parent mass at every key up to the same
    unconditional delivery factor. This includes zero-delivery cases. -/
theorem recovery_mass_factor {K : Type} (μ : K → ℚ) (e b u : ℚ)
    (he : 0 ≤ e) (hb : 0 ≤ b) (hu : 0 ≤ u) (hs : u + (e + b) ≤ 1)
    (fuel early late : ℕ) (k : K) :
    recoveryKeyMass μ e b u fuel early late k =
      recoveryDelivery e b u fuel early late * μ k :=
  (LambeTent.recovery_factor (recovery_comparison μ e b u he hb hu hs fuel early late)).2.2 k

/-- Positive probability on one fresh successful attempt implies positive
    delivery probability for either capped experiment. -/
theorem recovery_delivery_pos {K : Type} (μ : K → ℚ) (e b u : ℚ)
    (he : 0 ≤ e) (hb : 0 ≤ b) (hu : 0 < u) (hs : u + (e + b) ≤ 1)
    (fuel early late : ℕ) : 0 < recoveryDelivery e b u (fuel + 1) (early + 1) (late + 1) := by
  have hEarly := (LambeTent.recovery_factor
    (recovery_comparison μ e b u he hb hu.le hs fuel early (late + 1))).1
  have hLate := (LambeTent.recovery_factor
    (recovery_comparison μ e b u he hb hu.le hs fuel (early + 1) late)).1
  rw [recoveryDelivery]
  exact add_pos_of_pos_of_nonneg hu
    (add_nonneg (mul_nonneg he hEarly) (mul_nonneg hb hLate))

/-- Appendix K's exact conditional key law for any positive initial caps.
    Use fuel 80, early 64, late 16 for the separate-counter convention
    and fuel 64, early 64, late 16 for the total-start convention. -/
theorem recovery_key_law {K : Type} [Fintype K] (μ : K → ℚ) (e b u : ℚ)
    (norm : ∑ k, μ k = 1)
    (he : 0 ≤ e) (hb : 0 ≤ b) (hu : 0 < u) (hs : u + (e + b) ≤ 1)
    (fuel early late : ℕ) :
    (∑ k, recoveryKeyMass μ e b u (fuel + 1) (early + 1) (late + 1) k) =
      recoveryDelivery e b u (fuel + 1) (early + 1) (late + 1) ∧
    ∀ k, recoveryKeyMass μ e b u (fuel + 1) (early + 1) (late + 1) k /
      (∑ j, recoveryKeyMass μ e b u (fuel + 1) (early + 1) (late + 1) j) = μ k := by
  exact LambeTent.recovery_exact
    (recovery_comparison μ e b u he hb hu.le hs (fuel + 1) (early + 1) (late + 1))
    norm (recovery_delivery_pos μ e b u he hb hu hs fuel early late)

/-- Weight pushed forward to a key by a deterministic partial completion.
The partial map is defined exactly on proposals satisfying all predicates. -/
def proposalKeyMass {A K : Type} [Fintype A] [DecidableEq K]
    (w : A → ℚ) (complete : A → Option K) (k : K) : ℚ :=
  ∑ a, if complete a = some k then w a else 0

/-- The sum over keys is the weight of all the good proposals. -/
theorem proposalKeyMass_sum {A K : Type} [Fintype A] [Fintype K] [DecidableEq K]
    (w : A → ℚ) (complete : A → Option K) :
    (∑ k, proposalKeyMass w complete k) = ∑ a, if (complete a).isSome then w a else 0 := by
  unfold proposalKeyMass
  rw [sum_comm]
  apply sum_congr rfl
  intro a _
  cases complete a <;> simp

/-- An independent blinder gate multiplies every successful key mass by
the same amount. The fresh delivery branch can therefore use the parent
conditional law, with success rate `c * total`. -/
theorem fresh_key_factor {A K : Type} [Fintype A] [DecidableEq K]
    (w : A → ℚ) (complete : A → Option K) (c total : ℚ)
    (htotal : total ≠ 0) (k : K) :
    c * proposalKeyMass w complete k =
      (c * total) * (proposalKeyMass w complete k / total) := by
  field_simp

/-- Support equivalence for discard is a consequence of the existing
    two-sided likelihood bounds, including at keys of zero parent mass. -/
theorem discard_support_of_likelihood {K : Type} [Fintype K] (μ p : K → ℚ) (a b : ℚ)
    (hμ : ∀ k, 0 ≤ μ k) (norm : ∑ k, μ k = 1) (ha : 0 < a) (hb : 0 < b)
    (lo : ∀ k, a * b ≤ p k) (hi : ∀ k, a * p k ≤ b) (k : K) :
    0 < μ k * p k / (∑ j, μ j * p j) ↔ 0 < μ k := by
  have hz := (LambeTent.discard_bounds μ p a b hμ norm ha hb lo hi).1
  have hp := lt_of_lt_of_le (mul_pos ha hb) (lo k)
  rw [div_pos_iff_of_pos_right hz, mul_pos_iff_of_pos_right hp]

end LambeProbability
