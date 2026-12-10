variable "region" {
    description = "Region del AWS"
    type = string
    default = "us-east-1"  
}

variable "AMI" {
    description = "AMI de AWS"
    type = string
    default = "ami-04b938437b69a2c9c"
}

variable "tipo_instancia" {
    description = "Tipo de instancia"
    type = string
    default = "t3.micro"  
}

variable "nombre_llave" {
    description = "Nombre de la llave"
    type = string
    default = "mi-primera-llave-bf"
}

variable "cantidad_instancias" {
    description = "Cantidad de instancias a crear"
    type = number
    default = 3
}

variable "subredes" {
    description = "Subredes de AWS"
    type = list(string)
    default = [ "subnet-0e6a357946cbe2bc6", "subnet-08072d2aaaa7d20a6", "subnet-00fb4ca71a0d8f50e", "subnet-06d7bd9b6a1795f8d", "subnet-0f7592fc1b7954830", "subnet-0e48bfb6e63854fed" ]
}

variable "nombre_estudiante" {
    description = "Nombre del estudiante"
    type = string
    default = "Byron Flores"
}