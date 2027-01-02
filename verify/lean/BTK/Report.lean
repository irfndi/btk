namespace BTK

namespace Report

/-- A serial admission model: one accepted attempt consumes a slot and remembers its
fingerprint even if delivery is ambiguous. A new day resets the count, not deduplication. -/
structure State where
  sent : List Nat
  sentCount : Nat
  cap : Nat

inductive Action
  | attempt (fingerprint : Nat)
  | nextDay

def step (s : State) : Action → Bool × State
  | .nextDay => (false, { s with sentCount := 0 })
  | .attempt fp =>
    if fp ∉ s.sent ∧ s.sentCount < s.cap then
      (true, { s with sent := fp :: s.sent, sentCount := s.sentCount + 1 })
    else
      (false, s)

theorem rate_cap_preserved (s : State) (a : Action) (h : s.sentCount ≤ s.cap) :
    (step s a).2.sentCount ≤ (step s a).2.cap := by
  cases a with
  | nextDay => exact Nat.zero_le s.cap
  | attempt fp =>
    by_cases allowed : fp ∉ s.sent ∧ s.sentCount < s.cap
    · simp only [step, if_pos allowed]
      exact allowed.2
    · simp only [step, if_neg allowed]
      exact h

theorem at_most_once (s : State) (fp : Nat) (seen : fp ∈ s.sent) :
    step s (.attempt fp) = (false, s) := by
  simp [step, seen]

inductive Token
  | publicText (value : String)
  | secret (value : String)
  | masked

def redactToken : Token → Token
  | .secret _ => .masked
  | token => token

def redact (tokens : List Token) : List Token :=
  tokens.map redactToken

theorem redact_idempotent (tokens : List Token) :
    redact (redact tokens) = redact tokens := by
  induction tokens with
  | nil => rfl
  | cons token rest ih =>
    change (redactToken (redactToken token) :: redact (redact rest)) =
      redactToken token :: redact rest
    cases token <;> simp [redactToken, ih]

end Report

end BTK
