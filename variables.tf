## ---------------------------------------------------------------------------
## Keystone identity — snowflake_stage_internal.this
## ---------------------------------------------------------------------------

variable "database" {
 type = string
 description = <<-EOT
 The database in which to create the stage. Sourced from a `terraform-snowflake-database`
 instance's `fully_qualified_name` output — for a top-level database that value is identical
 to its bare `name` (a database has no parent scope), so this is a safe, unambiguous reference
 and stays consistent with this suite's cross-cutting "prefer fully_qualified_name" guidance and
 with how `terraform-snowflake-schema`'s own `database` variable is documented. This module never
 creates or looks up the database itself.

 Snowflake identifiers are case-insensitive unless double-quoted at creation; this module
 passes the value through as-is, so an unquoted value is case-folded (uppercased) by Snowflake
 itself, not by this module. Due to a provider technical limitation, avoid the characters `|`,
 `.`, and `"` in this value — they can break fully-qualified identifier parsing.
 EOT

 validation {
 condition = length(trimspace(var.database)) > 0
 error_message = "database must be a non-empty string (the owning database's fully_qualified_name)."
 }
}

variable "name" {
 type = string
 description = <<-EOT
 Identifier for the stage; must be unique for the database and schema in which the stage is
 created. Snowflake identifiers are case-insensitive unless double-quoted at creation — this
 module passes the value through as-is, so an unquoted value is case-folded (uppercased) by
 Snowflake itself. Confirm the resulting case in `fully_qualified_name` before assuming a
 bare-name match during import. Due to a provider technical limitation, avoid the characters
 `|`, `.`, and `"` in this value.
 EOT

 validation {
 condition = length(trimspace(var.name)) > 0
 error_message = "name must be a non-empty string."
 }
}

variable "schema" {
 type = string
 description = <<-EOT
 The schema in which to create the stage, as a BARE, unqualified schema name — NOT the
 two-part `"<DATABASE>"."<SCHEMA>"` fully_qualified_name form.

 ⚠️ Cross-module contract override, confirmed against the live `snowflake_stage_internal`
 schema: `database`, `name`, and `schema` are three independent required top-level string
 arguments (not one combined identifier), and the resource's own documented import syntax is
 `terraform import snowflake_stage_internal.example '"<database_name>"."<schema_name>"."<stage_name>"'`
 — three separately-quoted segments assembled from the three discrete fields. This confirms the
 `schema` argument wants the schema's bare name, not a pre-qualified two-part string.

 Source this from a `terraform-snowflake-schema` instance's `name` output, NOT its
 `fully_qualified_name` output — passing the schema module's `fully_qualified_name` here would
 submit a malformed schema identifier (`"<DATABASE>"."<SCHEMA>"` where Snowflake expects just
 `<SCHEMA>`). This is a deliberate, evidence-based override of this library's usual "always
 prefer fully_qualified_name" cross-cutting guidance for this one field only — see SCOPE.md's
 Provider gotchas for the full reasoning, since `terraform-snowflake-schema`'s own SCOPE.md
 Emits table currently lists "stage" as a generic consumer of its `fully_qualified_name` output
 without this caveat.

 Due to a provider technical limitation, avoid the characters `|`, `.`, and `"` in this value.
 EOT

 validation {
 condition = length(trimspace(var.schema)) > 0
 error_message = "schema must be a non-empty string (the bare, unqualified schema name — not a two-part fully_qualified_name)."
 }
}

## ---------------------------------------------------------------------------
## Directory table — off by default (secure/inert default; opt-in metadata feature)
## ---------------------------------------------------------------------------

variable "directory" {
 type = object({
 enable = bool
 auto_refresh = optional(string, "default")
 })
 description = <<-EOT
 Directory table configuration. Directory tables catalog staged files in cloud storage and are
 an additional, separately-billed metadata feature. Defaults to `null` (no `directory` block at
 all — house secure default; a caller opts into directory tables explicitly by supplying at
 least `{ enable = true }`. This module never silently enables a directory table.

 - `enable` (required bool) — whether to enable a directory table on this internal stage. Must
 be set explicitly whenever the `directory` block itself is present (the provider requires
 it whenever the block appears at all).
 - `auto_refresh` (optional string, default `"default"`) — whether Snowflake automatically
 refreshes the directory table metadata when new/updated files land on the stage. Legal
 values: `"true"`, `"false"`, `"default"`. `"default"` is the string sentinel the provider
 uses to mean "no explicit value set in configuration — fall back to Snowflake's own
 default"; it is not a value Snowflake itself stores, and is this module's neutral,
 non-opinionated default. Note: the live provider docs describe this field's type/default
 sentinel identically to every other boolean-as-string field on this resource, but do not
 restate the "Available options are: true or false" sentence verbatim for this specific
 field the way they do for the file_format sub-block fields below — the three-value
 enumeration here is inferred from the identical pattern used everywhere else on this
 resource, not from an explicit standalone enumeration for this field. Re-verify against a
 future provider docs pull if this causes an unexpected rejection.

 ⚠️ FORCE-NEW / PERMADIFF TRAP (confirmed against the live provider docs' resource-level Note):
 changing `auto_refresh` from one explicit value to a NEW explicit value (e.g. `"true"` ->
 `"false"`) forces recreation of the entire `snowflake_stage_internal.this` resource. But
 changing `auto_refresh` from an explicit value back to unset (omitting it, which resolves to
 `"default"`) does NOT force-new — instead the provider issues an in-place ALTER using only the
 `enable` value from configuration. This asymmetry is documented provider behavior, not a bug
 in this module. See README §15/§20 before changing an already-set `auto_refresh` value on a
 production stage.

 Example:
 directory = { enable = true }
 directory = { enable = true, auto_refresh = "true" }
 EOT
 default = null

 validation {
 condition = var.directory == null || contains(["true", "false", "default"], var.directory.auto_refresh)
 error_message = "directory.auto_refresh must be one of: \"true\", \"false\", \"default\" (or omit auto_refresh entirely, which defaults to \"default\")."
 }
}

## ---------------------------------------------------------------------------
## Encryption — Snowflake-managed either way; no default asserted (no "insecure" choice to guard)
## ---------------------------------------------------------------------------

variable "encryption" {
 type = object({
 snowflake_full = optional(bool, false)
 snowflake_sse = optional(bool, false)
 })
 description = <<-EOT
 Encryption settings for the internal stage. Defaults to `null` (no `encryption` block at all —
 Snowflake applies its own default). Internal-stage encryption is Snowflake-managed either way
 (SNOWFLAKE_FULL or SNOWFLAKE_SSE) — there is no "insecure" default to guard against the way
 there is for a customer-managed-key external-stage encryption choice, so this module asserting
 an opinion here would just be noise.

 The underlying provider schema renders one of two truly-empty nested blocks
 (`snowflake_full {}` or `snowflake_sse {}`, mutually exclusive, neither carrying any nested
 arguments) rather than a scalar enum — this module models that as two boolean presence flags
 and renders whichever is `true` as the corresponding empty block in `main.tf`.

 - `snowflake_full` (optional bool, default `false`) — client-side and server-side encryption.
 - `snowflake_sse` (optional bool, default `false`) — server-side encryption only.

 Exactly one of the two may be `true`; setting both `true` simultaneously is rejected at
 `terraform validate`, before any Snowflake API call.

 ℹ️ Confirmed against the live provider docs: the provider does not detect external (out-of-band)
 changes to this field, because Snowflake's `DESCRIBE`/`SHOW STAGE` output does not return
 encryption settings — a manual change to a stage's encryption outside Terraform will not
 surface as a plan diff.

 Example:
 encryption = { snowflake_full = true }
 EOT
 default = null

 validation {
 condition = var.encryption == null || !(var.encryption.snowflake_full && var.encryption.snowflake_sse)
 error_message = "encryption: snowflake_full and snowflake_sse are mutually exclusive — set at most one of them to true."
 }
}

## ---------------------------------------------------------------------------
## File format — reference an existing snowflake_file_format (preferred) or one inline format block
## ---------------------------------------------------------------------------

variable "file_format" {
 type = object({
 format_name = optional(string, null)

 csv = optional(object({
 binary_format = optional(string, null)
 compression = optional(string, null)
 date_format = optional(string, null)
 empty_field_as_null = optional(string, "default")
 encoding = optional(string, null)
 error_on_column_count_mismatch = optional(string, "default")
 escape = optional(string, null)
 escape_unenclosed_field = optional(string, null)
 field_delimiter = optional(string, null)
 field_optionally_enclosed_by = optional(string, null)
 file_extension = optional(string, null)
 multi_line = optional(string, "default")
 null_if = optional(list(string), null)
 parse_header = optional(string, "default")
 record_delimiter = optional(string, null)
 replace_invalid_characters = optional(string, "default")
 skip_blank_lines = optional(string, "default")
 skip_byte_order_mark = optional(string, "default")
 skip_header = optional(number, null)
 time_format = optional(string, null)
 timestamp_format = optional(string, null)
 trim_space = optional(string, "default")
 }), null)

 json = optional(object({
 allow_duplicate = optional(string, "default")
 binary_format = optional(string, null)
 compression = optional(string, null)
 date_format = optional(string, null)
 enable_octal = optional(string, "default")
 file_extension = optional(string, null)
 ignore_utf8_errors = optional(string, "default")
 multi_line = optional(string, "default")
 null_if = optional(list(string), null)
 replace_invalid_characters = optional(string, "default")
 skip_byte_order_mark = optional(string, "default")
 strip_null_values = optional(string, "default")
 strip_outer_array = optional(string, "default")
 time_format = optional(string, null)
 timestamp_format = optional(string, null)
 trim_space = optional(string, "default")
 }), null)

 avro = optional(object({
 compression = optional(string, null)
 null_if = optional(list(string), null)
 replace_invalid_characters = optional(string, "default")
 trim_space = optional(string, "default")
 }), null)

 orc = optional(object({
 null_if = optional(list(string), null)
 replace_invalid_characters = optional(string, "default")
 trim_space = optional(string, "default")
 }), null)

 parquet = optional(object({
 binary_as_text = optional(string, "default")
 compression = optional(string, null)
 null_if = optional(list(string), null)
 replace_invalid_characters = optional(string, "default")
 trim_space = optional(string, "default")
 use_logical_type = optional(string, "default")
 use_vectorized_scanner = optional(string, "default")
 }), null)

 xml = optional(object({
 compression = optional(string, null)
 disable_auto_convert = optional(string, "default")
 ignore_utf8_errors = optional(string, "default")
 preserve_space = optional(string, "default")
 replace_invalid_characters = optional(string, "default")
 skip_byte_order_mark = optional(string, "default")
 strip_outer_element = optional(string, "default")
 }), null)
 })

 description = <<-EOT
 File format specification for the stage. Defaults to `null` (no `file_format` block — Snowflake
 applies its own default, effectively CSV with all-default options, when files are staged
 without an explicit format).

 Exactly one of the following seven may be set (enforced by `validation {}` below, a real
 "at most one of seven" constraint the type system alone cannot express):

 - `format_name` (optional string) — **house-preferred, primary path.** Fully-qualified name of
 an existing, independently-governed `snowflake_file_format` object (e.g.
 `module.my_file_format.fully_qualified_name`). That resource is out of this module's scope —
 referencing it by name keeps this module's own schema small and reusable, consistent with
 this suite's general preference for reference-based composition over deep inlining.
 - `csv` / `json` / `avro` / `orc` / `parquet` / `xml` (optional objects) — **advanced, less
 common path**: one inline, unnamed format block for a caller who genuinely needs a one-off
 format not backed by a shared `snowflake_file_format` object. Each mirrors the provider's own
 nested schema for that format type field-for-field (verified against the live provider schema,
 provider v2.18.0).

 Boolean-shaped fields inside every inline format sub-block (e.g. `trim_space`,
 `replace_invalid_characters`) are modeled as `string`, not `bool` — the provider itself types
 them as a string with legal values `"true"` / `"false"` / `"default"` (`"default"` meaning
 "unset in configuration, fall back to the Snowflake-side default"), and this module passes that
 through as-is rather than reinterpreting it, since — unlike `terraform-snowflake-schema`'s
 `with_managed_access`/`is_transient` fields — these are deeply nested, high-cardinality,
 rarely-overridden fields where converting every one to a house-native `bool` would add
 significant schema surface for little practical benefit. `skip_header` (csv only) is a real
 `number`; `null_if` (every format) is a real `list(string)`.

 Example (house-preferred):
 file_format = { format_name = module.raw_ingest_csv_format.fully_qualified_name }

 Example (advanced, inline):
 file_format = {
 csv = {
 compression = "GZIP"
 field_delimiter = "|"
 skip_header = 1
 null_if = ["NULL", ""]
 }
 }
 EOT
 default = null

 # ---- at-most-one-of-seven -------------------------------------------------
 validation {
 condition = var.file_format == null ? true: (length([
 for x in [
 var.file_format.format_name,
 var.file_format.csv,
 var.file_format.json,
 var.file_format.avro,
 var.file_format.orc,
 var.file_format.parquet,
 var.file_format.xml,
 ]: x if x != null
 ]) <= 1)
 error_message = "file_format: at most one of format_name, csv, json, avro, orc, parquet, xml may be set — they are mutually exclusive file-format specifications."
 }

 # ---- boolean-sentinel fields must be "true" | "false" | "default" per format block ----
 validation {
 condition = var.file_format == null || var.file_format.csv == null ? true: alltrue([
 for v in [
 var.file_format.csv.empty_field_as_null,
 var.file_format.csv.error_on_column_count_mismatch,
 var.file_format.csv.multi_line,
 var.file_format.csv.parse_header,
 var.file_format.csv.replace_invalid_characters,
 var.file_format.csv.skip_blank_lines,
 var.file_format.csv.skip_byte_order_mark,
 var.file_format.csv.trim_space,
 ]: contains(["true", "false", "default"], v)
 ])
 error_message = "file_format.csv: empty_field_as_null, error_on_column_count_mismatch, multi_line, parse_header, replace_invalid_characters, skip_blank_lines, skip_byte_order_mark, and trim_space must each be \"true\", \"false\", or \"default\"."
 }

 validation {
 condition = var.file_format == null || var.file_format.json == null ? true: alltrue([
 for v in [
 var.file_format.json.allow_duplicate,
 var.file_format.json.enable_octal,
 var.file_format.json.ignore_utf8_errors,
 var.file_format.json.multi_line,
 var.file_format.json.replace_invalid_characters,
 var.file_format.json.skip_byte_order_mark,
 var.file_format.json.strip_null_values,
 var.file_format.json.strip_outer_array,
 var.file_format.json.trim_space,
 ]: contains(["true", "false", "default"], v)
 ])
 error_message = "file_format.json: allow_duplicate, enable_octal, ignore_utf8_errors, multi_line, replace_invalid_characters, skip_byte_order_mark, strip_null_values, strip_outer_array, and trim_space must each be \"true\", \"false\", or \"default\"."
 }

 validation {
 condition = var.file_format == null || var.file_format.avro == null ? true: alltrue([
 for v in [
 var.file_format.avro.replace_invalid_characters,
 var.file_format.avro.trim_space,
 ]: contains(["true", "false", "default"], v)
 ])
 error_message = "file_format.avro: replace_invalid_characters and trim_space must each be \"true\", \"false\", or \"default\"."
 }

 validation {
 condition = var.file_format == null || var.file_format.orc == null ? true: alltrue([
 for v in [
 var.file_format.orc.replace_invalid_characters,
 var.file_format.orc.trim_space,
 ]: contains(["true", "false", "default"], v)
 ])
 error_message = "file_format.orc: replace_invalid_characters and trim_space must each be \"true\", \"false\", or \"default\"."
 }

 validation {
 condition = var.file_format == null || var.file_format.parquet == null ? true: alltrue([
 for v in [
 var.file_format.parquet.binary_as_text,
 var.file_format.parquet.replace_invalid_characters,
 var.file_format.parquet.trim_space,
 var.file_format.parquet.use_logical_type,
 var.file_format.parquet.use_vectorized_scanner,
 ]: contains(["true", "false", "default"], v)
 ])
 error_message = "file_format.parquet: binary_as_text, replace_invalid_characters, trim_space, use_logical_type, and use_vectorized_scanner must each be \"true\", \"false\", or \"default\"."
 }

 validation {
 condition = var.file_format == null || var.file_format.xml == null ? true: alltrue([
 for v in [
 var.file_format.xml.disable_auto_convert,
 var.file_format.xml.ignore_utf8_errors,
 var.file_format.xml.preserve_space,
 var.file_format.xml.replace_invalid_characters,
 var.file_format.xml.skip_byte_order_mark,
 var.file_format.xml.strip_outer_element,
 ]: contains(["true", "false", "default"], v)
 ])
 error_message = "file_format.xml: disable_auto_convert, ignore_utf8_errors, preserve_space, replace_invalid_characters, skip_byte_order_mark, and strip_outer_element must each be \"true\", \"false\", or \"default\"."
 }

 # ---- closed enums: compression (three distinct legal-value sets across formats) ----
 validation {
 condition = alltrue([
 for v in [
 try(var.file_format.csv.compression, null),
 try(var.file_format.json.compression, null),
 try(var.file_format.xml.compression, null),
 ]: v == null || contains(["AUTO", "GZIP", "BZ2", "BROTLI", "ZSTD", "DEFLATE", "RAW_DEFLATE", "NONE"], v)
 ])
 error_message = "file_format.{csv,json,xml}.compression must be null or one of: AUTO, GZIP, BZ2, BROTLI, ZSTD, DEFLATE, RAW_DEFLATE, NONE."
 }

 validation {
 condition = try(var.file_format.avro.compression, null) == null || contains(["AUTO", "GZIP", "BROTLI", "ZSTD", "DEFLATE", "RAW_DEFLATE", "NONE"], var.file_format.avro.compression)
 error_message = "file_format.avro.compression must be null or one of: AUTO, GZIP, BROTLI, ZSTD, DEFLATE, RAW_DEFLATE, NONE (note: no BZ2, unlike csv/json/xml)."
 }

 validation {
 condition = try(var.file_format.parquet.compression, null) == null || contains(["AUTO", "LZO", "SNAPPY", "NONE"], var.file_format.parquet.compression)
 error_message = "file_format.parquet.compression must be null or one of: AUTO, LZO, SNAPPY, NONE (a distinct, smaller set than csv/json/xml/avro)."
 }

 # ---- closed enum: binary_format (csv, json only) ----
 validation {
 condition = alltrue([
 for v in [
 try(var.file_format.csv.binary_format, null),
 try(var.file_format.json.binary_format, null),
 ]: v == null || contains(["HEX", "BASE64", "UTF8"], v)
 ])
 error_message = "file_format.{csv,json}.binary_format must be null or one of: HEX, BASE64, UTF8."
 }

 # ---- closed enum: encoding (csv only) ----
 validation {
 condition = try(var.file_format.csv.encoding, null) == null || contains([
 "BIG5", "EUCJP", "EUCKR", "GB18030", "IBM420", "IBM424", "ISO2022CN", "ISO2022JP",
 "ISO2022KR", "ISO88591", "ISO88592", "ISO88595", "ISO88596", "ISO88597", "ISO88598",
 "ISO88599", "ISO885915", "KOI8R", "SHIFTJIS", "UTF8", "UTF16", "UTF16BE", "UTF16LE",
 "UTF32", "UTF32BE", "UTF32LE", "WINDOWS1250", "WINDOWS1251", "WINDOWS1252", "WINDOWS1253",
 "WINDOWS1254", "WINDOWS1255", "WINDOWS1256"
 ], var.file_format.csv.encoding)
 error_message = "file_format.csv.encoding must be null or one of the provider's documented charset values (see variable description / provider docs for the full list)."
 }
}

## ---------------------------------------------------------------------------
## Universal tail
## ---------------------------------------------------------------------------

variable "comment" {
 type = string
 description = <<-EOT
 Optional free-text comment attached to the stage. Snowflake surfaces this in
 `DESCRIBE`/`SHOW` output and the Snowsight UI. Does not affect object behavior. Defaults to
 `null` (house secure default — no default disclosure of intent in `comment`); the caller sets
 this explicitly.
 EOT
 default = null
}
