import LambeTent
import Mathlib.Analysis.Real.Sqrt
import Mathlib.Data.Int.Interval

namespace LambeProbability

open Finset

/-- Exact common support size for two length-`T` uniform integer masks
whose starting points differ by the lift displacement `j`. -/
theorem shifted_interval_overlap (j T : ℤ) :
    ((Ico 0 T) ∩ (Ico j (j + T))).card = (T - |j|).toNat := by
  rw [Ico_inter_Ico, Int.card_Ico]
  by_cases hj : 0 ≤ j
  · rw [max_eq_right hj, min_eq_left (by omega), abs_of_nonneg hj]
  · rw [max_eq_left (by omega), min_eq_right (by omega), abs_of_nonpos (by omega)]
    congr 1
    omega

/-- A shared scheduler and update rule for two finite adaptive experiments.
The state can contain all session states, a public transcript, and a
buffered disclosure. A command can be in any session. The scheduler
returns `none` on a stop. A draw is the entire result generated for a
command. Deterministic later commands can release parts of that result. -/
structure StoppedModel (State Command Draw : Type*) where
  schedule : State → Option Command
  advance : State → Command → Draw → State
  draw : State → Command → Draw → ℚ
  reference : State → Command → Draw → ℚ

namespace StoppedModel

variable {State Command : Type*} {Draw : Type} [Fintype Draw]

private def eventMass (W : State → Bool) (s : State) : ℚ := if W s then 1 else 0

/-- Probability of an event on the stopped state, with a finite command cap. -/
def run (M : StoppedModel State Command Draw) (kernel : State → Command → Draw → ℚ)
    (W : State → Bool) : ℕ → State → ℚ
  | 0, s => eventMass W s
  | fuel + 1, s =>
    match M.schedule s with
    | none => eventMass W s
    | some c => ∑ i, kernel s c i * M.run kernel W fuel (M.advance s c i)

/-- Reference expectation of the sum of conditional errors paid at reached
commands. An explicit stop and a capped state both contribute zero. -/
def charge (M : StoppedModel State Command Draw) : ℕ → State → ℚ
  | 0, _ => 0
  | fuel + 1, s =>
    match M.schedule s with
    | none => 0
    | some c => LambeTent.localTV (M.draw s c) (M.reference s c) +
        ∑ i, M.reference s c i * M.charge fuel (M.advance s c i)

private theorem comparison (M : StoppedModel State Command Draw)
    (hp : ∀ s c i, 0 ≤ M.draw s c i) (hq : ∀ s c i, 0 ≤ M.reference s c i)
    (mp : ∀ s c, ∑ i, M.draw s c i = 1) (mq : ∀ s c, ∑ i, M.reference s c i = 1)
    (W : State → Bool) (fuel : ℕ) (s : State) :
    LambeTent.Comparison (M.run M.draw W fuel s) (M.run M.reference W fuel s)
      (M.charge fuel s) := by
  have hStop (t : State) : LambeTent.Comparison (eventMass W t) (eventMass W t) 0 := by
    apply LambeTent.Comparison.stop <;> unfold eventMass <;> split <;> norm_num
  induction fuel generalizing s with
  | zero => exact hStop s
  | succ fuel ih =>
    cases hs : M.schedule s with
    | none => simpa [run, charge, hs] using hStop s
    | some c =>
      simpa [run, charge, hs] using
        LambeTent.Comparison.branch (M.draw s c) (M.reference s c) _ _ _
          (hp s c) (hq s c) (mp s c) (mq s c) (fun i => ih (M.advance s c i))

/-- Stopping lemma for a shared, adaptive scheduler and an arbitrary final
event. Both experiments can react to the disclosures already made. -/
theorem run_distance (M : StoppedModel State Command Draw)
    (hp : ∀ s c i, 0 ≤ M.draw s c i) (hq : ∀ s c i, 0 ≤ M.reference s c i)
    (mp : ∀ s c, ∑ i, M.draw s c i = 1) (mq : ∀ s c, ∑ i, M.reference s c i = 1)
    (W : State → Bool) (fuel : ℕ) (s : State) :
    |M.run M.draw W fuel s - M.run M.reference W fuel s| ≤ M.charge fuel s :=
  (LambeTent.stopped_loss (M.comparison hp hq mp mq W fuel s)).2.2

end StoppedModel

namespace AppendixAB

/-- The algebraic exposure envelope for Appendix AB, given its bound on
the expected number of entries. -/
theorem entry_envelope {x h m : ℝ}
    (hx0 : 0 ≤ x) (hx1 : x ≤ 1) (hh0 : 0 ≤ h) (hh1 : h ≤ 1)
    (hm : m ≤ 64 + 16 * (1 - h * x)) :
    m * Real.sqrt x ≤ 80 - 16 * h := by
  have hs0 : 0 ≤ Real.sqrt x := Real.sqrt_nonneg x
  have hs1 : Real.sqrt x ≤ 1 :=
    Real.sqrt_le_iff.mpr ⟨by norm_num, by simpa using hx1⟩
  have hs_sq : (Real.sqrt x) ^ 2 = x := Real.sq_sqrt hx0
  have hfactor :
      (80 - 16 * h * x) * Real.sqrt x - (80 - 16 * h) =
        -(1 - Real.sqrt x) * (80 - 16 * h *
          (1 + Real.sqrt x + (Real.sqrt x)^2)) := by
    calc
      _ = (80 - 16 * h * (Real.sqrt x)^2) * Real.sqrt x - (80 - 16 * h) := by
        rw [hs_sq]
      _ = _ := by ring
  have hsum : 1 + Real.sqrt x + (Real.sqrt x)^2 ≤ 3 := by
    rw [hs_sq]
    linarith
  have hprod : h * (1 + Real.sqrt x + (Real.sqrt x)^2) ≤ 3 := by
    calc
      _ ≤ h * 3 := mul_le_mul_of_nonneg_left hsum hh0
      _ ≤ 3 := by linarith
  have hnonneg : 0 ≤ (1 - Real.sqrt x) *
      (80 - 16 * h * (1 + Real.sqrt x + (Real.sqrt x)^2)) :=
    mul_nonneg (by linarith) (by linarith)
  have hmain : (80 - 16 * h * x) * Real.sqrt x ≤ 80 - 16 * h := by
    linarith only [hfactor, hnonneg]
  calc
    m * Real.sqrt x ≤ (64 + 16 * (1 - h * x)) * Real.sqrt x :=
      mul_le_mul_of_nonneg_right hm hs0
    _ = (80 - 16 * h * x) * Real.sqrt x := by ring
    _ ≤ 80 - 16 * h := hmain

end AppendixAB
end LambeProbability
