import Mathlib.Data.Rat.Defs
import Mathlib.Tactic.NormNum

/-!
Rational evaluation of the two competing-counter bounds in Corollary 60.
The input endpoints are those in Theorems 43, 48, and 57. This file checks
the expressions after substitution of those endpoints.
-/

namespace LambeProbability

set_option exponentiation.threshold 1000

private def goodLower : ℚ := 6401 / 100000
private def earlyLower : ℚ := 8739 / 100000
private def earlyUpper : ℚ := 9912 / 100000
private def lateBadUpper : ℚ := 23736 / 1000000
private def enoughBlinders : ℚ := 1 - 1 / 2 ^ (218 : ℕ)

private def successLower (a : ℚ) : ℚ := enoughBlinders * goodLower * a

private def earlyFailureUpper (a : ℚ) : ℚ :=
  let e := 1 - enoughBlinders * earlyLower
  (e / (e + successLower a)) ^ (64 : ℕ)

private def lateFailureUpper (a : ℚ) : ℚ :=
  (1 - a * goodLower / (goodLower + lateBadUpper)) ^ (16 : ℕ)

private def earlyFailureLower (a : ℚ) : ℚ :=
  let e := 1 - earlyUpper
  (e / (e + earlyUpper * a)) ^ (64 : ℕ)

/-- The rational bounds in the competing-counter argument, for discard. -/
theorem discard_delivery_certificate :
    (9859745 : ℚ) / 10000000 <
      1 - earlyFailureUpper (9829375738617 / 10 ^ 13) -
        lateFailureUpper (9829375738617 / 10 ^ 13) ∧
    1 - earlyFailureLower (9829375738620 / 10 ^ 13) < 9986013 / 10000000 ∧
    1 / successLower (9829375738617 / 10 ^ 13) < 15894 / 1000 ∧
    (goodLower + lateBadUpper) / (goodLower * (9829375738617 / 10 ^ 13)) < 1395 / 1000 := by
  norm_num [earlyFailureUpper, lateFailureUpper, earlyFailureLower, successLower,
    goodLower, earlyLower, earlyUpper, lateBadUpper, enoughBlinders]

/-- The rational bounds in the competing-counter argument, for recovery. -/
theorem recovery_delivery_certificate :
    (9869438 : ℚ) / 10000000 < 1 - earlyFailureUpper 1 - lateFailureUpper 1 ∧
    1 - earlyFailureLower 1 < 9987449 / 10000000 ∧
    1 / successLower 1 < 15623 / 1000 ∧
    (goodLower + lateBadUpper) / goodLower < 1371 / 1000 := by
  norm_num [earlyFailureUpper, lateFailureUpper, earlyFailureLower, successLower,
    goodLower, earlyLower, earlyUpper, lateBadUpper, enoughBlinders]

end LambeProbability
