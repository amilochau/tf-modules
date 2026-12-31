# AWS domain

This module provisions AWS domain.

Note that you must register the domain, before using this module.

## DNS records

Records are keyed first by relative hostname (`@` for the domain root), then by uppercase DNS record type. Each hostname/type pair creates one Route 53 record set; put multiple values for that pair in its `records` list.

```hcl
domain_settings = {
  domain_name = "example.com"
  records = {
    "@" = {
      TXT = {
        ttl_seconds = 3600
        records     = ["first-verification=value", "second-verification=value"]
      }
      A = {
        ttl_seconds = 3600
        records     = ["192.0.2.1"]
      }
    }
    "www" = {
      CNAME = {
        ttl_seconds = 3600
        records     = ["example.com"]
      }
    }
  }
}
```

An empty records map is supported. DNS restrictions still apply: a CNAME cannot coexist with other record types at the same hostname.

## Migrating from hostname-only keys

This is a breaking input change: update the caller's variable type to `map(map(object({ ttl_seconds = number, records = list(string) })))` and nest each existing record's settings under its former `type`. Remove the `type` field. Upgrade the module source and caller together; a Git source continues to use its referenced revision until the module change is published and fetched.

Resource keys change from the hostname to `hostname/TYPE`. Add one static `moved` block per existing record in the calling root module, using the full module instance address. For example:

```hcl
moved {
  from = module.domains["example.com"].aws_route53_record.records["@"]
  to   = module.domains["example.com"].aws_route53_record.records["@/A"]
}
```

Terraform cannot generate `moved` blocks dynamically. Each caller must map its actual old hostnames and types; the example assumes the old root record was an A record. Existing `aws-management` migrations are maintained in that repository.

Review the plan against the actual deployed state before applying: existing records and the hosted zone should not be replaced or deleted. Keep the migration blocks for states that have not yet upgraded. Adding a TXT record alone does not require replacing the hosted zone or changing nameservers.
