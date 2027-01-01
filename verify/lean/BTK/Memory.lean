namespace BTK

/-- One memory fact: a conflict-resolution stamp (Lamport clock) and its payload. -/
structure Entry where
  stamp : Nat
  value : Nat
  deriving Repr, DecidableEq

/-- Conflict-resolution order: higher stamp wins; equal stamps break the tie by payload,
so the order is total and deterministic. -/
def Entry.wins (a b : Entry) : Bool :=
  if a.stamp > b.stamp then true
  else if b.stamp > a.stamp then false
  else if a.value ≥ b.value then true
  else false

theorem wins_iff (a b : Entry) :
    a.wins b = true ↔
      (a.stamp > b.stamp ∨ (a.stamp = b.stamp ∧ a.value ≥ b.value)) := by
  unfold Entry.wins
  by_cases h1 : a.stamp > b.stamp
  · simp [h1]
  · by_cases h2 : b.stamp > a.stamp
    · simp [h1, h2, show ¬(a.stamp = b.stamp) by omega]
    · have heq : a.stamp = b.stamp := by omega
      by_cases h3 : a.value ≥ b.value
      · simp [h1, h2, h3, heq]
      · simp [h1, h2, h3, heq]

theorem wins_total (a b : Entry) : a.wins b = true ∨ b.wins a = true := by
  by_cases h1 : a.stamp > b.stamp
  · left; rw [wins_iff]; left; exact h1
  · by_cases h2 : b.stamp > a.stamp
    · right; rw [wins_iff]; left; exact h2
    · have heq : a.stamp = b.stamp := by omega
      by_cases h3 : a.value ≥ b.value
      · left; rw [wins_iff]; right; exact ⟨heq, h3⟩
      · right; rw [wins_iff]; right; exact ⟨heq.symm, by omega⟩

theorem wins_self (a : Entry) : a.wins a = true := by
  rw [wins_iff]
  right
  exact ⟨rfl, Nat.le_refl a.value⟩

theorem eq_of_wins_both (a b : Entry) (h1 : a.wins b = true) (h2 : b.wins a = true) :
    a = b := by
  rw [wins_iff] at h1 h2
  rcases h1 with h1 | ⟨hs1, hv1⟩ <;> rcases h2 with h2 | ⟨hs2, hv2⟩
  · omega
  · omega
  · omega
  · have hs : a.stamp = b.stamp := hs1
    have hv : a.value = b.value := by omega
    cases a
    cases b
    simp_all

theorem wins_trans (a b c : Entry) (h1 : a.wins b = true) (h2 : b.wins c = true) :
    a.wins c = true := by
  rw [wins_iff] at h1 h2 ⊢
  rcases h1 with h1 | ⟨hs1, hv1⟩ <;> rcases h2 with h2 | ⟨hs2, hv2⟩
  · left; omega
  · left; omega
  · left; omega
  · right; constructor <;> omega

/-- Pick the winning entry: total, deterministic conflict resolution. -/
def pick (a b : Entry) : Entry :=
  if a.wins b then a else b

theorem pick_wins_left (a b : Entry) : (pick a b).wins a = true := by
  unfold pick
  by_cases h : a.wins b = true
  · rw [if_pos h]
    exact wins_self a
  · rw [if_neg h]
    have ht := wins_total a b
    rcases ht with hw | hw
    · exact absurd hw h
    · exact hw

theorem pick_wins_right (a b : Entry) : (pick a b).wins b = true := by
  unfold pick
  by_cases h : a.wins b = true
  · rw [if_pos h]
    exact h
  · rw [if_neg h]
    have ht := wins_total a b
    rcases ht with hw | _
    · exact absurd hw h
    · exact wins_self b

theorem pick_mem (a b : Entry) : pick a b = a ∨ pick a b = b := by
  unfold pick
  split
  · exact Or.inl rfl
  · exact Or.inr rfl

/-- Commutativity: the merge order does not matter. -/
theorem pick_comm (a b : Entry) : pick a b = pick b a := by
  have hxa : (pick a b).wins a = true := pick_wins_left a b
  have hxb : (pick a b).wins b = true := pick_wins_right a b
  have hya : (pick b a).wins a = true := pick_wins_right b a
  have hyb : (pick b a).wins b = true := pick_wins_left b a
  apply eq_of_wins_both
  · rcases pick_mem b a with h | h
    · rw [h]; exact hxb
    · rw [h]; exact hxa
  · rcases pick_mem a b with h | h
    · rw [h]; exact hya
    · rw [h]; exact hyb

/-- Idempotence: merging an entry with itself changes nothing. -/
theorem pick_idem (a : Entry) : pick a a = a := by
  unfold pick
  rw [wins_self a]
  simp

/-- Associativity: merging three entries is order-independent, so conflict resolution
does not depend on the order in which writers arrive. -/
theorem pick_assoc (a b c : Entry) : pick (pick a b) c = pick a (pick b c) := by
  have hxab_a : (pick a b).wins a = true := pick_wins_left a b
  have hxab_b : (pick a b).wins b = true := pick_wins_right a b
  have hx_a : (pick (pick a b) c).wins a = true :=
    wins_trans _ _ _ (pick_wins_left (pick a b) c) hxab_a
  have hx_b : (pick (pick a b) c).wins b = true :=
    wins_trans _ _ _ (pick_wins_left (pick a b) c) hxab_b
  have hx_c : (pick (pick a b) c).wins c = true := pick_wins_right (pick a b) c
  have hybc_b : (pick b c).wins b = true := pick_wins_left b c
  have hybc_c : (pick b c).wins c = true := pick_wins_right b c
  have hy_a : (pick a (pick b c)).wins a = true := pick_wins_left a (pick b c)
  have hy_b : (pick a (pick b c)).wins b = true :=
    wins_trans _ _ _ (pick_wins_right a (pick b c)) hybc_b
  have hy_c : (pick a (pick b c)).wins c = true :=
    wins_trans _ _ _ (pick_wins_right a (pick b c)) hybc_c
  apply eq_of_wins_both
  · rcases pick_mem a (pick b c) with h | h
    · rw [h]; exact hx_a
    · rcases pick_mem b c with h2 | h2
      · rw [h, h2]; exact hx_b
      · rw [h, h2]; exact hx_c
  · rcases pick_mem (pick a b) c with h | h
    · rcases pick_mem a b with h2 | h2
      · rw [h, h2]; exact hy_a
      · rw [h, h2]; exact hy_b
    · rw [h]; exact hy_c

/-- A memory store is a map from keys to entries. -/
abbrev Memory := Nat → Entry

/-- Merge two stores pointwise with the conflict order. -/
def merge (m₁ m₂ : Memory) : Memory := fun k => pick (m₁ k) (m₂ k)

theorem merge_comm (m₁ m₂ : Memory) : merge m₁ m₂ = merge m₂ m₁ := by
  funext k
  exact pick_comm (m₁ k) (m₂ k)

theorem merge_idem (m : Memory) : merge m m = m := by
  funext k
  exact pick_idem (m k)

theorem merge_assoc (m₁ m₂ m₃ : Memory) :
    merge (merge m₁ m₂) m₃ = merge m₁ (merge m₂ m₃) := by
  funext k
  exact pick_assoc (m₁ k) (m₂ k) (m₃ k)

end BTK
