namespace BTK

/-- Bytes (or tokens) are just naturals in the abstract model. -/
abbrev Byte := Nat

/-- A prompt stream: its bytes plus the index of the last stable cache boundary.
Everything at index `< boundary` is provider-cached and must stay byte-identical. -/
structure Stream where
  bytes : List Byte
  boundary : Nat
  deriving Repr

/-- The stable prefix that the provider's cache covers. -/
def Stream.stablePrefix (s : Stream) : List Byte := s.bytes.take s.boundary

/-- Apply an edit function to the suffix after the boundary only; the prefix is passed
through untouched. This is how proxy compaction, pruning and dedup are supposed to act. -/
def editSuffix (boundary : Nat) (f : List Byte → List Byte) (bytes : List Byte) : List Byte :=
  bytes.take boundary ++ f (bytes.drop boundary)

def editAtBoundary (s : Stream) (f : List Byte → List Byte) : Stream :=
  { bytes := editSuffix s.boundary f s.bytes, boundary := s.boundary }

/-- Any edit of the suffix leaves the first `b` bytes of the stream identical. -/
theorem suffix_edit_prefix_intact (xs ys : List Byte) (b : Nat)
    (hb : b ≤ xs.length) :
    (xs.take b ++ ys).take b = xs.take b := by
  induction xs generalizing b with
  | nil =>
    have hbz : b = 0 := by simp at hb; omega
    subst hbz
    simp
  | cons x xs ih =>
    cases b with
    | zero => simp
    | succ k =>
      have hk : k ≤ xs.length := by simp at hb; omega
      simp [List.take_succ_cons, ih k hk]

/-- Cache-prefix preservation: an edit confined to the suffix after the last stable
boundary leaves the cached prefix byte-identical. -/
theorem cache_prefix_intact (s : Stream) (f : List Byte → List Byte)
    (hb : s.boundary ≤ s.bytes.length) :
    (editAtBoundary s f).bytes.take s.boundary = s.bytes.take s.boundary := by
  unfold editAtBoundary editSuffix
  exact suffix_edit_prefix_intact s.bytes (f (s.bytes.drop s.boundary)) s.boundary hb

theorem stable_prefix_identical (s : Stream) (f : List Byte → List Byte)
    (hb : s.boundary ≤ s.bytes.length) :
    (editAtBoundary s f).stablePrefix = s.stablePrefix :=
  cache_prefix_intact s f hb

/-- The boundary itself is unchanged by a suffix edit, so the next edit still sees the
same cache-safe split. -/
theorem boundary_preserved (s : Stream) (f : List Byte → List Byte) :
    (editAtBoundary s f).boundary = s.boundary := rfl

/-- A pointwise view: every byte before the boundary is unchanged. -/
theorem prefix_byte_unchanged (s : Stream) (f : List Byte → List Byte) (i : Nat)
    (hb : s.boundary ≤ s.bytes.length) (hi : i < s.boundary) :
    (editAtBoundary s f).bytes[i]? = s.bytes[i]? := by
  have htake := cache_prefix_intact s f hb
  have hidx : ((editAtBoundary s f).bytes.take s.boundary)[i]? = (s.bytes.take s.boundary)[i]? :=
    congrArg (fun l : List Byte => l[i]?) htake
  rw [List.getElem?_take_of_lt hi] at hidx
  rw [List.getElem?_take_of_lt hi] at hidx
  exact hidx

end BTK
