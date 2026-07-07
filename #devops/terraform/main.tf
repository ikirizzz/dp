terraform {
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = ">= 0.100.0"
    }
  }
  required_version = ">= 1.5"

  backend "s3" {
    endpoint                    = "https://storage.yandexcloud.net"
    bucket                      = "ikiriz-tf-state"
    region                      = "ru-central1"
    key                         = "diploma/terraform.tfstate"
    skip_region_validation      = true
    skip_credentials_validation = true
  }
}

provider "yandex" {
  zone = var.zone
  folder_id = var.folder_id
}

data "yandex_vpc_network" "default_network" {
  name = "default"
}

resource "yandex_vpc_subnet" "k8s_subnet" {
  name           = "k8s-subnet"
  zone           = var.zone
  network_id     = data.yandex_vpc_network.default_network.id
  v4_cidr_blocks = [var.vpc_cidr]
}

resource "yandex_compute_instance" "k8s_nodes" {
  for_each = var.k8s_nodes

  name = each.key
  zone = var.zone

  resources {
    cores  = each.value.cores
    memory = each.value.memory
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    initialize_params {
      image_id = var.image_id
      type     = each.value.d_type
      size     = each.value.d_size
    }
  }

  network_interface {
    subnet_id  = yandex_vpc_subnet.k8s_subnet.id
    nat        = true
    ip_address = each.value.ip
  }

  metadata = {
    ssh-keys = "ubuntu:${file("~/.ssh/id_rsa.pub")}"
  }

  allow_stopping_for_update = true
}


resource "yandex_lb_target_group" "k8s_tg" {
  name = "k8s-target-group"

  dynamic "target" {
    for_each = { for k, v in yandex_compute_instance.k8s_nodes : k => v if startswith(k, "vm-w") }
    content {
      subnet_id = yandex_vpc_subnet.k8s_subnet.id
      address   = target.value.network_interface.0.ip_address
    }
  }
}

resource "yandex_lb_network_load_balancer" "k8s_lb" {
  name = "k8s-load-balancer"

  listener {
    name = "http-listener"
    port = 80
    external_address_spec {
      ip_version = "ipv4"
    }
  }

  attached_target_group {
    target_group_id = yandex_lb_target_group.k8s_tg.id
    healthcheck {
      name = "tcp-healthcheck"
      tcp_options {
        port = 80
      }
    }
  }
}

output "load_balancer_ip" {
  description = "IP-адрес балансировщика для доступа к сайту"
  value       = flatten([for listener in yandex_lb_network_load_balancer.k8s_lb.listener : listener.external_address_spec[*].address])[0]
}

output "external_ips" {
  description = "IP-адреса нод для подключения по SSH"
  value = {
    for k, v in yandex_compute_instance.k8s_nodes : k => v.network_interface.0.nat_ip_address
  }
}
