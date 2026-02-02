# Colors for output
GREEN = \033[0;32m
YELLOW = \033[0;33m
RED = \033[0;31m
NC = \033[0m # No Color

# Variables
COMPOSE_FILE = srcs/docker-compose.yml
DATA_PATH = /home/$(USER)/data
DOCKER_COMPOSE = docker compose -f $(COMPOSE_FILE)

# Default target
all: setup build up

# Create necessary directories
setup:
	@echo "$(YELLOW)Creating data directories...$(NC)"
	@mkdir -p $(DATA_PATH)/wordpress
	@mkdir -p $(DATA_PATH)/mariadb
	@echo "$(GREEN)Data directories created at $(DATA_PATH)$(NC)"

# Build Docker images
build:
	@echo "$(YELLOW)Building Docker images...$(NC)"
	@$(DOCKER_COMPOSE) build
	@echo "$(GREEN)Build complete!$(NC)"

# Start containers in detached mode
up:
	@echo "$(YELLOW)Starting containers...$(NC)"
	@$(DOCKER_COMPOSE) up -d
	@echo "$(GREEN)Containers started!$(NC)"
	@echo "$(GREEN)Access your site at: https://$(USER).42.fr$(NC)"

# Stop containers
down:
	@echo "$(YELLOW)Stopping containers...$(NC)"
	@$(DOCKER_COMPOSE) down
	@echo "$(GREEN)Containers stopped!$(NC)"

# Stop and remove containers, networks, and volumes
clean:
	@echo "$(RED)Cleaning up containers, networks, and volumes...$(NC)"
	@$(DOCKER_COMPOSE) down -v --rmi all --remove-orphans 2>/dev/null || true
	@echo "$(GREEN)Cleanup complete!$(NC)"

# Full cleanup including data - complete reset
fclean:
	@echo "$(RED)=== FULL RESET ===$(NC)"
	@echo "$(RED)Stopping all containers...$(NC)"
	@$(DOCKER_COMPOSE) down -v --remove-orphans 2>/dev/null || true
	@docker stop nginx wordpress mariadb 2>/dev/null || true
	@echo "$(RED)Removing all project containers...$(NC)"
	@docker rm -f nginx wordpress mariadb 2>/dev/null || true
	@echo "$(RED)Removing all project images...$(NC)"
	@docker rmi -f nginx wordpress mariadb 2>/dev/null || true
	@echo "$(RED)Removing all project volumes...$(NC)"
	@docker volume rm srcs_wordpress_data srcs_mariadb_data 2>/dev/null || true
	@docker volume rm $$(docker volume ls -q 2>/dev/null) 2>/dev/null || true
	@echo "$(RED)Removing data directories...$(NC)"
	@sudo rm -rf $(DATA_PATH)/wordpress/* 2>/dev/null || true
	@sudo rm -rf $(DATA_PATH)/mariadb/* 2>/dev/null || true
	@sudo rm -rf $(DATA_PATH)/wordpress 2>/dev/null || true
	@sudo rm -rf $(DATA_PATH)/mariadb 2>/dev/null || true
	@echo "$(RED)Removing Docker cache...$(NC)"
	@docker system prune -af 2>/dev/null || true
	@docker builder prune -af 2>/dev/null || true
	@echo "$(GREEN)Full reset complete! Ready for fresh build with new credentials.$(NC)"

# Rebuild everything from scratch with fresh credentials
re: fclean
	@echo "$(YELLOW)=== REBUILDING WITH FRESH CREDENTIALS ===$(NC)"
	@echo "$(YELLOW)Creating data directories...$(NC)"
	@mkdir -p $(DATA_PATH)/wordpress
	@mkdir -p $(DATA_PATH)/mariadb
	@echo "$(YELLOW)Building images without cache...$(NC)"
	@$(DOCKER_COMPOSE) build --no-cache
	@echo "$(YELLOW)Starting containers...$(NC)"
	@$(DOCKER_COMPOSE) up -d
	@echo "$(GREEN)=== REBUILD COMPLETE ===$(NC)"
	@echo "$(GREEN)Access your site at: https://$(USER).42.fr$(NC)"
	@echo "$(YELLOW)Wait 60 seconds for WordPress to initialize...$(NC)"

# Show container status
status:
	@echo "$(YELLOW)Container Status:$(NC)"
	@$(DOCKER_COMPOSE) ps

# Show container logs
logs:
	@$(DOCKER_COMPOSE) logs -f

# Show logs for specific service (usage: make log-nginx)
log-%:
	@$(DOCKER_COMPOSE) logs -f $*

# Enter container shell (usage: make shell-nginx)
shell-%:
	@docker exec -it $* /bin/bash

# Restart a specific service (usage: make restart-nginx)
restart-%:
	@$(DOCKER_COMPOSE) restart $*

# Show help
help:
	@echo "$(GREEN)Available commands:$(NC)"
	@echo "  make          - Setup, build, and start all containers"
	@echo "  make setup    - Create data directories"
	@echo "  make build    - Build Docker images"
	@echo "  make up       - Start containers"
	@echo "  make down     - Stop containers"
	@echo "  make clean    - Remove containers, networks, and volumes"
	@echo "  make fclean   - Full cleanup including data"
	@echo "  make re       - Rebuild everything from scratch with fresh credentials"
	@echo "  make status   - Show container status"
	@echo "  make logs     - Show all container logs"
	@echo "  make log-<service>    - Show logs for specific service"
	@echo "  make shell-<service>  - Enter container shell"
	@echo "  make restart-<service> - Restart specific service"

.PHONY: all setup build up down clean fclean re status logs help
