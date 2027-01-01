namespace BTK

/-- One shaping step: the token count before and after a transform. -/
structure Event where
  before : Nat
  after : Nat
  deriving Repr, DecidableEq

/-- Tokens saved by one event. Mirrors `btk.ledger.saved`: never negative. -/
def Event.saved (e : Event) : Nat := e.before - e.after

/-- A well-formed event never inflates the token count: `after <= before`. -/
def Event.WellFormed (e : Event) : Prop := e.after ≤ e.before

/-- The ledger rule: `saved = before - after`, and it never over-claims. -/
theorem saved_eq_before_sub_after (e : Event) :
    e.saved = e.before - e.after := rfl

theorem saved_le_before (e : Event) (h : e.WellFormed) : e.saved ≤ e.before := by
  unfold Event.saved
  have hw : e.after ≤ e.before := h
  omega

theorem before_eq_after_add_saved (e : Event) (h : e.WellFormed) :
    e.before = e.after + e.saved := by
  unfold Event.saved
  have hw : e.after ≤ e.before := h
  omega

def sumBefore : List Event → Nat
  | [] => 0
  | e :: es => e.before + sumBefore es

def sumAfter : List Event → Nat
  | [] => 0
  | e :: es => e.after + sumAfter es

def sumSaved : List Event → Nat
  | [] => 0
  | e :: es => e.saved + sumSaved es

theorem sumAfter_le_sumBefore (es : List Event) (h : ∀ e ∈ es, e.WellFormed) :
    sumAfter es ≤ sumBefore es := by
  induction es with
  | nil => simp [sumBefore, sumAfter]
  | cons e es ih =>
    have hw : e.after ≤ e.before := h e (by simp)
    have htail : ∀ x ∈ es, x.WellFormed := fun x hx => h x (by simp [hx])
    have ih' := ih htail
    simp only [sumBefore, sumAfter]
    omega

/-- Run conservation: the reported total equals `sum before - sum after`, and every
event's saving is non-negative, so the run total never exceeds the input total. -/
theorem run_conservation (es : List Event) (h : ∀ e ∈ es, e.WellFormed) :
    sumSaved es = sumBefore es - sumAfter es := by
  induction es with
  | nil => rfl
  | cons e es ih =>
    have hw : e.after ≤ e.before := h e (by simp)
    have htail : ∀ x ∈ es, x.WellFormed := fun x hx => h x (by simp [hx])
    have ih' := ih htail
    have hle := sumAfter_le_sumBefore es htail
    have hs : e.saved = e.before - e.after := rfl
    simp only [sumSaved, sumBefore, sumAfter, hs, ih']
    omega

theorem sumSaved_le_sumBefore (es : List Event) (h : ∀ e ∈ es, e.WellFormed) :
    sumSaved es ≤ sumBefore es := by
  have hc := run_conservation es h
  have hle := sumAfter_le_sumBefore es h
  omega

/-- Appending a well-formed event never breaks conservation. -/
theorem append_conservation (es : List Event) (e : Event)
    (h : ∀ x ∈ es, x.WellFormed) (he : e.WellFormed) :
    sumSaved (es ++ [e]) = sumBefore (es ++ [e]) - sumAfter (es ++ [e]) := by
  apply run_conservation
  intro x hx
  rcases List.mem_append.mp hx with hx' | hx'
  · exact h x hx'
  · simp at hx'
    subst hx'
    exact he

end BTK
