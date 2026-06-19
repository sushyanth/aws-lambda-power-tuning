output "function_arn" {
  description = "ARN of the deployed Lambda function"
  value       = aws_lambda_function.cpu_intensive.arn
}

output "function_name" {
  description = "Name of the deployed Lambda function"
  value       = aws_lambda_function.cpu_intensive.function_name
}

output "execution_role_arn" {
  description = "ARN of the IAM execution role"
  value       = aws_iam_role.lambda_exec.arn
}
