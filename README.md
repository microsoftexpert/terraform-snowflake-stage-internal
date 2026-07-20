# ❄️ Snowflake **Internal Stage** Terraform Module

> Manages a Snowflake internal stage — directory table, encryption, and file-format configuration
> — via `snowflake_stage_internal`, the GA/Stable successor to the deprecated, Preview
> `snowflake_stage` resource, targeting the
> [`snowflakedb/snowflake`](https://registry.terraform.io/providers/snowflakedb/snowflake/latest/docs)
> provider `~> 2.17`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?style=flat-square&logo=terraform)
![Snowflake Provider](https://img.shields.io/badge/snowflake-~%3E2.17-29B5E8?style=flat-square)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB?style=flat-square)
![Module Type](https://img.shields.io/badge/type-standalone-8957E5?style=flat-square)
![Resources](https://img.shields.io/badge/resources-1-2E7D32?style=flat-square)
![Posture](https://img.shields.io/badge/posture-plan--only-11567F?style=flat-square)

## 🧩 Overview

- ❄️ Creates exactly one keystone `snowflake_stage_internal.this` — no children, no cloud
 dependency of any kind. An internal stage's files live in Snowflake-managed storage, so this
 resource has no `url`, no `storage_integration`, and no `credentials` block at all, unlike the
 four external-stage variants in this catalog fork.
- 📁 Directory table (`var.directory`) defaults to `null` — a separately-billed metadata feature
 this module never silently enables.
- 🔒 Encryption (`var.encryption`) defaults to `null`, asserting no house opinion — internal-stage
 encryption is Snowflake-managed either way (`SNOWFLAKE_FULL` or `SNOWFLAKE_SSE`), so there is no
 "insecure" default to guard against.
- 📄 File format (`var.file_format`) supports the house-preferred `format_name` reference to an
 externally-governed `snowflake_file_format` object, or one of six inline format blocks (`csv`,
 `json`, `avro`, `orc`, `parquet`, `xml`) for a one-off format — mutually exclusive, enforced by
 `validation {}` at `terraform validate` time.
- 🚫 Definition only — this module never creates `snowflake_stream_on_table`, `snowflake_task`, or
 `COPY INTO` logic against the stage it defines; a loading/consumption pipeline is a separate
 module's concern.

> 💡 **Why it matters:** A stage module that also tried to own the pipeline that loads through it
> would force every caller into one specific ingestion topology. Keeping this module narrowly
> scoped to the stage object itself — its directory table, its encryption, its file format — means
> it stays reusable under any future COPY INTO, stream, or task module that references it by
> `fully_qualified_name`.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
graph LR
 DB["terraform-snowflake-database (sibling)"]:::neutral
 SCHEMA["terraform-snowflake-schema (sibling)"]:::neutral
 MOD["terraform-snowflake-stage-internal (this module)"]:::accent
 KEY["snowflake_stage_internal.this (keystone)"]:::keystone
 NOCLOUD["No cloud dependency - internal stage uses Snowflake-managed storage"]:::neutral
 FF["snowflake_file_format (optional reference, out of scope)"]:::neutral
 CONSUMER["No cataloged consumer yet - future data-pipeline module"]:::neutral

 DB -->|"fully_qualified_name as database"| MOD
 SCHEMA -->|"bare name as schema"| MOD
 MOD --> KEY
 FF -.->|"format_name reference, optional"| KEY
 KEY -.->|"fully_qualified_name, no consumer cataloged"| CONSUMER
 KEY -.- NOCLOUD

 classDef accent fill:#29B5E8,color:#ffffff,stroke:#0b3d91,stroke-width:1px;
 classDef keystone fill:#11567F,color:#ffffff,stroke:#083250,stroke-width:1px;
 classDef neutral fill:#E8EAED,color:#333333,stroke:#B0B4BA,stroke-width:1px;
```

Validated via the Mermaid Chart MCP (`validate_and_render_mermaid_diagram`) before embedding.
Note the discrete edge labels for `database` vs. `schema`: `var.database` consumes the sibling
database module's `fully_qualified_name` (safe — a top-level database's fully-qualified name
equals its bare name), while `var.schema` consumes the sibling schema module's **bare `name`**,
not its `fully_qualified_name` — see 🔌 Cross-Module Contract below for why these two inputs are
sourced differently even though both are "parent" references.

## 🧬 What this builds

```mermaid
graph TB
 subgraph INPUTS["Inputs - variables.tf"]
 V1["database (string)"]:::neutral
 V2["name (string)"]:::neutral
 V3["schema (string)"]:::neutral
 V4["directory (optional object, default null)"]:::neutral
 V5["encryption (optional object, default null)"]:::neutral
 V6["file_format (optional object, default null)"]:::neutral
 V7["comment (optional string, default null)"]:::neutral
 end

 KEY["snowflake_stage_internal.this - keystone, standalone, no children"]:::keystone

 subgraph OUTPUTS["Outputs - outputs.tf"]
 O1["fully_qualified_name"]:::accent
 O2["name"]:::neutral
 O3["id"]:::neutral
 end

 V1 --> KEY
 V2 --> KEY
 V3 --> KEY
 V4 -->|"renders dynamic directory block"| KEY
 V5 -->|"renders dynamic encryption block"| KEY
 V6 -->|"renders dynamic file_format block"| KEY
 V7 --> KEY
 KEY --> O1
 KEY --> O2
 KEY --> O3

 classDef accent fill:#29B5E8,color:#ffffff,stroke:#0b3d91,stroke-width:1px;
 classDef keystone fill:#11567F,color:#ffffff,stroke:#083250,stroke-width:1px;
 classDef neutral fill:#E8EAED,color:#333333,stroke:#B0B4BA,stroke-width:1px;
```

Validated via the Mermaid Chart MCP before embedding.

**Resource inventory:**

| Resource | Cardinality | Role |
|---|---|---|
| `snowflake_stage_internal.this` | 1 (always) | The keystone internal stage — definition only |

## ✅ Provider / Versions

| Component | Requirement |
|---|---|
| Terraform | `>= 1.12.0` |
| Provider | `snowflakedb/snowflake` `~> 2.17` (resolves to `v2.18.0` as of this module's authoring) |
| Provider block | None — the caller's root module configures `provider "snowflake" {}`, the account identifier, and authentication |

**Schema notes that bite:**

- **`directory.auto_refresh` force-new / alter-on-unset asymmetry.** Changing `auto_refresh` from
 one explicit value to a NEW explicit value (e.g. `"true"` -> `"false"`) forces recreation of the
 whole resource. Changing it from an explicit value back to unset does NOT force-new — the
 provider instead issues an in-place ALTER using only the `enable` value. Real, documented
 provider behavior, confirmed against the live resource docs' own Note.
- **Encryption drift is invisible to the provider.** Confirmed via the live docs: *"External
 changes detection on the `encryption` field is not supported because Snowflake does not return
 encryption settings in DESCRIBE or SHOW STAGE output."*
- **This resource exposes a provider-SDK `timeouts {}` meta-block** (`create`/`delete`/`read`/
 `update`), which is narrower than this suite's general FAQ claim that "the provider does not
 expose a configurable timeout schema" — the same discrepancy independently confirmed in
 `terraform-snowflake-database`'s and `terraform-snowflake-schema`'s own README/SCOPE.md. This module
 deliberately does not expose a `timeouts` variable, per the house universal-tail rule.
- **`show_output.cloud` exists, correcting an authoring-time assumption.** It was assumed this
 resource exposes no `cloud`-shaped attribute at all; the live schema shows `cloud` nested inside
 the computed `show_output` attribute (shared column set with `SHOW STAGES` across every stage
 flavor) — it simply reads back empty/null for an internal stage. This module does not output
 `show_output` at all, so this has no effect on the module's interface.
- **No `credentials`/`storage_integration` field of any kind** — unlike the four external-stage
 variants, an internal stage has no cloud storage location to authenticate to.
- **`stage_type`'s exact runtime value is not asserted anywhere in this module** — it is a
 Read-Only computed attribute confirmed to exist, but its precise string value is not enumerated
 in the docs retrieved during authoring; do not rely on any specific literal for it without
 confirming against a live `plan`/`apply`.

## 🔑 Required Snowflake Privileges

*(sourced from `SCOPE.md`, which this README does not contradict)*

- `CREATE STAGE` on the target schema (`var.schema`, under `var.database`) — to create the
 keystone `snowflake_stage_internal.this`. The executing role must hold this privilege
 explicitly, or own the schema (`OWNERSHIP`).
- `USAGE` on the parent database and schema — the standard Snowflake privilege-hierarchy
 prerequisite to operate within their namespace at all; not stage-specific.
- ⚠️ **Unconfirmed**: whether enabling a directory table (`var.directory.enable = true`) requires
 any privilege beyond `CREATE STAGE`/schema ownership. No docs-enrichment MCP is wired for this
 provider, and the Terraform provider's own resource docs do not enumerate SQL privileges —
 confirm against a real account before relying on `CREATE STAGE` alone in a production apply.

## Snowflake Prerequisites

*(sourced from `SCOPE.md`, which this README does not contradict)*

- No preview feature flag required — `snowflake_stage_internal` is a GA (`"Stable"`) resource as
 of provider `v2.18.0`; it is the GA/Stable successor to the deprecated, Preview
 `snowflake_stage` resource. Re-verify against the live provider schema if this module is re-authored
 after a future provider bump.
- The parent database (`var.database`) and schema (`var.schema`) must already exist — created by a
 `terraform-snowflake-database` instance and a `terraform-snowflake-schema` instance respectively,
 consumed here by reference only; this module never creates or looks up either.
- If `var.file_format.format_name` is set, the referenced `snowflake_file_format` object must
 already exist in the account — that resource is out of this catalog's current scope.
- If persistent diffs appear after `terraform import` of an existing internal stage, enable the
 provider's `IMPORT_BOOLEAN_DEFAULT` experimental feature (a provider-configuration concern, never
 a module variable) and reimport — see the provider's
 `MIGRATION_GUIDE.md#bugfix-importing-boolean-fields-in-stage-resources`.

## 📁 Module Structure

```
terraform-snowflake-stage-internal/
├── providers.tf # required_providers + required_version — no provider {} block
├── variables.tf # deeply-typed variable schema, secure defaults, universal comment tail
├── main.tf # snowflake_stage_internal.this (keystone) — standalone, no children
├── outputs.tf # fully_qualified_name, name, id
├── README.md # this file
├── SCOPE.md # required privileges, prerequisites, gotchas, cross-module reference notes
└── examples/ # runnable example call sites
```

## ⚙️ Quick Start

```hcl
module "raw_ingest_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "RAW_INGEST"
}
```

The caller's root module configures the `snowflake` provider (account identifier, key-pair
authentication, and any role alias) — this module never declares a `provider {}` block, an
account/organization/role variable, or a credential variable. If this stage must be created under
a specific Snowflake role, wire the caller's aliased provider at the module call site:

```hcl
module "raw_ingest_stage" {
  source    = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"
  providers = { snowflake = snowflake.sysadmin }

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "RAW_INGEST"
}
```

## 🔌 Cross-Module Contract

**Consumes:**

| Input | Type | Source module |
|---|---|---|
| `database` | `string` (required, `fully_qualified_name`) | `terraform-snowflake-database` |
| `schema` | `string` (required, **bare `name`** — not `fully_qualified_name`) | `terraform-snowflake-schema` |

⚠️ **`schema` is a deliberate override of the usual "always prefer `fully_qualified_name`"
convention.** `snowflake_stage_internal` takes `database`, `name`, and `schema` as three
independent required string arguments (confirmed by the resource's own import syntax:
`'"<database_name>"."<schema_name>"."<stage_name>"'`, three separately-quoted segments). Passing
`terraform-snowflake-schema`'s `fully_qualified_name` output (the two-part `"<DATABASE>"."<SCHEMA>"`
form) into `var.schema` would submit a malformed schema identifier. See `SCOPE.md`'s "Cross-module
reference relationship" section for the full reasoning — this is flagged there as a residual
documentation gap in `terraform-snowflake-schema`'s own SCOPE.md Emits table, which currently lists
"stage" as a generic consumer of `fully_qualified_name` without this caveat.

**Emits:**

| Output | Description | Consumed by |
|---|---|---|
| `fully_qualified_name` | The stage's fully-qualified identifier | No cataloged consumer yet — a future COPY INTO / external-table / stream-consumption module would be the natural consumer |
| `name` | The stage's bare name | Documentation / display only |
| `id` | The stage's Terraform resource id | Import / drift-detection tooling |

## 📚 Example Library

<details>
<summary><strong>1 · Smallest possible call</strong></summary>

```hcl
module "raw_ingest_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "RAW_INGEST"
}
```

> 💡 Every house-secure default applies: no `directory` block (no directory table billed), no
> `encryption` block (Snowflake's own default applies), no `file_format` block, and `comment` is
> `null`.

</details>

<details>
<summary><strong>2 · Directory table enabled, default auto_refresh</strong></summary>

```hcl
module "cataloged_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "CATALOGED_FILES"

  directory = {
    enable = true
  }
}
```

> ℹ️ `auto_refresh` defaults to `"default"` (the provider's own sentinel meaning "no explicit value
> — fall back to Snowflake's own default"), since only `enable` was supplied.

</details>

<details>
<summary><strong>3 · Directory table with explicit auto_refresh</strong></summary>

```hcl
module "auto_refreshing_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "AUTO_REFRESH_FILES"

  directory = {
    enable       = true
    auto_refresh = "true"
  }
}
```

> ⚠️ **Force-new/permadiff trap.** Changing `auto_refresh` from one explicit value to a *new*
> explicit value (e.g. `"true"` → `"false"`) forces recreation of the entire stage. Changing it
> from an explicit value back to unset (omitting `auto_refresh`) is instead an in-place ALTER
> using only `enable`. Review a real `plan` before changing an already-set value on a production
> stage — see SCOPE.md/README §20.

</details>

<details>
<summary><strong>4 · Encryption: SNOWFLAKE_FULL</strong></summary>

```hcl
module "fully_encrypted_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "FULL_ENCRYPTION"

  encryption = {
    snowflake_full = true
  }
}
```

> ℹ️ Client-side and server-side encryption. The provider cannot detect out-of-band changes to
> this field (Snowflake's `DESCRIBE`/`SHOW STAGE` output does not return encryption settings).

</details>

<details>
<summary><strong>5 · Encryption: SNOWFLAKE_SSE</strong></summary>

```hcl
module "sse_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "SSE_ONLY"

  encryption = {
    snowflake_sse = true
  }
}
```

> ℹ️ Server-side encryption only — a lighter-weight option than `snowflake_full` when
> client-side encryption isn't required.

</details>

<details>
<summary><strong>6 · Invalid: both encryption modes set (rejected at validate)</strong></summary>

```hcl
module "invalid_encryption_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "BROKEN"

  encryption = {
    snowflake_full = true
    snowflake_sse  = true
  }
}
```

> ⚠️ Rejected at `terraform validate`, before any Snowflake API call:
> ```
> Error: Invalid value for variable
>
> on variables.tf line 132:
> 132: variable "encryption" {
>
> encryption: snowflake_full and snowflake_sse are mutually exclusive — set at most one of them to true.
> ```

</details>

<details>
<summary><strong>7 · File format via format_name (house-preferred)</strong></summary>

```hcl
module "csv_format_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "CSV_INGEST"

  file_format = {
    format_name = module.raw_csv_format.fully_qualified_name
  }
}
```

> ℹ️ `snowflake_file_format` is out of this module's scope — it is an independently governed
> object. Referencing it by `fully_qualified_name` keeps this module's own schema small and lets
> many stages share one format definition.

</details>

<details>
<summary><strong>8 · Inline CSV file format (advanced, less common path)</strong></summary>

```hcl
module "inline_csv_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "ONE_OFF_CSV"

  file_format = {
    csv = {
      compression     = "GZIP"
      field_delimiter = "|"
      skip_header     = 1
      null_if         = ["NULL", ""]
      trim_space      = "true"
      encoding        = "UTF8"
    }
  }
}
```

> ⚠️ **Advanced, less common path.** Prefer `format_name` (example 7) referencing a shared,
> independently governed `snowflake_file_format` object whenever more than one stage needs the
> same format. Use an inline block only for a genuine one-off.

</details>

<details>
<summary><strong>9 · Inline JSON file format</strong></summary>

```hcl
module "json_ingest_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "JSON_INGEST"

  file_format = {
    json = {
      compression       = "AUTO"
      strip_outer_array = "true"
      null_if           = ["NULL", ""]
    }
  }
}
```

> ℹ️ Same "advanced path" caveat as example 8 — inline blocks exist for the six format types the
> provider supports (`csv`, `json`, `avro`, `orc`, `parquet`, `xml`); only one may be set per
> stage.

</details>

<details>
<summary><strong>10 · Invalid: two inline file formats set simultaneously (rejected at validate)</strong></summary>

```hcl
module "invalid_file_format_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "BROKEN_FORMAT"

  file_format = {
    csv  = { compression = "GZIP" }
    json = { compression = "AUTO" }
  }
}
```

> ⚠️ Rejected at `terraform validate`:
> ```
> Error: Invalid value for variable
>
> on variables.tf line 189:
> 189: variable "file_format" {
>
> file_format: at most one of format_name, csv, json, avro, orc, parquet, xml may be set — they are mutually exclusive file-format specifications.
> ```

</details>

<details>
<summary><strong>11 · Inline Parquet file format (Iceberg-adjacent ingestion)</strong></summary>

```hcl
module "parquet_ingest_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "PARQUET_INGEST"

  file_format = {
    parquet = {
      compression      = "SNAPPY"
      use_logical_type = "true"
      binary_as_text   = "true"
    }
  }
}
```

> ℹ️ Parquet's `compression` legal-value set (`AUTO`, `LZO`, `SNAPPY`, `NONE`) is distinct from
> `csv`/`json`/`xml`'s set and from `avro`'s set — each is validated against its own enum in
> `variables.tf`, not a shared list.

</details>

<details>
<summary><strong>12 · Fully-loaded stage: directory + encryption + comment</strong></summary>

```hcl
module "complete_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "COMPLETE_STAGE"

  directory = {
    enable       = true
    auto_refresh = "false"
  }

  encryption = {
    snowflake_full = true
  }

  comment = "Fully configured internal stage for the nightly ingestion pipeline"
}
```

> 💡 Mirrors the provider's own "complete resource" documented example — every opt-in feature this
> module supports (directory table, encryption, comment) turned on explicitly, none silently.

</details>

<details>
<summary><strong>13 · Explicit comment only (universal tail)</strong></summary>

```hcl
module "documented_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "DOCUMENTED_STAGE"
  comment  = "Owned by Data Engineering; do not modify without a change ticket"
}
```

> 💡 `comment` is this provider's one universal-tail field — Snowflake has no native free-form
> resource-tagging mechanism analogous to `azurerm`/`aws` tags at the object-metadata level.

</details>

<details>
<summary><strong>🏗️ 14 · End-to-end composition</strong></summary>

Wires a sibling database's and schema's outputs into this module's `database`/`schema` inputs —
the full cross-module chain this module participates in. Note `var.schema` sources the schema
module's **bare `name`** output, not its `fully_qualified_name`, per the Cross-Module Contract
section above.

```hcl
module "raw_db" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-database.git?ref=v1.0.0"

  name = "RAW"
}

module "raw_schema" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-schema.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  name     = "INGEST"
}

module "raw_csv_format" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-file-format.git?ref=v1.0.0"

  database    = module.raw_db.fully_qualified_name
  schema      = module.raw_schema.name
  name        = "STANDARD_CSV"
  type        = "CSV"
  compression = "GZIP"
}

module "raw_ingest_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "RAW_INGEST"

  directory = {
    enable = true
  }

  file_format = {
    format_name = module.raw_csv_format.fully_qualified_name
  }

  comment = "Raw ingestion landing stage — directory table enabled for downstream discovery"
}
```

> ℹ️ `terraform-snowflake-file-format` is referenced here for illustration only — it is not currently
> in this suite's cataloged module suite (see SCOPE.md's "Design decisions"); `format_name` accepts
> any existing `snowflake_file_format` object's `fully_qualified_name`, however it was created.

</details>

## 📥 Inputs

**Grouped summary:**

| Group | Variables |
|---|---|
| Keystone identity | `database`, `name`, `schema` |
| Universal tail | `comment` |
| Directory table | `directory` (optional object, default `null`) |
| Encryption | `encryption` (optional object, default `null`) |
| File format | `file_format` (optional object, default `null`) |

<details>
<summary><strong>Full <code>object</code> schemas</strong></summary>

```hcl
variable "database" {
  type = string # required — parent database's fully_qualified_name
}

variable "name" {
  type = string # required — stage identifier, unique within database+schema
}

variable "schema" {
  type = string # required — BARE schema name (NOT fully_qualified_name — see Cross-Module Contract)
}

variable "comment" {
  type    = string
  default = null
}

variable "directory" {
  type = object({
    enable       = bool                        # required whenever the directory block is present
    auto_refresh = optional(string, "default") # "true" | "false" | "default"
  })
  default = null # house secure default — no directory table unless opted in
}

variable "encryption" {
  type = object({
    snowflake_full = optional(bool, false) # client-side + server-side encryption
    snowflake_sse  = optional(bool, false) # server-side encryption only
  })
  default = null # no house opinion — Snowflake-managed either way

  # validation: at most one of snowflake_full / snowflake_sse may be true
}

variable "file_format" {
  type = object({
    format_name = optional(string, null) # house-preferred: reference an existing snowflake_file_format

    csv     = optional(object({ /* 21 fields — see variables.tf */ }), null)
    json    = optional(object({ /* 16 fields — see variables.tf */ }), null)
    avro    = optional(object({ /* 4 fields — see variables.tf */ }), null)
    orc     = optional(object({ /* 3 fields — see variables.tf */ }), null)
    parquet = optional(object({ /* 7 fields — see variables.tf */ }), null)
    xml     = optional(object({ /* 7 fields — see variables.tf */ }), null)
  })
  default = null # no file_format block — Snowflake's own default applies

  # validation: at most one of format_name/csv/json/avro/orc/parquet/xml may be set
  # validation: every boolean-shaped field within each inline format block is "true"|"false"|"default"
  # validation: compression/binary_format/encoding enums per format type
}
```

See `variables.tf` for the complete, field-by-field schema of each inline `file_format` sub-block
— it is intentionally not fully reproduced here to keep this table readable; every field mirrors
the provider's own nested schema 1:1.

</details>

## 🧾 Outputs

| Output | Description | Sensitive |
|---|---|---|
| `fully_qualified_name` | The stage's fully-qualified identifier — the safe cross-reference | No |
| `name` | The stage's bare name | No |
| `id` | The stage's Terraform resource id | No |

## 🧠 Architecture Notes

- **`main.tf` is a total renderer.** `snowflake_stage_internal.this` sets `database`/`name`/
 `schema`/`comment` as direct pass-throughs, and uses three top-level `dynamic` blocks
 (`directory`, `encryption`, `file_format`) plus six second-level `dynamic` blocks nested inside
 `file_format` (one per inline format type) — there is no business logic beyond rendering
 whichever optional blocks the caller populated.
- **`encryption`'s two nested `dynamic` blocks render truly-empty content `{}` blocks.** Unlike
 most `dynamic` usage in this library, `snowflake_full {}`/`snowflake_sse {}` carry no arguments
 at all — the `for_each` gate (`try(encryption.value.snowflake_full, false) ? [1]: []`) is
 purely a presence toggle, not a value pass-through.
- **`file_format`'s sub-blocks are all `try(x, null) != null ? [x]: []` gated**, so a caller who
 populates `file_format.format_name` alone renders zero inline format `dynamic` blocks, and vice
 versa — the "at most one of seven" validation in `variables.tf` guarantees at most one of these
 seven `for_each` gates is ever non-empty at plan time.
- **`var.schema` is intentionally NOT a `fully_qualified_name`-sourced field**, unlike `var.database`
 — see 🔌 Cross-Module Contract above. Any future maintainer tempted to "fix" this to match the
 house-wide `fully_qualified_name`-preference convention should re-read SCOPE.md's "Cross-module
 reference relationship" section first; doing so would silently break every caller.
- **Secret/sensitive handling:** this module accepts and emits no secret material. It has no
 `credentials` block at all (internal stages have no cloud storage location to authenticate to).

## 🧱 Design Principles

| Concern | Secure default (this module) | Opt-out (caller must be explicit) |
|---|---|---|
| Object comment | `null` (no default disclosure of intent) | Caller sets `comment` explicitly |
| Directory table (`directory`) | `null` — no directory table, no extra metadata billing | Caller sets `directory = { enable = true }` explicitly |
| Encryption (`encryption`) | `null` — no house opinion asserted; Snowflake-managed either way | Caller sets `encryption = { snowflake_full = true }` or `{ snowflake_sse = true }` explicitly |
| File format (`file_format`) | `null` — Snowflake's own default applies | Caller sets `format_name` (preferred) or one inline format block explicitly |
| Grant scope | Not modeled by this module at all | Use `terraform-snowflake-role-grant-bundle` / `terraform-snowflake-database-role-grant-bundle` |
| Loading pipeline (stream/task/COPY INTO) | Not modeled by this module at all — definition only | A future dedicated data-pipeline module |

**Worked example — the empty call:**

```hcl
module "raw_ingest_stage" {
  source = "git::https://github.com/microsoftexpert/terraform-snowflake-stage-internal.git?ref=v1.0.0"

  database = module.raw_db.fully_qualified_name
  schema   = module.raw_schema.name
  name     = "RAW_INGEST"
}
```

produces a stage with no directory table, no explicit encryption opinion, and no file format —
the smallest, cheapest, least-committed stage this module can create. A caller who wants a
directory table, a specific encryption mode, or a specific file format has to type that
explicitly — the diff for any of those choices is always a reviewable, deliberate line, never a
silent default this module chose on the caller's behalf.

**Why this matters operationally:** runs Snowflake across multiple financial-services association
tenants sharing the same account/organization patterns. A directory table is a real, ongoing
metadata-refresh cost; defaulting it off means no association's stage silently accrues that cost
just because a caller omitted the block, and every association that does want directory-based
file discovery has to opt in with a visible, auditable line in its own configuration.

## 🚀 Runbook

```powershell
cd C:\path\to\terraform-snowflake-stage-internal
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the module source to `?ref=v1.0.0`, never a branch — this is a plan-only authoring pipeline;
a human runs `terraform apply` from a governed CI pipeline after review.

## 🧪 Testing

| Check | What it proves | What it does NOT prove |
|---|---|---|
| `terraform init -backend=false` | Provider version resolves against the `~> 2.17` pin; no backend dependency | Nothing about the configuration's correctness |
| `terraform validate` | Type correctness, required-argument presence, HCL syntax, every `validation {}` block's logic — including the `encryption` mutual-exclusivity rejection and the `file_format` at-most-one-of-seven rejection | Privilege sufficiency, whether the parent database/schema/file format actually exist, `DESC`-output-driven permadiffs |
| `terraform fmt -check` | Formatting matches canonical `terraform fmt` output | Nothing semantic |

A real `plan` (or `apply`) against a live Snowflake account is the only way to exercise: whether
the executing role actually holds `CREATE STAGE` on the target schema (and whether a directory
table needs any privilege beyond that — currently unconfirmed, see 🔑 Required Snowflake
Privileges); object-existence dependencies (parent database, schema, referenced file format); and
whether the `directory.auto_refresh` force-new/alter-on-unset behavior documented in this README
matches the exact behavior of the live provider version in use. This library never runs
`plan`/`apply` as part of authoring; that is a human, CI-gated step.

## 💬 Example Output

```
$ terraform output

fully_qualified_name = "\"RAW\".\"INGEST\".\"RAW_INGEST\""
name = "RAW_INGEST"
id = "\"RAW\".\"INGEST\".\"RAW_INGEST\""
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Unexpected recreation after changing `directory.auto_refresh` | Changing an already-set `auto_refresh` to a different explicit value forces resource replacement | If avoiding recreation is required, unset `auto_refresh` instead (falls back to an in-place ALTER using `enable`) and confirm behavior against a live `plan` before applying to a production stage |
| `plan` shows no diff after manually changing a stage's encryption in Snowsight | Provider cannot detect external changes to `encryption` — Snowflake's DESCRIBE/SHOW STAGE output does not return encryption settings | Expected behavior, not a bug; re-apply this module's configuration to restore the intended encryption state |
| Persistent diffs on every `plan` after `terraform import` of an existing internal stage | Known provider import-boolean bug on stage resources | Enable the `IMPORT_BOOLEAN_DEFAULT` experimental feature in the caller's provider configuration and reimport — see `MIGRATION_GUIDE.md#bugfix-importing-boolean-fields-in-stage-resources` |
| `Error:... encryption: snowflake_full and snowflake_sse are mutually exclusive` at `terraform validate` | Both `encryption.snowflake_full` and `encryption.snowflake_sse` set to `true` | Set only one of the two to `true` |
| `Error:... file_format: at most one of format_name, csv, json, avro, orc, parquet, xml may be set` at `terraform validate` | More than one file-format specification populated in a single `file_format` block | Choose exactly one — `format_name` (preferred) or a single inline format sub-block |
| A `file_format` inline sub-block's boolean-shaped field fails `terraform validate` | Value isn't `"true"`, `"false"`, or `"default"` (these fields are provider-typed strings, not native bools) | Use one of the three literal strings, not an HCL `true`/`false` boolean literal |
| Directory-table privilege error at `apply` despite holding `CREATE STAGE` | Directory-table privilege sufficiency beyond `CREATE STAGE` is unconfirmed by this authoring pass (see 🔑 Required Snowflake Privileges) | Confirm the exact additional grant needed against a real account or Snowflake's own SQL reference; escalate to a DBA/Compliance review before applying to a production account |

## 🔗 Related Docs

- Provider resource docs: [`snowflake_stage_internal`](https://registry.terraform.io/providers/snowflakedb/snowflake/latest/docs/resources/stage_internal)
- Sibling modules: `terraform-snowflake-database`, `terraform-snowflake-schema`
- Catalog-fork siblings: `terraform-snowflake-stage-external-s3`, `terraform-snowflake-stage-external-s3-compatible`, `terraform-snowflake-stage-external-azure`, `terraform-snowflake-stage-external-gcs`
- This module's [`SCOPE.md`](./SCOPE.md)
