import Mathlib.Analysis.Real.Sqrt
import Mathlib.Tactic.GCongr
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.Positivity

/-!
Exact arithmetic for the charge formulas in LAMB-E Appendix AB. The
formulas describe the bounds for the intermediate comparisons. Deriving
those bounds from the protocol is a separate probability argument.
-/

namespace LambeProbability.SecurityBudget

set_option exponentiation.threshold 10000

private def dyadic (k : ℕ) : ℚ := 1 / 2 ^ k
private theorem dyadic_nonneg (k : ℕ) : 0 ≤ dyadic k := by
  unfold dyadic
  positivity

private def liftConstant : ℚ := 2935 * (12289 - 1)

private def auxiliaryLoss : ℚ := 80 * 512 * liftConstant * dyadic 175

private def liftCeiling : ℚ :=
  512 * liftConstant * (80 * dyadic 175 + 16 * 12289 * dyadic 188)

private def ringCharge (t : ℚ) : ℚ :=
  2 * 512 * ((1 + dyadic 43) * dyadic 308 + 512 * t * dyadic 187 + dyadic 187)

private def scalarCharge (t : ℚ) : ℚ :=
  (1 + dyadic 60) * dyadic 3819 *
    (2 ^ 3600 + 2 ^ 74 * t * (1 + dyadic 149) / 3) + 4 * dyadic 192

/-- Appendix AB's total rounding charge, including the auxiliary comparison. -/
def roundingCharge (R : ℚ) : ℚ :=
  auxiliaryLoss * (16 * (R * ringCharge (2 ^ 21) + 7 * scalarCharge (16822 ^ 256))) +
    16 * (R * ringCharge 14200 + 7 * scalarCharge (2 * (17 * 767) ^ 256 / (8739 / 100000)))

private def scalarMoment : ℚ := (31 / 32) * (36 / 100 + 1 / 124 + 31 / 124 ^ 2)

private def likelihoodRadicand (R : ℚ) : ℚ :=
  16 * (32 * R * dyadic 18 + 7 * scalarMoment)

private def likelihoodScale : ℚ := (1 + dyadic 128) * dyadic 148 / 2

/-- The two-mask likelihood charge. The square root is scaled before taking
    rational upper bounds. -/
noncomputable def likelihoodCharge (R : ℚ) : ℝ :=
  (likelihoodScale : ℝ) * Real.sqrt (likelihoodRadicand R : ℝ)

private def rowSecondMoment : ℚ := 4216001 / 12583936
private def varianceFactor : ℚ := 1 / (12 * 512)

/-- The two lift charges, including the auxiliary comparison. -/
noncomputable def liftCharge (h : ℚ) : ℝ :=
  (auxiliaryLoss * liftCeiling : ℚ) +
    512 * (((80 - 16 * h) * dyadic 176 : ℚ) +
      (((80 - 16 * h) * 12289 * dyadic 176 : ℚ) : ℝ) *
        Real.sqrt (rowSecondMoment : ℝ) * Real.sqrt 8500 +
      ((12289 ^ 2 * dyadic 189 : ℚ) : ℝ) *
        (Real.sqrt (rowSecondMoment : ℝ) * (8 + 32 * Real.sqrt (varianceFactor : ℝ))) *
        Real.sqrt 8322)

private def rowRootUpper : ℚ := 5788181 / 10000000
private def varianceRootUpper : ℚ := 127578 / 10000000
private def fRootUpper : ℚ := 921954446 / 10000000
private def gRootUpper : ℚ := 912249966 / 10000000

private def liftUpper (h : ℚ) : ℚ :=
  auxiliaryLoss * liftCeiling +
    512 * ((80 - 16 * h) * dyadic 176 +
      (80 - 16 * h) * 12289 * dyadic 176 * rowRootUpper * fRootUpper +
      12289 ^ 2 * dyadic 189 * (rowRootUpper * (8 + 32 * varianceRootUpper)) * gRootUpper)

private theorem sqrt_rat_upper {x a : ℚ} (ha : 0 ≤ a) (h : x ≤ a ^ 2) :
    Real.sqrt (x : ℝ) ≤ (a : ℝ) := by
  apply (Real.sqrt_le_iff.mpr ⟨?_, ?_⟩)
  · exact_mod_cast ha
  · exact_mod_cast h

private theorem lift_le_upper (h : ℚ) (hh : h ≤ 1) : liftCharge h ≤ (liftUpper h : ℝ) := by
  have hRow : Real.sqrt (rowSecondMoment : ℝ) ≤ (rowRootUpper : ℝ) :=
    sqrt_rat_upper (by norm_num [rowRootUpper]) (by norm_num [rowSecondMoment, rowRootUpper])
  have hVar : Real.sqrt (varianceFactor : ℝ) ≤ (varianceRootUpper : ℝ) :=
    sqrt_rat_upper (by norm_num [varianceRootUpper]) (by norm_num [varianceFactor, varianceRootUpper])
  have hF : Real.sqrt (8500 : ℝ) ≤ (fRootUpper : ℝ) := by
    exact_mod_cast (sqrt_rat_upper (x := 8500) (a := fRootUpper)
      (by norm_num [fRootUpper]) (by norm_num [fRootUpper]))
  have hG : Real.sqrt (8322 : ℝ) ≤ (gRootUpper : ℝ) := by
    exact_mod_cast (sqrt_rat_upper (x := 8322) (a := gRootUpper)
      (by norm_num [gRootUpper]) (by norm_num [gRootUpper]))
  have hm : 0 ≤ 80 - 16 * h := by linarith
  have hm' : 0 ≤ (80 - 16 * (h : ℝ)) := by exact_mod_cast hm
  have hd176 : 0 ≤ ((dyadic 176 : ℚ) : ℝ) := by exact_mod_cast dyadic_nonneg 176
  have hd189 : 0 ≤ ((dyadic 189 : ℚ) : ℝ) := by exact_mod_cast dyadic_nonneg 189
  have hRowUpper : 0 ≤ (rowRootUpper : ℝ) := (Real.sqrt_nonneg _).trans hRow
  have hVarUpper : 0 ≤ (varianceRootUpper : ℝ) := (Real.sqrt_nonneg _).trans hVar
  unfold liftCharge liftUpper
  push_cast
  gcongr

private theorem likelihood_le_upper (R a : ℚ) (ha : 0 ≤ a)
    (h : likelihoodRadicand R ≤ a ^ 2) :
    likelihoodCharge R ≤ ((likelihoodScale * a : ℚ) : ℝ) := by
  have hs : 0 ≤ (likelihoodScale : ℝ) := by norm_num [likelihoodScale, dyadic]
  unfold likelihoodCharge
  rw [Rat.cast_mul]
  exact mul_le_mul_of_nonneg_left (sqrt_rat_upper ha h) hs

/-- The sum of the Appendix AB charge formulas. -/
noncomputable def statisticalCharge (R h : ℚ) : ℝ :=
  liftCharge h + likelihoodCharge R + (roundingCharge R : ℝ)

private theorem statisticalCharge_nonneg (R h : ℚ) (hR : 0 ≤ R) (hh : h ≤ 1) :
    0 ≤ statisticalCharge R h := by
  have hm : 0 ≤ 80 - 16 * h := by linarith
  have hL : 0 ≤ liftConstant := by norm_num [liftConstant]
  have hD : 0 ≤ auxiliaryLoss :=
    mul_nonneg (by positivity) (dyadic_nonneg 175)
  have hLC : 0 ≤ liftCeiling := by unfold liftCeiling dyadic; positivity
  have hround : 0 ≤ roundingCharge R := by
    unfold roundingCharge ringCharge scalarCharge dyadic
    positivity
  have hlift : 0 ≤ liftCharge h := by
    unfold liftCharge dyadic
    positivity
  have hlikelihood : 0 ≤ likelihoodCharge R := by
    unfold likelihoodCharge likelihoodScale dyadic
    positivity
  exact add_nonneg (add_nonneg hlift hlikelihood) (by exact_mod_cast hround)

private theorem statistical_le_certificate (R h a bound : ℚ) (hh : h ≤ 1)
    (ha : 0 ≤ a) (hrad : likelihoodRadicand R ≤ a ^ 2)
    (hbudget : liftUpper h + likelihoodScale * a + roundingCharge R ≤ bound) :
    statisticalCharge R h ≤ (bound : ℝ) := by
  calc
    statisticalCharge R h ≤ (liftUpper h : ℝ) +
        ((likelihoodScale * a : ℚ) : ℝ) + (roundingCharge R : ℝ) := by
      exact add_le_add (add_le_add (lift_le_upper h hh) (likelihood_le_upper R a ha hrad)) le_rfl
    _ ≤ (bound : ℝ) := by exact_mod_cast hbudget

/-- The exact comparison with `2^(-p/q)` for nonnegative `x`
and positive `q`, written as a natural power inequality. -/
def BelowBitBound (x : ℝ) (p q : ℕ) : Prop := (2 : ℝ) ^ p * x ^ q < 1

private def DyadicUpper (x : ℝ) (m : ℕ) : Prop :=
  x ≤ ((((m : ℚ) * dyadic 160) : ℚ) : ℝ)

private def IntegerPowerTest (m q d : ℕ) : Prop := m ^ q < 2 ^ d

private theorem power_bound (x : ℝ) (m p q d : ℕ) (hx : 0 ≤ x)
    (h : DyadicUpper x m)
    (hd : d + p = 160 * q) (hn : IntegerPowerTest m q d) :
    BelowBitBound x p q := by
  unfold BelowBitBound
  unfold DyadicUpper at h
  unfold IntegerPowerTest at hn
  have hc : x ≤ (m : ℝ) / 2 ^ 160 := by
    push_cast [dyadic] at h
    simpa [div_eq_mul_inv] using h
  have hn : m ^ q * 2 ^ p < 2 ^ (160 * q) := by
    calc
      _ < 2 ^ d * 2 ^ p := mul_lt_mul_of_pos_right hn (by positivity)
      _ = _ := by rw [← pow_add, hd]
  have hn' : (m : ℝ) ^ q * 2 ^ p < 2 ^ (160 * q) := by exact_mod_cast hn
  calc
    (2 : ℝ) ^ p * x ^ q ≤ 2 ^ p * ((m : ℝ) / 2 ^ 160) ^ q := by gcongr
    _ < 1 := by
      rw [div_pow, ← pow_mul, ← mul_div_assoc, div_lt_one (by positivity)]
      simpa [mul_comm] using hn'

set_option maxRecDepth 40000 in
set_option maxHeartbeats 1000000 in
/-- Theorem 46's arithmetic charge for an admissible public routine.
    The power inequality is the exact comparison with 2^(-141.04). -/
theorem admissible_security_budget :
    BelowBitBound (statisticalCharge 24 0) 3526 25 := by
  have hc : DyadicUpper (statisticalCharge 24 0) 508103 := by
    unfold DyadicUpper
    exact statistical_le_certificate 24 0 (63403963 / 10000000) _
      (by norm_num) (by norm_num) (by norm_num [likelihoodRadicand, scalarMoment, dyadic])
      (by norm_num [liftUpper, likelihoodScale, roundingCharge, ringCharge, scalarCharge,
        rowRootUpper, varianceRootUpper, fRootUpper, gRootUpper,
        auxiliaryLoss, liftCeiling, liftConstant, dyadic])
  have hx : 0 ≤ statisticalCharge 24 0 := statisticalCharge_nonneg 24 0 (by norm_num) (by norm_num)
  have hp : (474 : ℕ) + 3526 = 160 * 25 := by decide
  have hn : IntegerPowerTest 508103 25 474 := by norm_num [IntegerPowerTest]
  exact power_bound (statisticalCharge 24 0) 508103 3526 25 474 hx hc hp hn

set_option maxRecDepth 40000 in
set_option maxHeartbeats 1000000 in
/-- Theorem 46's arithmetic charge for the exact public solver, below
    2^(-141.35). -/
theorem exact_solver_security_budget :
    BelowBitBound (statisticalCharge 3 (9829 / 10000)) 2827 20 := by
  have hc : DyadicUpper (statisticalCharge 3 (9829 / 10000)) 408886 := by
    unfold DyadicUpper
    exact statistical_le_certificate 3 (9829 / 10000) (63371610 / 10000000) _
      (by norm_num) (by norm_num) (by norm_num [likelihoodRadicand, scalarMoment, dyadic])
      (by norm_num [liftUpper, likelihoodScale, roundingCharge, ringCharge, scalarCharge,
        rowRootUpper, varianceRootUpper, fRootUpper, gRootUpper,
        auxiliaryLoss, liftCeiling, liftConstant, dyadic])
  have hx : 0 ≤ statisticalCharge 3 (9829 / 10000) :=
    statisticalCharge_nonneg 3 (9829 / 10000) (by norm_num) (by norm_num)
  have hp : (373 : ℕ) + 2827 = 160 * 20 := by decide
  have hn : IntegerPowerTest 408886 20 373 := by norm_num [IntegerPowerTest]
  exact power_bound (statisticalCharge 3 (9829 / 10000)) 408886 2827 20 373 hx hc hp hn

set_option maxRecDepth 40000 in
set_option maxHeartbeats 1000000 in
/-- Theorem 46's arithmetic charge with private recovery, below
    2^(-141.36). -/
theorem recovery_security_budget :
    BelowBitBound (statisticalCharge 3 1) 3534 25 := by
  have hc : DyadicUpper (statisticalCharge 3 1) 407484 := by
    unfold DyadicUpper
    exact statistical_le_certificate 3 1 (63371610 / 10000000) _
      (by norm_num) (by norm_num) (by norm_num [likelihoodRadicand, scalarMoment, dyadic])
      (by norm_num [liftUpper, likelihoodScale, roundingCharge, ringCharge, scalarCharge,
        rowRootUpper, varianceRootUpper, fRootUpper, gRootUpper,
        auxiliaryLoss, liftCeiling, liftConstant, dyadic])
  have hx : 0 ≤ statisticalCharge 3 1 := statisticalCharge_nonneg 3 1 (by norm_num) (by norm_num)
  have hp : (466 : ℕ) + 3534 = 160 * 25 := by decide
  have hn : IntegerPowerTest 407484 25 466 := by norm_num [IntegerPowerTest]
  exact power_bound (statisticalCharge 3 1) 407484 3534 25 466 hx hc hp hn

end LambeProbability.SecurityBudget
