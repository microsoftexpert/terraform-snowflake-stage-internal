output "fully_qualified_name" {
 description = <<-EOT
 The stage's fully-qualified identifier. The safe cross-reference for any future data-pipeline
 module (COPY INTO / external-table / stream consumer) that needs to reference this stage by
 identity — no such consumer module is cataloged in this suite's current module suite as of this
 writing (see SCOPE.md "Emits").
 EOT
 value = snowflake_stage_internal.this.fully_qualified_name
}

output "name" {
 description = "The stage's bare name, as configured. Documentation/display only — use fully_qualified_name for cross-module references."
 value = snowflake_stage_internal.this.name
}

output "id" {
 description = "The stage's Terraform resource id. Useful for import / drift-detection tooling, for parity with terraform-snowflake-database/terraform-snowflake-schema's own outputs."
 value = snowflake_stage_internal.this.id
}
