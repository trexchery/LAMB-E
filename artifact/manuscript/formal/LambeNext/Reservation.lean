import LambeProbability.Sampling

/-! Exact replacement of the private good dummy at a sampled reservation.
The prefix tape is independent of the good dummy. A continuation can
stop before reveal or can adapt to the released key. The calculation
keeps the mass of a failed reservation in the experiment. -/

namespace LambeNext

open Finset

variable {Proposal Key Tape : Type} [Fintype Proposal] [Fintype Key]
  [Fintype Tape] [DecidableEq Key]

def goodKey (good : Proposal → Bool) (key : Proposal → Key) (a : Proposal) : Option Key :=
  if good a then some (key a) else none

def goodWeight (w : Proposal → ℚ) (good : Proposal → Bool) : ℚ :=
  ∑ a, if good a then w a else 0

def parentKeyMass (w : Proposal → ℚ) (good : Proposal → Bool) (key : Proposal → Key)
    (k : Key) : ℚ :=
  LambeProbability.proposalKeyMass w (goodKey good key) k / goodWeight w good

private theorem keyMass_group (w : Proposal → ℚ) (good : Proposal → Bool)
    (key : Proposal → Key) (view : Key → ℚ) :
    (∑ k, LambeProbability.proposalKeyMass w (goodKey good key) k * view k) =
      ∑ a, if good a then w a * view (key a) else 0 := by
  classical
  unfold LambeProbability.proposalKeyMass
  simp_rw [sum_mul]
  rw [sum_comm]
  apply sum_congr rfl
  intro a _
  cases h : good a <;> simp [goodKey, h, ite_mul]

theorem parentKeyMass_normalized (w : Proposal → ℚ) (good : Proposal → Bool)
    (key : Proposal → Key) (hgood : goodWeight w good ≠ 0) :
    ∑ k, parentKeyMass w good key k = 1 := by
  unfold parentKeyMass
  rw [← sum_div, LambeProbability.proposalKeyMass_sum]
  have h (a : Proposal) : (goodKey good key a).isSome = good a := by
    cases ha : good a <;> simp [goodKey, ha]
  simp_rw [h]
  exact div_self hgood

/-- The ideal grant replaces the good dummy's key with an independent
draw from the parent law. The prefix tape decides whether a key is made
available. The evaluator represents any subsequent experiment using that
tape and the released key, including a decision to abort after seeing it. -/
theorem reservation_key_replacement (w : Proposal → ℚ) (good : Proposal → Bool)
    (key : Proposal → Key) (hgood : goodWeight w good ≠ 0)
    (tapeWeight : Tape → ℚ) (reveal : Tape → Bool)
    (observe : Tape → Option Key → ℚ) (bad : Proposal → ℚ) :
    (∑ a, w a * (if good a then
        ∑ t, tapeWeight t * observe t (if reveal t then some (key a) else none)
        else bad a)) =
      (∑ a, w a * (if good a then
        ∑ t, tapeWeight t *
          ∑ k, parentKeyMass w good key k * observe t (if reveal t then some k else none)
        else bad a)) := by
  let view (t : Tape) (k : Key) := observe t (if reveal t then some k else none)
  let realGood (k : Key) := ∑ t, tapeWeight t * view t k
  let idealGood := ∑ t, tapeWeight t * ∑ k, parentKeyMass w good key k * view t k
  let failMass := ∑ a, if good a then 0 else w a * bad a
  change (∑ a, w a * (if good a then realGood (key a) else bad a)) =
    ∑ a, w a * (if good a then idealGood else bad a)
  have split_view (success : Proposal → ℚ) :
      (∑ a, w a * (if good a then success a else bad a)) =
        failMass + ∑ a, if good a then w a * success a else 0 := by
    unfold failMass
    rw [← sum_add_distrib]
    apply sum_congr rfl
    intro a _
    cases good a <;> simp
  rw [split_view, split_view]
  apply congrArg (fun x : ℚ => failMass + x)
  calc
    _ = ∑ k, LambeProbability.proposalKeyMass w (goodKey good key) k * realGood k :=
      (keyMass_group w good key realGood).symm
    _ = ∑ k, goodWeight w good * (parentKeyMass w good key k * realGood k) := by
      apply sum_congr rfl
      intro k _
      unfold parentKeyMass
      field_simp
    _ = goodWeight w good * idealGood := by
      rw [← mul_sum]
      congr 1
      unfold realGood idealGood
      simp_rw [mul_sum]
      rw [sum_comm]
      apply sum_congr rfl
      intro t _
      apply sum_congr rfl
      intro k _
      ring
    _ = _ := by
      unfold goodWeight
      rw [sum_mul]
      apply sum_congr rfl
      intro a _
      cases good a <;> simp

end LambeNext
