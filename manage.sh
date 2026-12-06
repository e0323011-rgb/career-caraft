#!/bin/bash
# CareerCraft Docker Build & Deploy Script

set -e

echo "🐳 CareerCraft Docker Management Script"
echo "======================================"

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Functions
build_services() {
    echo -e "${YELLOW}Building all services...${NC}"
    docker compose build --progress=plain
    echo -e "${GREEN}✓ Build complete${NC}"
}

build_backend() {
    echo -e "${YELLOW}Building backend...${NC}"
    docker compose build backend --progress=plain
    echo -e "${GREEN}✓ Backend built${NC}"
}

build_frontend() {
    echo -e "${YELLOW}Building frontend...${NC}"
    docker compose build frontend --progress=plain
    echo -e "${GREEN}✓ Frontend built${NC}"
}

build_ml() {
    echo -e "${YELLOW}Building ML service...${NC}"
    docker compose build ml-service --progress=plain
    echo -e "${GREEN}✓ ML service built${NC}"
}

start_dev() {
    echo -e "${YELLOW}Starting development environment...${NC}"
    docker compose up --pull always
}

start_prod() {
    echo -e "${YELLOW}Starting production environment...${NC}"
    if [ ! -f .env.production ]; then
        echo -e "${RED}Error: .env.production not found${NC}"
        exit 1
    fi
    docker compose -f docker-compose.prod.yml up --pull always -d
    echo -e "${GREEN}✓ Production services started${NC}"
}

stop_services() {
    echo -e "${YELLOW}Stopping all services...${NC}"
    docker compose down
    echo -e "${GREEN}✓ Services stopped${NC}"
}

stop_prod() {
    echo -e "${YELLOW}Stopping production services...${NC}"
    docker compose -f docker-compose.prod.yml down
    echo -e "${GREEN}✓ Production services stopped${NC}"
}

view_logs() {
    echo -e "${YELLOW}Viewing logs for: $1${NC}"
    docker compose logs -f "$1"
}

view_all_logs() {
    echo -e "${YELLOW}Viewing all logs...${NC}"
    docker compose logs -f
}

health_check() {
    echo -e "${YELLOW}Running health checks...${NC}"
    echo ""
    
    echo "Containers:"
    docker compose ps
    echo ""
    
    echo "Checking services health..."
    docker compose exec -T backend curl -s http://localhost:5000/api/health > /dev/null && echo -e "${GREEN}✓ Backend healthy${NC}" || echo -e "${RED}✗ Backend unhealthy${NC}"
    docker compose exec -T ml-service curl -s http://localhost:8001/docs > /dev/null && echo -e "${GREEN}✓ ML Service healthy${NC}" || echo -e "${RED}✗ ML Service unhealthy${NC}"
    docker compose exec -T frontend curl -s http://localhost:3000 > /dev/null && echo -e "${GREEN}✓ Frontend healthy${NC}" || echo -e "${RED}✗ Frontend unhealthy${NC}"
}

cleanup() {
    echo -e "${YELLOW}Cleaning up Docker resources...${NC}"
    docker system prune -f
    echo -e "${GREEN}✓ Cleanup complete${NC}"
}

show_usage() {
    cat << EOF
${GREEN}CareerCraft Docker Commands:${NC}

Build:
  ./manage.sh build              - Build all services
  ./manage.sh build-backend      - Build only backend
  ./manage.sh build-frontend     - Build only frontend
  ./manage.sh build-ml           - Build only ML service

Development:
  ./manage.sh dev                - Start dev environment (with live reload)
  ./manage.sh logs               - View all logs
  ./manage.sh logs backend       - View backend logs
  ./manage.sh logs frontend      - View frontend logs
  ./manage.sh logs ml            - View ML service logs
  ./manage.sh health             - Check service health

Production:
  ./manage.sh prod               - Start production environment
  ./manage.sh stop-prod          - Stop production environment

Maintenance:
  ./manage.sh stop               - Stop all services
  ./manage.sh cleanup            - Prune unused Docker resources
  ./manage.sh help               - Show this help message

${YELLOW}Quick Start:${NC}
  1. ./manage.sh build          - Build all images
  2. ./manage.sh dev            - Start development environment
  3. Open http://localhost:3000 in your browser
EOF
}

# Main script logic
case "${1:-help}" in
    build)
        build_services
        ;;
    build-backend)
        build_backend
        ;;
    build-frontend)
        build_frontend
        ;;
    build-ml)
        build_ml
        ;;
    dev)
        start_dev
        ;;
    prod)
        start_prod
        ;;
    stop)
        stop_services
        ;;
    stop-prod)
        stop_prod
        ;;
    logs)
        if [ -z "$2" ]; then
            view_all_logs
        else
            view_logs "$2"
        fi
        ;;
    health)
        health_check
        ;;
    cleanup)
        cleanup
        ;;
    help)
        show_usage
        ;;
    *)
        echo -e "${RED}Unknown command: $1${NC}"
        show_usage
        exit 1
        ;;
esac
