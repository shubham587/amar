#!/bin/bash

# Smart Lab Power Shutdown Assistant - Deployment Script
# This script automates the deployment process

set -e

echo "🚀 Starting Smart Lab Power Shutdown Assistant Deployment..."

# Configuration
ENV=${1:-development}
echo "📝 Environment: $ENV"

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Docker is not installed. Please install Docker first."
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

# Check if environment file exists
if [ "$ENV" = "production" ]; then
    ENV_FILE=".env.production"
else
    ENV_FILE=".env"
fi

if [ ! -f "$ENV_FILE" ]; then
    echo "❌ Environment file $ENV_FILE not found."
    echo "📄 Please copy .env.example to $ENV_FILE and configure your settings."
    exit 1
fi

# Load environment variables
export $(cat $ENV_FILE | grep -v '^#' | xargs)

echo "🔧 Building and starting services..."

# Stop existing containers
docker-compose down

# Build and start services
if [ "$ENV" = "production" ]; then
    docker-compose --env-file .env.production up --build -d
else
    docker-compose up --build -d
fi

echo "⏳ Waiting for services to be healthy..."

# Wait for backend health check
max_attempts=30
attempt=1
while [ $attempt -le $max_attempts ]; do
    if curl -f http://localhost:8000/health > /dev/null 2>&1; then
        echo "✅ Backend is healthy"
        break
    fi
    
    if [ $attempt -eq $max_attempts ]; then
        echo "❌ Backend health check failed after $max_attempts attempts"
        docker-compose logs backend
        exit 1
    fi
    
    echo "🔄 Attempt $attempt/$max_attempts - waiting for backend..."
    sleep 5
    ((attempt++))
done

# Wait for frontend health check
attempt=1
while [ $attempt -le $max_attempts ]; do
    if curl -f http://localhost:80/health > /dev/null 2>&1; then
        echo "✅ Frontend is healthy"
        break
    fi
    
    if [ $attempt -eq $max_attempts ]; then
        echo "❌ Frontend health check failed after $max_attempts attempts"
        docker-compose logs frontend
        exit 1
    fi
    
    echo "🔄 Attempt $attempt/$max_attempts - waiting for frontend..."
    sleep 5
    ((attempt++))
done

echo "🎉 Deployment completed successfully!"
echo ""
echo "📊 Service Status:"
docker-compose ps

echo ""
echo "🌐 Application URLs:"
echo "   Frontend: http://localhost:80"
echo "   Backend API: http://localhost:8000"
echo "   API Documentation: http://localhost:8000/docs"
echo ""
echo "📝 To view logs:"
echo "   All services: docker-compose logs"
echo "   Backend only: docker-compose logs backend"
echo "   Frontend only: docker-compose logs frontend"
echo ""
echo "🔧 To stop services:"
echo "   docker-compose down"