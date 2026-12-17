import LambeFormal.NewtonBounds
import LambeFormal.OrthogonalTest

/-! Theorem 2 for the tested LAMB-E inputs in the degree-512 ring. -/

namespace LambeFormal

noncomputable section

def correctedCompletion (f g F G : IntegralRing) : IntegralRing × IntegralRing :=
  fusedCompletion (newtonReciprocal (gram f g) 27) f g F G

/-- The eight-factor correction computes the unique canonical solution after the three
approximate passes. The bound on their output is the starting premise of Theorem 2. -/
theorem theorem2_exact_correction {f g F G : IntegralRing}
    (hcop : IsCoprime f g) (hshort : inputEnergy f g ≤ 16822)
    (hortho : PassesOrthogonal f g)
    (hNtru : f * G - g * F = (12289 : IntegralRing))
    (hc : ∀ i, |rationalCoeffs (center f g F G) i| < (3 : ℚ) / 2) :
    let P := correctedCompletion f g F G
    f * P.2 - g * P.1 = (12289 : IntegralRing) ∧ IsCanonical f g P.1 P.2 ∧
      ∀ P' : IntegralRing × IntegralRing, f * P'.2 - g * P'.1 = (12289 : IntegralRing) →
        IsCanonical f g P'.1 P'.2 → P' = P := by
  let E := newtonReciprocal (gram f g) 27
  have hE (k : Fin 512) : ‖rationalEval (negacyclicRoot_pow512 k)
      (newtonResidual (gram f g) E)‖ ≤ ((2 : ℝ)⁻¹) ^ 154 := by
    obtain ⟨hl, hu⟩ := gram_interval_of_predicates hcop hshort hortho k
    exact newton_reciprocal_error (negacyclicRoot_pow512 k) f g hl.le
      (hu.le.trans (by norm_num))
  exact fused_completion_canonical hcop 12289 hNtru E hc (realDenominator_lt_of_short hshort)
    (fun i => (coefficient_error_of_spectral_residual hcop E F G hc hE i).le)

end

end LambeFormal
