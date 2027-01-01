import Lake
open Lake DSL

package «btk-verify» where
  leanOptions := #[⟨`autoImplicit, false⟩, ⟨`warningAsError, true⟩]

@[default_target]
lean_lib BTK where
  leanOptions := #[⟨`autoImplicit, false⟩, ⟨`warningAsError, true⟩]
