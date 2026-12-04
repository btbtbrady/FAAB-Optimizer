variable "aws_region" {
  description = "AWS region where the application will be deployed"
  type        = string
  default     = "us-east-1"
}

variable "app_name" {
  description = "Name of the Elastic Beanstalk application"
  type        = string
  default     = "faab-optimizer"
}

variable "environment_name" {
  description = "Name of the Elastic Beanstalk environment"
  type        = string
  default     = "faab-optimizer-prod"
}

variable "instance_type" {
  description = "EC2 instance type for running the Streamlit app"
  type        = string
  default     = "t3.micro"
}
