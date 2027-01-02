namespace BTK

namespace Adapters

/-- Entries for one managed event in one harness. A tag covers the whole entry. -/
inductive Hook
  | user (command : String)
  | btk (command : String)

def userHooks : List Hook → List Hook
  | [] => []
  | .user cmd :: rest => .user cmd :: userHooks rest
  | .btk _ :: rest => userHooks rest

def init (cfg : List Hook) (command : String) : List Hook :=
  userHooks cfg ++ [.btk command]

def uninstall (cfg : List Hook) : List Hook := userHooks cfg

private theorem userHooks_idempotent (cfg : List Hook) :
    userHooks (userHooks cfg) = userHooks cfg := by
  induction cfg with
  | nil => rfl
  | cons hook rest ih => cases hook <;> simp [userHooks, ih]

theorem init_preserves_user (cfg : List Hook) (command : String) :
    userHooks (init cfg command) = userHooks cfg := by
  unfold init
  rw [← userHooks_idempotent cfg]
  generalize userHooks cfg = hooks
  induction hooks with
  | nil => rfl
  | cons hook rest ih => cases hook <;> simp [userHooks, ih]

theorem init_idempotent (cfg : List Hook) (command : String) :
    init (init cfg command) command = init cfg command := by
  change userHooks (init cfg command) ++ [.btk command] =
    userHooks cfg ++ [.btk command]
  rw [init_preserves_user]

theorem uninstall_preserves_user (cfg : List Hook) :
    userHooks (uninstall cfg) = userHooks cfg :=
  userHooks_idempotent cfg

theorem uninstall_idempotent (cfg : List Hook) :
    uninstall (uninstall cfg) = uninstall cfg :=
  uninstall_preserves_user cfg

theorem uninstall_init_clean (cfg : List Hook) (command : String)
    (clean : ∀ cmd : String, Hook.btk cmd ∉ cfg) :
    uninstall (init cfg command) = cfg := by
  change userHooks (init cfg command) = cfg
  rw [init_preserves_user]
  induction cfg with
  | nil => rfl
  | cons hook rest ih =>
    cases hook with
    | user cmd =>
      have restClean : ∀ other : String, Hook.btk other ∉ rest :=
        fun other mem => clean other (List.mem_cons_of_mem _ mem)
      simp [userHooks, ih restClean]
    | btk cmd => exact (clean cmd (List.mem_cons_self ..)).elim

end Adapters

end BTK
