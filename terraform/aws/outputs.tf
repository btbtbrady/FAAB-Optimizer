output "aws_application_name" {
  description = "The name of the AWS Elastic Beanstalk application"
  value       = aws_elastic_beanstalk_application.app.name
}

output "aws_endpoint_url" {
  description = "The public URL endpoint for the deployed FAAB Optimizer app"
  value       = aws_elastic_beanstalk_environment.env.endpoint_url
}
