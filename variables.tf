variable "folder_id" {
  type        = string
  description = "ID учебного каталога Yandex Cloud"
}

variable "zone" {
  type        = string
  description = "Зона доступности ВМ и подсети"
  default     = "ru-central1-d"
}

variable "prefix" {
  type        = string
  description = "Префикс имён ресурсов Yandex Cloud"
  default     = "vvot21-cw02"
}

variable "domain" {
  type        = string
  description = "Домен Nextcloud без завершающей точки"
  default     = "files.vvot21.itiscl.ru"

  validation {
    condition     = can(regex("^files\\.vvot[0-9]{2}\\.itiscl\\.ru$", var.domain))
    error_message = "Домен должен иметь формат files.vvotNN.itiscl.ru."
  }
}

variable "pub-key" {
  type        = string
  description = "Путь к публичному ключу SSH пользователя ubuntu"
  default     = "~/.ssh/id_ed25519.pub"
}

locals {
  folder_id     = var.folder_id
  zone          = var.zone
  prefix        = var.prefix
  domain        = var.domain
  pub-key       = var.pub-key
  dns_zone_name = split(".", local.domain)[1]
  subnet_cidr   = "10.77.21.0/24"
}
