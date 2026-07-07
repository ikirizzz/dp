variable "zone" {
  type        = string
  default     = "ru-central1-a" 
  description = "Зона доступности"
}

variable "image_id" {
  type        = string
  default     = "fd81radk00nmm2jpqh94" 
  description = "ID образа Ubuntu"
}

variable "vpc_cidr" {
  type        = string
  default     = "10.10.10.0/24"
  description = "Блок адресов подсети"
}

variable "k8s_nodes" {
  type = map(object({
    cores  = number
    memory = number
    ip     = string
    d_type = string
    d_size = number
  }))
  default = {
    "vm-m1" = { cores = 4, memory = 8, ip = "10.10.10.10", d_type = "network-hdd", d_size = 30} # Мастер
    "vm-w1" = { cores = 4, memory = 8, ip = "10.10.10.11", d_type = "network-hdd", d_size = 30} # Воркер 1
    "vm-w2" = { cores = 4, memory = 8, ip = "10.10.10.12", d_type = "network-hdd", d_size = 30} # Воркер 2
  }
}

variable "folder_id" {
  type        = string
  description = "ID каталога в облаке"
  default     = "b1gq6c252pjvbmk1v6kh" 
}

