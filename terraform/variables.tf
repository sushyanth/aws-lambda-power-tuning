variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "us-west-2"
}

variable "function_name" {
  description = "Name of the Lambda function"
  type        = string
  default     = "cpu-intensive-sieve-of-eratosthenes"
}

variable "runtime" {
  description = "Lambda Python runtime"
  type        = string
  default     = "python3.14"
}

variable "memory_size" {
  description = "Initial memory allocation in MB"
  type        = number
  default     = 128
}

variable "timeout" {
  description = "Function timeout in seconds"
  type        = number
  default     = 30
}
