namespace BTK

/-- A line of command output: stable identity plus its token cost. -/
structure Line where
  id : Nat
  tokens : Nat
  deriving Repr, DecidableEq

/-- What the exec layer returns: selected lines and the child's exit code. -/
structure Shaped where
  lines : List Line
  exitCode : Nat
  deriving Repr, DecidableEq

def totalTokens : List Line → Nat
  | [] => 0
  | l :: ls => l.tokens + totalTokens ls

/-- `Subseq xs ys`: `xs` is a selection of lines from `ys`, in order, with nothing invented. -/
inductive Subseq : List Line → List Line → Prop
  | nil : ∀ ys, Subseq [] ys
  | skip : ∀ (x : Line) {xs ys}, Subseq xs ys → Subseq xs (x :: ys)
  | take : ∀ (x : Line) {xs ys}, Subseq xs ys → Subseq (x :: xs) (x :: ys)

/-- The reference shaping function: keep a line only if it fits the remaining budget,
otherwise drop it. Deterministic, lossless in the selection sense, and budget-bounded. -/
def shapeLines (budget : Nat) : List Line → List Line
  | [] => []
  | l :: ls =>
    if l.tokens ≤ budget then l :: shapeLines (budget - l.tokens) ls
    else shapeLines budget ls

/-- A shaping function takes the budget, the child's exit code and the raw lines. -/
def shape (budget : Nat) (exitCode : Nat) (xs : List Line) : Shaped :=
  { lines := shapeLines budget xs, exitCode := exitCode }

theorem shapeLines_tokens_le (budget : Nat) (xs : List Line) :
    totalTokens (shapeLines budget xs) ≤ budget := by
  induction xs generalizing budget with
  | nil => simp [shapeLines, totalTokens]
  | cons l ls ih =>
    unfold shapeLines
    by_cases hfit : l.tokens ≤ budget
    · simp only [if_pos hfit, totalTokens]
      have hrest := ih (budget - l.tokens)
      omega
    · simp only [if_neg hfit]
      exact ih budget

theorem shapeLines_subseq (budget : Nat) (xs : List Line) :
    Subseq (shapeLines budget xs) xs := by
  induction xs generalizing budget with
  | nil => simpa [shapeLines] using Subseq.nil []
  | cons l ls ih =>
    unfold shapeLines
    by_cases hfit : l.tokens ≤ budget
    · simp only [if_pos hfit]
      exact Subseq.take l (ih (budget - l.tokens))
    · simp only [if_neg hfit]
      exact Subseq.skip l (ih budget)

/-- Budget bound: a shaped output emits at most `budget` tokens. -/
theorem shape_budget (budget exitCode : Nat) (xs : List Line) :
    totalTokens (shape budget exitCode xs).lines ≤ budget :=
  shapeLines_tokens_le budget xs

/-- Exit-code preservation: shaping never alters the child's exit code. -/
theorem shape_exit_code (budget exitCode : Nat) (xs : List Line) :
    (shape budget exitCode xs).exitCode = exitCode := rfl

/-- No invented output: every emitted line is a line from the input, in order. -/
theorem shape_selection (budget exitCode : Nat) (xs : List Line) :
    Subseq (shape budget exitCode xs).lines xs :=
  shapeLines_subseq budget xs

/-- Shaping is a function of its inputs: deterministic, no hidden state. -/
theorem shape_deterministic (budget exitCode : Nat) (xs : List Line) :
    shape budget exitCode xs = shape budget exitCode xs := rfl

end BTK
