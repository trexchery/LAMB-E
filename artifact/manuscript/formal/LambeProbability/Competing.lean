import LambeProbability.Sampling

/-! The two competing failure counts of Corollary 60. -/

namespace LambeProbability

private theorem ignored_failure_harmonic {a b u : ℚ} (hu : 0 < a + u)
    (ht : u + (a + b) = 1) (n : ℕ) :
    a * (a / (a + u)) ^ n + b * (a / (a + u)) ^ (n + 1) =
      (a / (a + u)) ^ (n + 1) := by
  let r := a / (a + u)
  have hr : (a + u) * r = a := by
    dsimp [r]
    field_simp [hu.ne']
  have ht' := congrArg (fun x : ℚ => x * r) ht
  have hcoef : a + b * r = r := by linarith only [hr, ht']
  change a * r ^ n + b * r ^ (n + 1) = r ^ (n + 1)
  rw [pow_succ]
  calc
    a * r ^ n + b * (r ^ n * r) = r ^ n * (a + b * r) := by ring
    _ = r ^ n * r := by rw [hcoef]

/-- In the separate-counter experiment the chance of failing on at least
one counter is bounded by the sum of its two single-counter probabilities.
The upper delivery bound already follows by considering the early counter
alone. The fuel hypothesis allows every nonterminal counter state. -/
theorem competing_counter_bounds (e b u : ℚ) (he : 0 ≤ e) (hb : 0 ≤ b)
    (hu : 0 < u) (ht : u + (e + b) = 1)
    (fuel early late : ℕ) (hFuel : early + late ≤ fuel) :
    1 - (e / (e + u)) ^ early - (b / (b + u)) ^ late ≤
        recoveryDelivery e b u fuel early late ∧
      recoveryDelivery e b u fuel early late ≤ 1 - (e / (e + u)) ^ early := by
  let x := e / (e + u)
  let y := b / (b + u)
  change 1 - x ^ early - y ^ late ≤ recoveryDelivery e b u fuel early late ∧
    recoveryDelivery e b u fuel early late ≤ 1 - x ^ early
  have he' : 0 < e + u := add_pos_of_nonneg_of_pos he hu
  have hb' : 0 < b + u := add_pos_of_nonneg_of_pos hb hu
  have hx : 0 ≤ x := div_nonneg he he'.le
  have hy : 0 ≤ y := div_nonneg hb hb'.le
  have hx1 : x ≤ 1 := (div_le_one he').mpr (by linarith)
  induction fuel generalizing early late with
  | zero =>
    have hEarly : early = 0 := by omega
    have hLate : late = 0 := by omega
    subst early
    subst late
    simp [recoveryDelivery]
  | succ fuel ih =>
    cases early with
    | zero =>
      simpa [recoveryDelivery] using pow_nonneg hy late
    | succ early =>
      cases late with
      | zero =>
        have hn := pow_nonneg hx (early + 1)
        have hle : x ^ (early + 1) ≤ 1 := pow_le_one₀ hx hx1
        simp only [recoveryDelivery, pow_zero]
        constructor <;> linarith
      | succ late =>
        have hE := ih early (late + 1) (by omega)
        have hL := ih (early + 1) late (by omega)
        have hxH : e * x ^ early + b * x ^ (early + 1) = x ^ (early + 1) :=
          ignored_failure_harmonic he' ht early
        have hyH : b * y ^ late + e * y ^ (late + 1) = y ^ (late + 1) :=
          ignored_failure_harmonic hb' (by linarith) late
        rw [recoveryDelivery]
        constructor
        · calc
            _ = u + (e * (1 - x ^ early - y ^ (late + 1)) +
                  b * (1 - x ^ (early + 1) - y ^ late)) := by
                linarith only [ht, hxH, hyH]
            _ ≤ _ := add_le_add le_rfl (add_le_add
              (mul_le_mul_of_nonneg_left hE.1 he) (mul_le_mul_of_nonneg_left hL.1 hb))
        · calc
            _ ≤ u + (e * (1 - x ^ early) + b * (1 - x ^ (early + 1))) :=
              add_le_add le_rfl (add_le_add
                (mul_le_mul_of_nonneg_left hE.2 he) (mul_le_mul_of_nonneg_left hL.2 hb))
            _ = _ := by linarith only [ht, hxH]

end LambeProbability
