import LambeTent
import Wings.MaskedBezout
import LambeFormal.CanonicalCorrection
import LambeFormal.FloorGrid
import LambeFormal.Descent
import LambeFormal.CarryFusion
import LambeFormal.NtruCanonical
import LambeFormal.CorrectionCircuit
import LambeFormal.Negacyclic
import LambeFormal.NormTower
import LambeFormal.RealNorm
import LambeFormal.CanonicalSolution
import LambeFormal.Spectrum
import LambeFormal.Resultants
import LambeFormal.ResultantEmbeddings
import LambeFormal.TrapdoorKernel
import LambeFormal.CarryPropagation
import LambeFormal.FusedCompletion
import LambeFormal.GramBounds
import LambeFormal.FixedPoint
import LambeFormal.NewtonBounds
import LambeFormal.OrthogonalTest
import LambeFormal.ExactCorrection
import LambeFormal.ReductionPasses
import LambeFormal.OpeningCompletion
import LambeFormal.LimbConvolution
import LambeFormal.FiniteMask
import LambeFormal.RingLift
import LambeFormal.TowerBounds
import LambeFormal.SplitAdjugate
import LambeFormal.PrimeCertificate
import LambeFormal.CorrectionField
import LambeFormal.CorrectionTransforms
import LambeFormal.FieldCarries
import LambeFormal.FieldCompletion
import LambeFormal.LimbRepresentation
import LambeFormal.SplitCorrection
import LambeProbability.Proposal
import LambeProbability.RadialExp
import LambeProbability.CellRepresentatives
import LambeProbability.SecurityBudget
import LambeProbability.Acceptance
import LambeProbability.Sampling
import LambeProbability.Competing
import LambeProbability.Discard
import LambeProbability.DeliveryBudget
import LambeProbability.Stopped
import LambeNext.Acceptance
import LambeNext.Sampling
import LambeNext.Reservation
import LambeNext.Controllers
import LambeNext.Residue
import LambeNext.Inverse
import LambeNext.FirstBox
import LambeClosure.RingMask
import LambeClosure.RingNorm
import LambeClosure.RangeReplay
import LambeClosure.DivisorTest
import LambeClosure.CosetCount
import LambeClosure.RecoveryLoop
import LambeClosure.CanonicalRecovery
import LambeClosure.RingHalf
import LambeClosure.CountableMask
import LambeClosure.ScalarMask
import LambeClosure.GramWidth
import LambeClosure.RingObservation
import Lean.Util.CollectAxioms
import Lean.Compiler.ExternAttr
import Lean.Compiler.ImplementedByAttr

/-!
Kernel audit for the LAMB-E handoff. A declaration passes only when its transitive
axioms are `propext`, `Classical.choice` and `Quot.sound`. `sorryAx`, `native_decide`,
custom axioms, `unsafe`, `extern` and `implemented_by` fail the audit.
-/

open Lean Elab Command

def lambeAllowedAxioms : List Name := [``propext, ``Classical.choice, ``Quot.sound]

def lambeProjectModules : List Name := [
  `LambeTent,
  `Wings.MaskedBezout,
  `LambeFormal.CanonicalCorrection,
  `LambeFormal.FloorGrid,
  `LambeFormal.Descent,
  `LambeFormal.CarryFusion,
  `LambeFormal.NtruCanonical,
  `LambeFormal.CorrectionCircuit,
  `LambeFormal.Negacyclic,
  `LambeFormal.NormTower,
  `LambeFormal.RealNorm,
  `LambeFormal.CanonicalSolution,
  `LambeFormal.Spectrum,
  `LambeFormal.Resultants,
  `LambeFormal.ResultantEmbeddings,
  `LambeFormal.TrapdoorKernel,
  `LambeFormal.CarryPropagation,
  `LambeFormal.FusedCompletion,
  `LambeFormal.GramBounds,
  `LambeFormal.FixedPoint,
  `LambeFormal.NewtonBounds,
  `LambeFormal.OrthogonalTest,
  `LambeFormal.ExactCorrection,
  `LambeFormal.ReductionPasses,
  `LambeFormal.OpeningCompletion,
  `LambeFormal.LimbConvolution,
  `LambeFormal.FiniteMask,
  `LambeFormal.RingLift,
  `LambeFormal.TowerBounds,
  `LambeFormal.SplitAdjugate,
  `LambeFormal.PrimeCertificate,
  `LambeFormal.CorrectionField,
  `LambeFormal.CorrectionTransforms,
  `LambeFormal.FieldCarries,
  `LambeFormal.FieldCompletion,
  `LambeFormal.LimbRepresentation,
  `LambeFormal.SplitCorrection,
  `LambeProbability.Proposal,
  `LambeProbability.RadialExp,
  `LambeProbability.CellRepresentatives,
  `LambeProbability.SecurityBudget,
  `LambeProbability.Acceptance,
  `LambeProbability.Sampling,
  `LambeProbability.Competing,
  `LambeProbability.Discard,
  `LambeProbability.DeliveryBudget,
  `LambeProbability.Stopped,
  `LambeNext.Acceptance,
  `LambeNext.Sampling,
  `LambeNext.Reservation,
  `LambeNext.Controllers,
  `LambeNext.Residue,
  `LambeNext.Inverse,
  `LambeNext.FirstBox,
  `LambeClosure.RingMask,
  `LambeClosure.RingNorm,
  `LambeClosure.RangeReplay,
  `LambeClosure.DivisorTest,
  `LambeClosure.CosetCount,
  `LambeClosure.RecoveryLoop,
  `LambeClosure.CanonicalRecovery,
  `LambeClosure.RingHalf,
  `LambeClosure.CountableMask,
  `LambeClosure.ScalarMask,
  `LambeClosure.GramWidth,
  `LambeClosure.RingObservation
]

private def isLeanCtorIdxRuntime (env : Environment) (declName : Name) : Bool :=
  match declName with
  | .str ctorIdxName "_impl" =>
    match ctorIdxName with
    | .str indName "ctorIdx" =>
      match env.find? indName, env.find? ctorIdxName with
      | some (.inductInfo _), some (.defnInfo _) =>
        Lean.Compiler.getImplementedBy? env ctorIdxName == some declName
      | _, _ => false
    | _ => false
  | _ => false

private partial def nameMentions (n : Name) (s : String) : Bool :=
  match n with
  | .str p k => k == s || nameMentions p s
  | .num p _ => nameMentions p s
  | .anonymous => false

private def hasSubstr (s sub : String) : Bool :=
  (s.splitOn sub).length > 1

private def isAuxTheoremName (n : Name) : Bool :=
  let s := n.toString
  hasSubstr s ".proof_" || hasSubstr s "._proof_" || hasSubstr s "._simp_" ||
    hasSubstr s ".congr_simp" || hasSubstr s ".eq_1" || hasSubstr s ".eq_2" ||
    hasSubstr s ".eq_def" || hasSubstr s ".match_" || isPrivateName n

private def auditConstant (allowed : List Name) (cinfo : ConstantInfo) : CommandElabM Unit := do
  let declName := cinfo.name
  let env ← getEnv
  if isLeanCtorIdxRuntime env declName then
    return
  if cinfo.isUnsafe then
    throwError "AUDIT FAILURE: unsafe declaration {declName}"
  if Lean.isExtern env declName then
    throwError "AUDIT FAILURE: extern declaration {declName}"
  match Lean.Compiler.getImplementedBy? env declName with
  | some impl =>
    unless isLeanCtorIdxRuntime env impl do
      throwError "AUDIT FAILURE: implemented_by on {declName}"
  | none => pure ()
  let checkAxioms (kind : String) : CommandElabM Unit := do
    let axioms ← collectAxioms declName
    for ax in axioms do
      unless allowed.contains ax do
        let label :=
          if nameMentions ax "native_decide" then "forbidden native_decide axiom"
          else "forbidden axiom"
        throwError "AUDIT FAILURE: {kind} {declName} depends on {label} {ax}"
  match cinfo with
  | .axiomInfo _ =>
    throwError "AUDIT FAILURE: forbidden custom axiom declared in project module: {declName}"
  | .quotInfo _ =>
    throwError "AUDIT FAILURE: quot declaration in project module {declName}"
  | .thmInfo _ => checkAxioms "theorem"
  | .defnInfo _ => checkAxioms "definition"
  | .opaqueInfo _ => checkAxioms "opaque"
  | .inductInfo _ => checkAxioms "inductive"
  | .ctorInfo _ => pure ()
  | .recInfo _ => pure ()

def auditLambeModules (mods : List Name) (minPublicTheorems : Nat := 0) : CommandElabM Unit := do
  let env ← getEnv
  let imported := env.constants.map₁.toList
  let allowed := lambeAllowedAxioms
  let mut targetIdxs : Array Nat := #[]
  let mut auditCurrent := false
  for modName in mods do
    match env.getModuleIdx? modName with
    | some idx => targetIdxs := targetIdxs.push idx
    | none =>
      if modName == env.mainModule then
        auditCurrent := true
      else
        throwError "AUDIT FAILURE: required module {modName} is not imported and is not current module {env.mainModule}"
  let mut pubThmCount : Nat := 0
  let mut totalThmCount : Nat := 0
  let mut defCount : Nat := 0
  let mut opaqueCount : Nat := 0
  for (declName, cinfo) in imported do
    let some idx := env.getModuleIdxFor? declName | continue
    unless targetIdxs.contains idx do
      continue
    auditConstant allowed cinfo
    match cinfo with
    | .thmInfo _ =>
      totalThmCount := totalThmCount + 1
      unless isAuxTheoremName declName do
        pubThmCount := pubThmCount + 1
    | .defnInfo _ => defCount := defCount + 1
    | .opaqueInfo _ => opaqueCount := opaqueCount + 1
    | _ => pure ()
  if auditCurrent then
    let locals ← Environment.getLocalConstantInfos env (skipTheoremSubDecls := false)
    if locals.isEmpty then
      throwError "AUDIT FAILURE: current module {env.mainModule} enumerated no declarations"
    for asyncInfo in locals do
      let cinfo := asyncInfo.toConstantInfo
      if cinfo.name != asyncInfo.name then
        throwError "AUDIT FAILURE: local declaration name mismatch {asyncInfo.name} versus {cinfo.name}"
      auditConstant allowed cinfo
      match cinfo with
      | .thmInfo _ =>
        totalThmCount := totalThmCount + 1
        unless isAuxTheoremName cinfo.name do
          pubThmCount := pubThmCount + 1
      | .defnInfo _ => defCount := defCount + 1
      | .opaqueInfo _ => opaqueCount := opaqueCount + 1
      | _ => pure ()
  if pubThmCount < minPublicTheorems then
    throwError "AUDIT SANITY FAILURE: expected >= {minPublicTheorems} public theorems, found {pubThmCount}"
  logInfo m!"LAMB-E KERNEL AUDIT PASS: {mods.length} modules, {pubThmCount} public theorems ({totalThmCount} theorem objects), {defCount} definitions, {opaqueCount} opaques. Allowed axioms: propext, Classical.choice, Quot.sound."

elab "#audit_lambe" : command => auditLambeModules lambeProjectModules 462

#audit_lambe

#print axioms LambeFormal.gram_mul_complement
#print axioms LambeFormal.resultant_eq_embedding_product
#print axioms LambeFormal.canonical_completion_of_coprime_resultants
#print axioms LambeFormal.trapdoor_kernel_basis
#print axioms LambeFormal.fused_top_digit
#print axioms LambeFormal.newton_reciprocal_error
#print axioms LambeFormal.theorem2_exact_correction
#print axioms LambeFormal.threeReductions_bound
#print axioms LambeFormal.finiteMask_kernel_range
#print axioms LambeFormal.CertifiedOpenings.integerCompletion_correct
#print axioms LambeFormal.correctionModulus_prime
#print axioms LambeFormal.CorrectionTransform.limbProduct_eq_mul
#print axioms LambeFormal.boundary_field_bit
#print axioms LambeFormal.splitFieldCompletion_eq
#print axioms LambeFormal.finiteMaskFieldCompletion_correct
#print axioms LambeFormal.threeReductions_input_bound
#print axioms LambeFormal.CertifiedOpenings.ofFiniteMasks
#print axioms LambeProbability.both_odd_tape_weight
#print axioms LambeProbability.mask_cell_card
#print axioms LambeProbability.radial_exp_taylor
#print axioms LambeProbability.range_transfer_exp
#print axioms LambeProbability.AcceptanceTests.finite_acceptance_transfer
#print axioms LambeProbability.recoveryCoprime_iff
#print axioms LambeProbability.recovery_key_law
#print axioms LambeProbability.discard_support_of_likelihood
#print axioms LambeProbability.discard_pointwise_bound_of_law
#print axioms LambeProbability.competing_counter_bounds
#print axioms LambeProbability.discard_delivery_certificate
#print axioms LambeProbability.recovery_delivery_certificate
#print axioms LambeProbability.StoppedModel.run_distance
#print axioms LambeProbability.AppendixAB.entry_envelope
#print axioms LambeProbability.SecurityBudget.admissible_security_budget
#print axioms LambeProbability.SecurityBudget.exact_solver_security_budget
#print axioms LambeProbability.SecurityBudget.recovery_security_budget
#print axioms LambeNext.radialPanel_sound
#print axioms LambeNext.complete_partition_of_probability
#print axioms LambeNext.scalar_decision_from_openings
#print axioms LambeNext.tapeRecovery_exact
#print axioms LambeNext.reservation_key_replacement
#print axioms LambeNext.Controllers.enrolment_limits
#print axioms LambeNext.censored_firstBox_tent_bound
#print axioms LambeClosure.manuscript_fixed_threshold_discrete
#print axioms LambeClosure.ringMask_cell_card_resultant
#print axioms LambeClosure.scalar_fixed_threshold_discrete
#print axioms LambeClosure.gram_diameter_lt_6083256
#print axioms LambeClosure.manuscript_halfMask_coset_card
#print axioms LambeClosure.manuscript_ring_censored_error
#print axioms LambeClosure.appendixK_divisor_bit
#print axioms LambeClosure.appendixK_odd_inverse
#print axioms LambeClosure.appendixK_binary_gcd
#print axioms LambeClosure.appendixK_completion_branches
#print axioms LambeClosure.weighted_panel_upper
#print axioms LambeClosure.appendixAN_charges
