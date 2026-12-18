variable "api_definition" {
  description = "The json definition of the API"
}

variable "api_name" {}

variable "common_tags" {
  default = {}
}

variable "environment" {}

variable "api_rest_policy" {
  default = ""
}

variable "region" {
  default = "eu-west-2"
}

variable "api_method_settings" {
  type = list(object({
    method_path        = string,
    logging_level      = string,
    metrics_enabled    = bool,
    data_trace_enabled = bool
  }))
  default     = []
  description = "A list of method setting for the API. See here for details logging level settings: https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/api_gateway_method_settings"
}

variable "endpoint_configuration" {
  type = object({
    ip_address_type  = optional(string)
    types            = list(string)
    vpc_endpoint_ids = optional(list(string))
  })
  description = "An endpoint configuration block"
  default = {
    types = []
  }
}

variable "security_policy" {
  description = "See https://docs.aws.amazon.com/apigateway/latest/api/API_CreateRestApi.html#API_CreateRestApi_RequestSyntax"
  type        = string
  default     = null
}

variable "endpoint_access_mode" {
  description = "Valid values are BASIC and STRICT. Only available for REST APIs that use a security_policy value beginning with SecurityPolicy_ and is required when one of those values is configured."
  type        = string
  default     = null

  validation {
    condition     = var.endpoint_access_mode == null || contains(["BASIC", "STRICT"], var.endpoint_access_mode)
    error_message = "Valid values are BASIC and STRICT"
  }
}

