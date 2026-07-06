# Environment Configuration

This document outlines the environment variables required for the Slera application.

## Required Environment Variables

### Firebase Configuration
- `FIREBASE_PROJECT_ID`: Your Firebase project ID
- `FIREBASE_API_KEY`: Firebase API key
- `FIREBASE_AUTH_DOMAIN`: Firebase auth domain
- `FIREBASE_DATABASE_URL`: Firebase database URL
- `FIREBASE_STORAGE_BUCKET`: Firebase storage bucket
- `FIREBASE_MESSAGING_SENDER_ID`: Firebase messaging sender ID
- `FIREBASE_APP_ID`: Firebase app ID

### API Configuration
- `API_BASE_URL`: Base URL for the API server
- `AI_SERVICE_ENDPOINT`: Endpoint for AI parsing service

### Environment
- `ENVIRONMENT`: Current environment (development, staging, production)

## Setup

1. Copy the example environment configuration
2. Fill in your actual values
3. Ensure the `.env` file is added to `.gitignore` (already done)

## Security Notes

- Never commit actual environment variables to version control
- Use different values for development, staging, and production
- Regularly rotate API keys and secrets
- Use Firebase security rules to protect your data
