#!/usr/bin/env pwsh
# CareerCraft Docker Build & Deploy Script for Windows

param(
    [string]$Command = "help",
    [string]$Service = ""
)

$ErrorActionPreference = "Stop"

# Functions
function Build-Services {
    Write-Host "🐳 Building all services..." -ForegroundColor Yellow
    docker compose build --progress=plain
    Write-Host "✓ Build complete" -ForegroundColor Green
}

function Build-Backend {
    Write-Host "🐳 Building backend..." -ForegroundColor Yellow
    docker compose build backend --progress=plain
    Write-Host "✓ Backend built" -ForegroundColor Green
}

function Build-Frontend {
    Write-Host "🐳 Building frontend..." -ForegroundColor Yellow
    docker compose build frontend --progress=plain
    Write-Host "✓ Frontend built" -ForegroundColor Green
}

function Build-ML {
    Write-Host "🐳 Building ML service..." -ForegroundColor Yellow
    docker compose build ml-service --progress=plain
    Write-Host "✓ ML service built" -ForegroundColor Green
}

function Start-Dev {
    Write-Host "🐳 Starting development environment..." -ForegroundColor Yellow
    docker compose up --pull always
}

function Start-Prod {
    Write-Host "🐳 Starting production environment..." -ForegroundColor Yellow
    if (-not (Test-Path ".env.production")) {
        Write-Host "✗ Error: .env.production not found" -ForegroundColor Red
        exit 1
    }
    docker compose -f docker-compose.prod.yml up --pull always -d
    Write-Host "✓ Production services started" -ForegroundColor Green
}

function Stop-Services {
    Write-Host "🐳 Stopping all services..." -ForegroundColor Yellow
    docker compose down
    Write-Host "✓ Services stopped" -ForegroundColor Green
}

function Stop-Prod {
    Write-Host "🐳 Stopping production services..." -ForegroundColor Yellow
    docker compose -f docker-compose.prod.yml down
    Write-Host "✓ Production services stopped" -ForegroundColor Green
}

function View-Logs {
    param([string]$ServiceName)
    
    Write-Host "🐳 Viewing logs for: $ServiceName" -ForegroundColor Yellow
    docker compose logs -f $ServiceName
}

function View-AllLogs {
    Write-Host "🐳 Viewing all logs..." -ForegroundColor Yellow
    docker compose logs -f
}

function Health-Check {
    Write-Host "🐳 Running health checks..." -ForegroundColor Yellow
    Write-Host ""
    
    Write-Host "Containers:" -ForegroundColor Cyan
    docker compose ps
    Write-Host ""
    
    Write-Host "Checking services health..." -ForegroundColor Cyan
    
    try {
        $result = docker compose exec -T backend curl -s http://localhost:5000/api/health
        Write-Host "✓ Backend healthy" -ForegroundColor Green
    } catch {
        Write-Host "✗ Backend unhealthy" -ForegroundColor Red
    }
    
    try {
        $result = docker compose exec -T ml-service curl -s http://localhost:8001/docs
        Write-Host "✓ ML Service healthy" -ForegroundColor Green
    } catch {
        Write-Host "✗ ML Service unhealthy" -ForegroundColor Red
    }
    
    try {
        $result = docker compose exec -T frontend curl -s http://localhost:3000
        Write-Host "✓ Frontend healthy" -ForegroundColor Green
    } catch {
        Write-Host "✗ Frontend unhealthy" -ForegroundColor Red
    }
}

function Clean-Docker {
    Write-Host "🐳 Cleaning up Docker resources..." -ForegroundColor Yellow
    docker system prune -f
    Write-Host "✓ Cleanup complete" -ForegroundColor Green
}

function Show-Usage {
    $usage = @"
$(Write-Host "CareerCraft Docker Commands:" -ForegroundColor Green)

Build:
  .\manage.ps1 build              - Build all services
  .\manage.ps1 build-backend      - Build only backend
  .\manage.ps1 build-frontend     - Build only frontend
  .\manage.ps1 build-ml           - Build only ML service

Development:
  .\manage.ps1 dev                - Start dev environment (with live reload)
  .\manage.ps1 logs               - View all logs
  .\manage.ps1 logs backend       - View backend logs
  .\manage.ps1 logs frontend      - View frontend logs
  .\manage.ps1 logs ml            - View ML service logs
  .\manage.ps1 health             - Check service health

Production:
  .\manage.ps1 prod               - Start production environment
  .\manage.ps1 stop-prod          - Stop production environment

Maintenance:
  .\manage.ps1 stop               - Stop all services
  .\manage.ps1 cleanup            - Prune unused Docker resources
  .\manage.ps1 help               - Show this help message

$(Write-Host "Quick Start:" -ForegroundColor Yellow)
  1. .\manage.ps1 build          - Build all images
  2. .\manage.ps1 dev            - Start development environment
  3. Open http://localhost:3000 in your browser
"@
    Write-Output $usage
}

# Main command logic
switch ($Command.ToLower()) {
    "build" {
        Build-Services
    }
    "build-backend" {
        Build-Backend
    }
    "build-frontend" {
        Build-Frontend
    }
    "build-ml" {
        Build-ML
    }
    "dev" {
        Start-Dev
    }
    "prod" {
        Start-Prod
    }
    "stop" {
        Stop-Services
    }
    "stop-prod" {
        Stop-Prod
    }
    "logs" {
        if ([string]::IsNullOrEmpty($Service)) {
            View-AllLogs
        } else {
            View-Logs -ServiceName $Service
        }
    }
    "health" {
        Health-Check
    }
    "cleanup" {
        Clean-Docker
    }
    "help" {
        Show-Usage
    }
    default {
        Write-Host "✗ Unknown command: $Command" -ForegroundColor Red
        Show-Usage
        exit 1
    }
}
