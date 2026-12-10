mock_provider "aws" {
  mock_resource "aws_acm_certificate" {
    defaults = {
      arn = "arn:aws:acm:eu-west-2:123456789012:certificate/test"
    }
  }
}

variables {
  project               = "tdr"
  function              = "example"
  common_tags           = { Project = "tdr" }
  domain_name           = "app.example.com"
  environment           = "mgmt"
  validity_period_hours = 400
}

run "creates_self_signed_certificate" {
  command = apply

  assert {
    condition     = tls_private_key.self_signed.algorithm == "RSA" && tls_private_key.self_signed.rsa_bits == 2048
    error_message = "The certificate must use a 2048-bit RSA key."
  }

  assert {
    condition     = tls_self_signed_cert.self_signed.dns_names == tolist([var.domain_name]) && tls_self_signed_cert.self_signed.subject[0].common_name == var.domain_name
    error_message = "The certificate must include the domain as its common name and DNS subject alternative name."
  }

  assert {
    condition     = tls_self_signed_cert.self_signed.validity_period_hours == 400
    error_message = "The certificate must be valid for the required number of hours."
  }

  assert {
    condition     = aws_acm_certificate.self_signed.tags["Name"] == "tdr-example-mgmt" && aws_acm_certificate.self_signed.tags["Project"] == "tdr"
    error_message = "The certificate must have the expected name and common tags."
  }

  assert {
    condition     = output.certificate_arn == "arn:aws:acm:eu-west-2:123456789012:certificate/test"
    error_message = "The module must expose the imported certificate ARN."
  }
}
