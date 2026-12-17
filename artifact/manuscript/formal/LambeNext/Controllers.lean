import LambeTent
import Mathlib.Data.Fintype.BigOperators

/-! The §3 accounting for separate early-failure and grant limits.
An interrupted pre-grant attempt remains charged to the session. The
reservations share a single atomic enrolment budget. -/

namespace LambeNext.Controllers

open Finset

inductive Stage where
  | idle
  | beforeGrant
  | afterGrant
  | endedBeforeGrant
  | ended

def Stage.extraStart : Stage → ℕ
  | .beforeGrant | .endedBeforeGrant => 1
  | _ => 0

structure Session where
  stage : Stage := .idle
  starts : ℕ := 0
  earlyFailures : ℕ := 0
  grants : ℕ := 0

def Session.accounted (limit : ℕ) (s : Session) : Prop :=
  s.earlyFailures ≤ limit ∧ s.starts = s.earlyFailures + s.grants + s.stage.extraStart

inductive Command (limit : ℕ) : Session → Session → Prop where
  | start {s} (phase : s.stage = .idle) (capacity : s.earlyFailures < limit) :
      Command limit s {s with stage := .beforeGrant, starts := s.starts + 1}
  | earlyFailure {s} (phase : s.stage = .beforeGrant) (capacity : s.earlyFailures < limit) :
      Command limit s {s with stage := .idle, earlyFailures := s.earlyFailures + 1}
  | reserve {s} (phase : s.stage = .beforeGrant) :
      Command limit s {s with stage := .afterGrant, grants := s.grants + 1}
  | retry {s} (phase : s.stage = .afterGrant) :
      Command limit s {s with stage := .idle}
  | abortBefore {s} (phase : s.stage = .beforeGrant) :
      Command limit s {s with stage := .endedBeforeGrant}
  | endAfter {s} (phase : s.stage = .afterGrant) :
      Command limit s {s with stage := .ended}
  | endIdle {s} (phase : s.stage = .idle) :
      Command limit s {s with stage := .ended}

theorem Command.preserves_accounted {limit : ℕ} {s t : Session}
    (command : Command limit s t) (hs : s.accounted limit) : t.accounted limit := by
  cases command <;> simp_all [Session.accounted, Stage.extraStart] <;> omega

theorem Command.grants_mono {limit : ℕ} {s t : Session}
    (command : Command limit s t) : s.grants ≤ t.grants := by
  cases command <;> simp

def totalGrants {n : ℕ} (s : Fin n → Session) : ℕ := ∑ i, (s i).grants

def totalStarts {n : ℕ} (s : Fin n → Session) : ℕ := ∑ i, (s i).starts

/-- An update commits only if its new grant total fits the enrolment cap.
All session names share this guard, including sessions whose current
command will abort or disclose only part of a vector. -/
inductive EnrolmentStep {n : ℕ} (earlyLimit grantLimit : ℕ) :
    (Fin n → Session) → (Fin n → Session) → Prop where
  | update {s} (i : Fin n) (t : Session)
      (command : Command earlyLimit (s i) t)
      (capacity : totalGrants (Function.update s i t) ≤ grantLimit) :
      EnrolmentStep earlyLimit grantLimit s (Function.update s i t)

theorem EnrolmentStep.grants_mono {n earlyLimit grantLimit : ℕ} {s t : Fin n → Session}
    (step : EnrolmentStep earlyLimit grantLimit s t) : totalGrants s ≤ totalGrants t := by
  cases step with
  | update i t command _ =>
    unfold totalGrants
    apply sum_le_sum
    intro j _
    by_cases h : j = i
    · subst j
      simpa using command.grants_mono
    · simp [Function.update_of_ne h]

inductive Reachable {n : ℕ} (earlyLimit grantLimit : ℕ) : (Fin n → Session) → Prop where
  | initial : Reachable earlyLimit grantLimit (fun _ => {})
  | step {s t} (reached : Reachable earlyLimit grantLimit s)
      (command : EnrolmentStep earlyLimit grantLimit s t) : Reachable earlyLimit grantLimit t

theorem Reachable.invariants {n earlyLimit grantLimit : ℕ} {s : Fin n → Session}
    (reached : Reachable earlyLimit grantLimit s) :
    (∀ i, (s i).accounted earlyLimit) ∧ totalGrants s ≤ grantLimit := by
  induction reached with
  | initial =>
    constructor
    · intro i
      simp [Session.accounted, Stage.extraStart]
    · simp [totalGrants]
  | step _ step ih =>
    cases step with
    | update i t command capacity =>
      refine ⟨?_, capacity⟩
      intro j
      by_cases h : j = i
      · subst j
        simpa using command.preserves_accounted (ih.1 i)
      · simpa [Function.update_of_ne h] using ih.1 j

theorem Reachable.start_limit {n earlyLimit grantLimit : ℕ} {s : Fin n → Session}
    (reached : Reachable earlyLimit grantLimit s) :
    totalStarts s ≤ n * (earlyLimit + 1) + grantLimit := by
  obtain ⟨hs, hg⟩ := reached.invariants
  have hExtra (stage : Stage) : stage.extraStart ≤ 1 := by cases stage <;> decide
  calc
    totalStarts s ≤ ∑ i, ((earlyLimit + 1) + (s i).grants) := by
      unfold totalStarts
      apply sum_le_sum
      intro i _
      obtain ⟨h₁, h₂⟩ := hs i
      have h₃ := hExtra (s i).stage
      omega
    _ = n * (earlyLimit + 1) + totalGrants s := by
      simp [sum_add_distrib, totalGrants]
    _ ≤ _ := add_le_add le_rfl hg

/-- The manuscript's 4,176-start cap holds at every interleaved prefix,
including sessions interrupted with a pre-grant attempt outstanding. -/
theorem enrolment_limits {s : Fin 64 → Session} (reached : Reachable 64 16 s) :
    totalStarts s ≤ 4176 ∧ totalGrants s ≤ 16 := by
  exact ⟨by simpa using reached.start_limit, reached.invariants.2⟩

end LambeNext.Controllers
