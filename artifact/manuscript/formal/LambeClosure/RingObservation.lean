import LambeClosure.GramWidth

/-! The local censored comparison for the concrete two-half ring masks. -/

namespace LambeClosure

open LambeFormal LambeNext Finset

noncomputable section

set_option maxRecDepth 4096
set_option exponentiation.threshold 1024

abbrev RingHalfWord := FirstBox (Fin 512) ((2 : ℤ) ^ 103)
abbrev RingKeptWord := FirstBox (Fin 512) ((2 : ℤ) ^ 26 - 4151)

private abbrev decodeHalf := firstBoxEmbedding ((2 : ℤ) ^ 103) integralCoeffs.toAddEquiv
private abbrev decodeKept := firstBoxEmbedding ((2 : ℤ) ^ 26 - 4151) integralCoeffs.toAddEquiv

private def halfWeight (_ : RingHalfWord) : ℚ :=
  1 / (Fintype.card RingHalfWord : ℚ)

private theorem halfCard : Fintype.card RingHalfWord = (2 ^ 104 : ℕ) ^ 512 := by
  rw [firstBox_card]
  have h : (2 * ((2 : ℤ) ^ 103)).toNat = (2 ^ 104 : ℕ) := by norm_num
  rw [h, Fintype.card_fin]

private theorem halfWeight_sum : ∑ x : RingHalfWord, halfWeight x = 1 := by
  have h : (Fintype.card RingHalfWord : ℚ) ≠ 0 := by
    rw [halfCard]
    positivity
  simp only [halfWeight, Finset.sum_const, Finset.card_univ, nsmul_eq_mul, mul_one_div]
  exact div_self h

private theorem pow_reflection {t : ℚ} (ht : 0 ≤ t) (h₁ : t ≤ 1) (n : ℕ) :
    2 ≤ (1 + t)^n + (1 - t)^n := by
  induction n with
  | zero => norm_num
  | succ n ih =>
    have h : (1 - t)^n ≤ (1 + t)^n :=
      pow_le_pow_left₀ (sub_nonneg.mpr h₁) (by linarith) _
    calc
      2 ≤ ((1 + t)^n + (1 - t)^n) + t * ((1 + t)^n - (1 - t)^n) :=
        ih.trans (le_add_of_nonneg_right (mul_nonneg ht (sub_nonneg.mpr h)))
      _ = (1 + t)^(n + 1) + (1 - t)^(n + 1) := by rw [pow_succ, pow_succ]; ring

private theorem uniform_fibre_mass {X : Type*} [Fintype X]
    (P : X → Prop) [Fintype {x // P x}] : by
    classical
    exact (∑ x, if P x then (1 : ℚ) / (Fintype.card X : ℚ) else 0) =
      (Fintype.card {x // P x} : ℚ) / (Fintype.card X : ℚ) := by
  classical
  have hdiv (x : X) : (if P x then (1 : ℚ) / (Fintype.card X : ℚ) else 0) =
      (if P x then (1 : ℚ) else 0) / (Fintype.card X : ℚ) := by
    by_cases h : P x <;> simp [h]
  simp only [hdiv, ← sum_div, sum_boole, Fintype.card_subtype]

set_option maxHeartbeats 1000000 in
private theorem ringHalfCollision (f g u v : IntegralRing) (bezout : f * u + g * v = 1)
    (hdiam : halfTileDiameter (gram f g) ≤ 6083256) :
    let M := ringMaskGeometry f g u v bezout
    LambeTent.collision (M.secondResidueMass decodeHalf halfWeight) ≤
      ((1 + LambeTent.tRing)^512 - 1)^2 := by
  classical
  let M := ringMaskGeometry f g u v bezout
  apply LambeTent.collision_of_pointwise _ (M.secondResidueMass_sum decodeHalf halfWeight |>.trans halfWeight_sum)
  intro j
  let C := Fintype.card (FiberBox integralCoeffs.toAddEquiv ((2 : ℤ) ^ 103)
    M.project.toAddMonoidHom j)
  let V := Fintype.card M.Residue
  have hMass : M.secondResidueMass decodeHalf halfWeight j =
      (C : ℚ) / (Fintype.card RingHalfWord : ℚ) := by
    exact @uniform_fibre_mass _ inferInstance (fun y => M.project (decodeHalf y) = j)
      (inferInstanceAs (Fintype (FiberBox integralCoeffs.toAddEquiv ((2 : ℤ) ^ 103)
        M.project.toAddMonoidHom j)))
  let E : ℤ := 2 ^ 104
  have hE : 2 * (2 : ℤ) ^ 103 = E := by norm_num [E]
  have hcount := manuscript_halfMask_coset_card f g u v bezout ((2 : ℤ) ^ 103) j
  dsimp only at hcount
  rw [hE] at hcount
  have hl : (E - 6083256).toNat ^ 512 ≤ C * V :=
    (Nat.pow_le_pow_left (Int.toNat_le_toNat (sub_le_sub_left hdiam E)) _).trans hcount.1
  have hu : C * V ≤ (E + 6083256).toNat ^ 512 :=
    hcount.2.trans (Nat.pow_le_pow_left (Int.toNat_le_toNat (add_le_add_right hdiam E)) _)
  have hLow : (1 - LambeTent.tRing)^512 ≤
      (V : ℚ) * M.secondResidueMass decodeHalf halfWeight j := by
    rw [hMass, halfCard, mul_comm (V : ℚ), div_mul_eq_mul_div, ← Nat.cast_mul]
    simp only [Nat.cast_pow, Nat.cast_ofNat]
    have hh : 1 - LambeTent.tRing = ((E - 6083256).toNat : ℚ) / (2 ^ 104 : ℚ) := by
      norm_num [E, LambeTent.tRing]
    rw [hh, div_pow]
    exact div_le_div_of_nonneg_right (by
      simpa only [Nat.cast_pow] using (Nat.cast_le (α := ℚ)).mpr hl) (by positivity)
  have hUp : (V : ℚ) * M.secondResidueMass decodeHalf halfWeight j ≤
      (1 + LambeTent.tRing)^512 := by
    rw [hMass, halfCard, mul_comm (V : ℚ), div_mul_eq_mul_div, ← Nat.cast_mul]
    simp only [Nat.cast_pow, Nat.cast_ofNat]
    have hh : 1 + LambeTent.tRing = ((E + 6083256).toNat : ℚ) / (2 ^ 104 : ℚ) := by
      norm_num [E, LambeTent.tRing]
    rw [hh, div_pow]
    exact div_le_div_of_nonneg_right (by
      simpa only [Nat.cast_pow] using (Nat.cast_le (α := ℚ)).mpr hu) (by positivity)
  have hSym := pow_reflection (show 0 ≤ LambeTent.tRing by norm_num [LambeTent.tRing])
    (show LambeTent.tRing ≤ 1 by norm_num [LambeTent.tRing]) 512
  change |(V : ℚ) * M.secondResidueMass decodeHalf halfWeight j - 1| ≤ _
  exact abs_le.mpr ⟨by linarith only [hLow, hSym], by linarith only [hUp]⟩

/-- The exact ring observation includes both the rejection symbol and
the retained value. Its tent smoothing bound holds at every fixed threshold. -/
theorem manuscript_ring_censored_error (f g u v : IntegralRing) (bezout : f * u + g * v = 1)
    (τ : MaskIndex → ℝ) (hτ : ∀ i, τ i ∈ Set.Ico 0 1)
    (hshort : (∑ i : Fin 512, integralCoeffs f i ^ 2) +
      ∑ i : Fin 512, integralCoeffs g i ^ 2 ≤ 16822) :
    let M := ringMaskGeometry f g u v bezout
    let p (k : RingKeptWord) := firstBoxKeepMass M τ (2 ^ 26) integralCoeffs.toAddEquiv
      (fun yz : RingHalfWord × RingHalfWord => decodeHalf yz.1 + decodeHalf yz.2)
      (fun yz => halfWeight yz.1 * halfWeight yz.2) (decodeKept k)
    let q (_ : RingKeptWord) := 1 / (Fintype.card (FirstBox (Fin 512) ((2 : ℤ) ^ 26)) : ℚ)
    ((∑ k, |p k - q k|) + |(1 - ∑ k, p k) - (1 - ∑ k, q k)|) / 2 ≤
      (∑ k, q k) * ((1 + LambeTent.tRing)^512 - 1)^2 := by
  classical
  have hkeep (k : RingKeptWord) (i : Fin 512) :
      integralCoeffs (decodeKept k) i ∈ Ico (-((2 : ℤ) ^ 26 - 4151)) ((2 : ℤ) ^ 26 - 4151) := by
    change integralCoeffs (integralCoeffs.symm _) i ∈ _
    rw [LinearEquiv.apply_symm_apply]
    exact (k i).property
  have hbound := censored_firstBox_tent_bound (ringMaskGeometry f g u v bezout) τ (2 ^ 26) 4151
    (by positivity) integralCoeffs.toAddEquiv decodeHalf halfWeight halfWeight_sum decodeKept hkeep
    (fun e i => (ringMask_first_offset f g u v bezout τ hτ e i).trans
      (firstOffsetRadius_le_4151 f g hshort))
  apply hbound.trans
  exact mul_le_mul_of_nonneg_left
    (ringHalfCollision f g u v bezout (gram_diameter_lt_6083256 f g hshort).le) (by positivity)

end

end LambeClosure
