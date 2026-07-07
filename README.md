# Описание инфраструктуры: Momo Store aka Пельменная №2

## Версии стека:
*   **Kubernetes:** kubeadm v1.35 
*   **Kubernetes Container Runtime:** containerd v1.7.*, image: 3.10.1
*   **Kubernetes CNI:** Calico v3.29.0
*   **Kubernetes Helm:** v3.21.0
*   **Образ Backend:** Golang 1.23-alpine
*   **Образ Frontend:** Node.js 16-alpine / Nginx-alpine
*   **Образ сборки:** Kaniko v1.20.0-debug

## Архитектура:
*   Yandex Cloud разворачивается через Terraform. Terraform State хранится в удаленном S3-бакете.
*   Кластер состоит из 1 Master-узла и 2 Worker-узлов (4 vCPU, 8GB RAM, 30GB Network-HDD) в зоне `ru-central1-a`. Настроен Load Balancer для отказоустойчивого доступа к приложению.
*   Соблюдена структура lint → build → test → release → deploy, все джобы разделены опциональны. Используется встроенный GitLab Container Registry. Образы тегируются. Автоматический деплой инфраструктурных компонентов как Ingress Nginx, Kube-Prometheus-Stack
*   Настроены Liveness и Readiness probes, реализован принцип zero-trust.

## Соответствие требованиям технического задания

*   [x] Приложение доступно (по URL и/или IPv4-адресу) из интернета. (http://130.193.58.195/ (ip-Load Balancer на момент работы))
*   [x] Конвейер успешно проходит все этапы. Образы опубликованы в Container Registry с версионными тегами.
*   [x] Инфраструктура развёрнута, и её состояние полностью соответствует описанию в коде.
*   [x] Реализован полный цикл `lint -> build -> test -> release -> deploy`. Этап test внедрен для обоих компонентов.
*   [x] Приложение работает в кластере с проверками работоспособности.
*   [x] Дашборд отображает метрики приложения (в рамках проекта реализовано публично http://130.193.58.195/grafana (admin:ikiriz))
*   [x] README содержит инструкции по развёртыванию
*  Задачи со звёздочкой:
*   [x] Настроен HPA.
*   [x] Реализован принцип zero-trust
*   [ ] Автоматический откат
*   [ ] Уведомления в Telegram
*   [ ] Генерации Release Notes

## Инструкции по развёртыванию
### 1. Подготовка и Инфраструктура (Terraform)
* ВАЖНО: Убедитесь, что настроен Yandex Cloud (есть сервисный аккаунт, S3-бакет для state), экспортированы переменные `YC_TOKEN`, `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` и сгенерирован SSH-ключ (`~/.ssh/id_rsa`).
Проверьте соответствующую конфигурацию в перед каждым этапом: `#devops/terraform/variables.tf`, `#devops/ansible/inventory_yandex.yaml`, `#devops/ansible/group_vars/yandex_cluster.yml`.
* Инициализируйте и примените конфигурацию. На выходе вы получите IP-адреса нод и Load Balancer.:
```
cd #devops/terraform
terraform init && terraform apply -auto-approve
```
### 2. Настройка кластера K8s (Ansible)
* Примените конфигурацию для инициализации кластера (используйте IP-адреса из предыдущего шага) (ansible):
```
cd #devops/ansible
ansible-playbook -i inventory_yandex.yaml playbooks/k8s-1_klaster_init.yml -e @group_vars/yandex_cluster.yml
```
### 2. Настройка кластера K8s (Ansible)
* Укажите следующие CI/CD Variables в настройках репозитория GitLab (ваш REGISTRY и Мастер-нода):
`HD_REGISTRY`, `HD_REGISTRY_USER`, `HD_REGISTRY_PASSWORD`, `PROD_IP` (IP мастера), `PROD_SSH_PRIVATE_KEY`, `NODE_ENV` = production, `VUE_APP_API_URL` = /bck-api.

* Запуск конвейера:
Пайплайн строго опционален (smart-triggers). Чтобы инициировать полную пересборку образов и деплой приложения с инфраструктурой (Helm), внесите любые изменения (например, случайные числа) в файлы-триггеры:
`#devops/kube/#generating kube changes.txt` `frontend/#generating frontend changes.txt` `backend/#generating backend changes.txt`
Зафиксируйте изменения (git commit) и отправьте в репозиторий (git push). Пайплайн автоматически донастроит кластер и развернет приложение.

# Описание приложения: Momo Store aka Пельменная №2

<img width="900" alt="image" src="https://user-images.githubusercontent.com/9394918/167876466-2c530828-d658-4efe-9064-825626cc6db5.png">

## Frontend

```bash
npm install
NODE_ENV=production VUE_APP_API_URL=http://localhost:8081 npm run serve
```

## Backend

```bash
go run ./cmd/api
go test -v ./... 
```
