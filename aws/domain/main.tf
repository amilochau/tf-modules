terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.75.0, < 6.0.0"
    }
  }

  required_version = ">= 1.9.8, < 2.0.0"
}

resource "aws_route53_zone" "route53_zone" {
  name          = var.domain_settings.domain_name
  comment       = var.domain_settings.domain_description
  force_destroy = var.context.temporary
}

locals {
  records = merge({}, [
    for name, types in var.domain_settings.records : {
      for type, settings in types : "${name}/${type}" => {
        name        = name
        type        = type
        ttl_seconds = settings.ttl_seconds
        records     = settings.records
      }
    }
  ]...)
}

resource "aws_route53_record" "records" {
  for_each = local.records

  zone_id = aws_route53_zone.route53_zone.zone_id
  name    = each.value.name == "@" ? var.domain_settings.domain_name : "${each.value.name}.${var.domain_settings.domain_name}"
  type    = each.value.type
  ttl     = each.value.ttl_seconds
  records = each.value.records
}
