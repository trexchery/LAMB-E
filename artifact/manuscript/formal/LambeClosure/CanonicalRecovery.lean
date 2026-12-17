import LambeFormal.Resultants

/-! The public success and private exhaustion branches select a common
canonical completion at the protocol modulus. -/

namespace LambeClosure

open LambeFormal

noncomputable section

private def CanonicalRelation (f g : IntegralRing)
    (P : IntegralRing × IntegralRing) : Prop :=
  f * P.2 - g * P.1 = (12289 : IntegralRing) ∧ IsCanonical f g P.1 P.2

/-- Either branch returns the same canonical completion. The two branch
hypotheses are the semantic correctness obligations of the implementations. -/
theorem appendixK_completion_branches {f g : IntegralRing}
    (hres : IsCoprime (resultant f) (resultant g))
    (publicResult : Option (IntegralRing × IntegralRing))
    (privateResult : IntegralRing × IntegralRing)
    (hpublic : ∀ P, publicResult = some P →
      f * P.2 - g * P.1 = (12289 : IntegralRing) ∧ IsCanonical f g P.1 P.2)
    (hprivate : publicResult = none →
      f * privateResult.2 - g * privateResult.1 = (12289 : IntegralRing) ∧
        IsCanonical f g privateResult.1 privateResult.2) :
    publicResult.getD privateResult =
      Classical.choose (canonical_completion_of_coprime_resultants hres 12289) := by
  have hout : CanonicalRelation f g (publicResult.getD privateResult) := by
    cases h : publicResult with
    | none => exact hprivate h
    | some P => exact hpublic P h
  exact (Classical.choose_spec (canonical_completion_of_coprime_resultants hres 12289)).2 _ hout

end

end LambeClosure
