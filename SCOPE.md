# SCOPE.md — terraform-snowflake-stage-internal

## Design intent
Owns a single Snowflake internal stage (`snowflake_stage_internal.this`) — the GA/Stable successor
to the deprecated, Preview `snowflake_stage` resource. An internal stage has no cloud storage
location of its own (files live in Snowflake-managed storage), so unlike the four external-stage
variants in this catalog fork (`terraform-snowflake-stage-external-s3`,
`terraform-snowflake-stage-external-s3-compatible`, `terraform-snowflake-stage-external-azure`,
`terraform-snowflake-stage-external-gcs`), this module has **no cloud-provider dependency and no
`storage_integration`/`credentials` field at all** — there is nothing to authenticate to outside
Snowflake itself. This module models stage **definition only**: it deliberately does not create
`snowflake_stream_on_table`, `snowflake_task`, or any `COPY INTO` logic against the stage it
defines — a loading/consumption pipeline that references this stage by `fully_qualified_name` is a
separate concern for a future data-pipeline module, consistent with how
`terraform-snowflake-masking-policy` and `terraform-snowflake-row-access-policy` also stop at definition
and leave usage/attachment to a separate consuming module.

## Cross-module reference relationship (database / schema)
This module has two real sibling relationships — `terraform-snowflake-database` and
`terraform-snowflake-schema` — even though, as a standalone module, it has no formal Consumes/Out-of-
scope section. Both sibling modules now have their own SCOPE.md on disk (authored concurrently with
this module), so this section is grounded directly against them plus the live
`snowflake_stage_internal` schema itself:

- **`var.database`** consumes `terraform-snowflake-database`'s `fully_qualified_name` output. For a
  top-level database (no parent scope), `fully_qualified_name` and bare `name` are identical
  values, so this is safe either way; `fully_qualified_name` is used for consistency with
  this suite's cross-cutting "prefer `fully_qualified_name`" guidance and with how
  `terraform-snowflake-schema`'s own `database` variable is already documented (its SCOPE.md's
  Consumes table: `database | string (required, fully_qualified_name) | terraform-snowflake-database`).
- **`var.schema` is a deliberate, evidence-based OVERRIDE of the naive "always use
  `fully_qualified_name`" default.** `terraform-snowflake-schema`'s own SCOPE.md Emits table
  documents its `fully_qualified_name` output (`"<DATABASE>"."<SCHEMA>"`, the two-part qualified
  form) as consumed by "Every schema-scoped object module (stream, task, stage, masking-policy,
  row-access-policy)" — without qualification. **This module confirms that generic guidance is
  incorrect for `snowflake_stage_internal` specifically**, based directly on the live provider
  schema (`snowflake_stage_internal`, provider v2.18.0):
  - `database`, `name`, and `schema` are three independent required top-level string arguments —
    not one resource-level combined identifier.
  - The resource's own documented import syntax is
    `terraform import snowflake_stage_internal.example '"<database_name>"."<schema_name>"."<stage_name>"'`
    — three separately-quoted segments assembled from the three discrete fields, not a two-part
    string passed into one argument.

  Therefore `var.schema` must be sourced from `terraform-snowflake-schema`'s **bare `name`** output,
  never its `fully_qualified_name` output. Passing the two-part qualified form into this resource's
  `schema` argument would submit a malformed identifier (Snowflake would receive
  `"<DATABASE>"."<SCHEMA>"` where it expects just `<SCHEMA>`). **This is flagged as a residual
  cross-module documentation gap for human review**: `terraform-snowflake-schema`'s own SCOPE.md
  Emits table should be revisited to qualify its "stage" consumer entry (and likely revisited again
  once stream/task modules with the same discrete `database`+`schema`+`name` argument triad are
  authored) — this module does not edit that sibling file directly, since it may still be
  concurrently authored elsewhere, but the discrepancy is real and confirmed against the live
  schema, not a guess.

## In scope
- `snowflake_stage_internal.this` (single keystone; standalone — no children)

## 🔑 Required Snowflake Privileges
> ℹ️ Confirmed against the live provider schema (`snowflake_stage_internal`, provider
> v2.18.0): the resource's own Terraform docs page documents argument/attribute shape only — no
> dedicated "required privileges" subsection — consistent with how `terraform-snowflake-database`'s
> and `terraform-snowflake-schema`'s own SCOPE.md files already disclose the same gap for their
> keystones. The privileges below are the least-privilege starting point inferred from Snowflake's
> general stage/object RBAC model, not copied from a Terraform-provider-documented privileges list.
> A human/DBA must verify the exact grant set against the target account before this module is
> applied — this is exactly the kind of privilege-sufficiency question this suite's Testing
> philosophy convention says only a live `plan`/`apply` can actually exercise.
- `CREATE STAGE` on the target schema (`var.schema`, under `var.database`) — to create the keystone
  `snowflake_stage_internal.this`. The executing role must hold this privilege explicitly, or own
  the schema (`OWNERSHIP`).
- `USAGE` on the parent database and schema — the standard Snowflake privilege-hierarchy
  prerequisite to operate within their namespace at all; not stage-specific.
- ⚠️ **Unconfirmed**: whether enabling a directory table (`var.directory.enable = true`) requires
  any privilege beyond `CREATE STAGE`/schema ownership. Live SQL documentation for this provider is
  not consulted for this library (per this suite's documentation-sourcing convention,
  `docs.snowflake.com` is not a source used for this library), and the Terraform provider's own
  resource docs do not enumerate SQL privileges at all. Treat directory-table privilege sufficiency
  as **unverified by this authoring pass** —
  confirm against a real account (or Snowflake's own `CREATE STAGE`/`ALTER STAGE` SQL reference)
  before relying on `CREATE STAGE` alone in a production apply.

## Snowflake Prerequisites
- No preview feature flag required — `snowflake_stage_internal` is a GA (`subcategory: "Stable"`)
  resource as of provider v2.18.0, confirmed directly against the live provider schema during
  initial authoring; it is explicitly the GA/Stable successor to the deprecated, Preview `snowflake_stage`
  resource (see the catalog-fork note in the scaffold). Re-verify if this module is re-authored
  after a future provider bump.
- The parent database (`var.database`) and schema (`var.schema`) must already exist — created by a
  `terraform-snowflake-database` instance and a `terraform-snowflake-schema` instance respectively,
  consumed here by reference only (see "Cross-module reference relationship" above); this module
  never creates or looks up either.
- If `var.file_format.format_name` is set, the referenced `snowflake_file_format` object must
  already exist in the account — that resource is out of this catalog's current scope, so this
  module only accepts the reference string.
- If persistent diffs appear after `terraform import` of an existing internal stage, enable the
  provider's `IMPORT_BOOLEAN_DEFAULT` experimental feature (a **provider-configuration** concern
  set by the caller's root module, never a variable on this module) and reimport. Confirmed via the
  resource's own live docs note (confirmed during initial authoring): *"If you experience persistent diffs after
  importing this resource, enable the `IMPORT_BOOLEAN_DEFAULT` experimental feature and reimport
  the resource for the fix to take effect."* — citing the provider's
  `MIGRATION_GUIDE.md#bugfix-importing-boolean-fields-in-stage-resources` anchor verbatim as
  retrieved; this authoring pass did not separately fetch the full Migration Guide body, only this
  resource-page citation of it.

## Emits
| Output | Description | Consumed by |
|---|---|---|
| `fully_qualified_name` | The stage's fully-qualified identifier | No cataloged consumer yet — a future COPY INTO / external-table / stream-consumption module would be the natural consumer, but none exists in this suite's current module suite table as of this writing |
| `name` | The stage's bare name | Documentation / display only |
| `id` | The stage's Terraform resource id | Import / drift-detection tooling |

## Provider gotchas
- **Temporary stages are session-scoped and not Terraform-manageable.** `SNOWFLAKE_TEMPORARY`-scope
  stages are per-session objects with no persistent identity Terraform could track — not applicable
  to this module, which always creates a permanent stage. Scope note only.
- **`directory.auto_refresh` force-new / alter-on-unset asymmetry**, confirmed against the live
  provider docs' resource-level Note: changing `auto_refresh` from one explicit value to a NEW
  explicit value (e.g. `"true"` -> `"false"`) forces recreation of the whole
  `snowflake_stage_internal.this` resource. Changing it from an explicit value back to *unset*
  does NOT force-new — the provider instead issues an in-place ALTER using only the `enable` value
  from configuration. This is real, documented provider behavior (not a bug in this module) — see
  README §15/§20 before changing an already-set value on a production stage.
- **Encryption drift is invisible to the provider.** Confirmed via the live docs' resource-level
  Note: *"External changes detection on the `encryption` field is not supported because Snowflake
  does not return encryption settings in DESCRIBE or SHOW STAGE output."* A manual change to a
  stage's encryption outside Terraform will never surface as a plan diff.
- **`snowflake_stage_internal` exposes a provider-SDK `timeouts {}` meta-block**
  (`create`/`delete`/`read`/`update` string durations), confirmed present in the live schema — this
  is narrower than this suite's general provider-wide FAQ claim that "the provider does not expose a
  configurable timeout schema." This is the same discrepancy already independently documented in
  `terraform-snowflake-database`'s and `terraform-snowflake-schema`'s own SCOPE.md files for their
  keystone resources, so it is evidently a broader pattern across this generation of the provider's
  resources, not unique to this one. Per this suite's universal-tail rule (`comment` only, never
  `timeouts`), this module deliberately does **not** expose a `timeouts` variable — a caller who
  needs non-default operation timeouts for this resource has no house-provided passthrough in
  v1.0.0. This is a conscious scope decision, not an oversight (see Design decisions), but is
  flagged here as a residual, cross-cutting discrepancy between this suite's FAQ text and this
  generation of the live provider schema, worth a documentation correction in this suite's documentation itself.
- **`show_output.cloud` exists as a nested attribute, correcting an initial-authoring assumption.**
  Initial authoring assumed "`cloud` is NOT exposed on this resource... do not add it as an output,
  unlike the four external variants." Confirmed against the live schema: `cloud` **is** present, but
  only nested inside the resource's `show_output` computed attribute (which mirrors `SHOW STAGES`'
  shared column set across every stage flavor) — it is not a top-level resource attribute. This
  module does not model `show_output` as an output at all (per the scaffold's outputs.tf
  instructions, which specify only `fully_qualified_name`, `name`, and `id`), so this has no
  practical effect on this module's interface, but the record is corrected here: for an internal
  stage, `show_output.cloud` would read back empty/null if a caller ever imports and inspects full
  resource state directly.
- **`stage_type` computed attribute's exact runtime value is not asserted.** Initial authoring
  speculated it "typically reads back as `INTERNAL` or similar." The live schema confirms
  `stage_type` exists as a Read-Only String ("used for checking external changes and recreating the
  resources if needed") but does not enumerate its exact runtime value in the docs retrieved during
  this authoring pass — this module does not hardcode or assert a specific value anywhere,
  consistent with not fabricating an unconfirmed fact.
- **Cannot drop a database/schema with an internal stage's cross-cutting network-policy caveat does
  not apply here** — unlike the database/schema modules, stages are not cited in the provider's
  `unassigning_policies` guide; no equivalent gotcha found for this resource during initial authoring.

## Design decisions
- **Stage definition only — no stream/task/COPY INTO logic.** Per the scaffold's explicit
  instruction and consistent with `terraform-snowflake-masking-policy` /
  `terraform-snowflake-row-access-policy` stopping at definition: this module's job ends at making the
  stage exist with the correct directory/encryption/file-format configuration. Any pipeline that
  loads data through this stage is a separate module's concern, consuming this module's
  `fully_qualified_name`.
- **`directory` defaults to `null`** (house secure default) — a directory table is an additional,
  separately-billed metadata feature; this module never silently enables it.
- **`encryption` defaults to `null`**, asserting no house opinion — internal-stage encryption is
  Snowflake-managed either way (`SNOWFLAKE_FULL` or `SNOWFLAKE_SSE`), so unlike a customer-managed
  external-stage encryption choice, there is no "insecure" default to guard against; asserting an
  opinion here would be noise, per the scaffold's explicit reasoning.
- **`file_format.format_name` is documented as the house-preferred path** over the six inline
  format blocks, keeping this module's own schema focused on referencing an independently governed
  `snowflake_file_format` object — consistent with this suite's general preference for
  reference-based composition over deep inlining. The six inline blocks remain fully modeled (not
  dropped) for the "advanced, less common" one-off case.
- **No `timeouts` variable** — see Provider gotchas above; a deliberate, library-wide consistency
  choice, not an oversight.
- **No credential/account/organization/role variable of any kind** — this resource has no
  `credentials` block at all (nothing to authenticate to; the internal stage lives inside
  Snowflake's own managed storage), unlike the four external-stage variants in this catalog fork.
