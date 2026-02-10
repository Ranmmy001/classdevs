#!/bin/bash

# deploy.sh - Push to git and sync to remote server
# Usage: ./deploy.sh [commit_message]

# Configuration - Update these values
SSH_KEY="/home/astronaut/projects/sshkeys/fixdride"                    # Path to your SSH private key
LOCAL_DIR="./www"                                 # Local directory to sync (trailing slash for contents)
REMOTE_DEST="fixdride@20.124.8.104:/var/www/accounts.fixdride.com/"   # Remote server destination

# Exit on error
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}=== Starting deployment process ===${NC}"

## Build the Project
ionic build --prod

# Check if in a git repository
if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo -e "${RED}Error: Not in a git repository${NC}"
    exit 1
fi

# Check for uncommitted changes
if [ -n "$(git status --porcelain)" ]; then
    echo -e "${YELLOW}Warning: There are uncommitted changes${NC}"
    read -p "Do you want to commit them? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        if [ -z "$1" ]; then
            echo -e "${YELLOW}Enter commit message:${NC}"
            read commit_message
            git add .
            git commit -m "$commit_message"
        else
            git add .
            git commit -m "$1"
        fi
        echo -e "${GREEN}Changes committed${NC}"
    else
        echo -e "${YELLOW}Proceeding without committing${NC}"
    fi
fi

# Push to git
echo -e "${YELLOW}Pushing to git remote...${NC}"
if git push; then
    echo -e "${GREEN}Git push successful${NC}"
else
    echo -e "${RED}Git push failed${NC}"
    exit 1
fi

# Sync files to remote server
echo -e "${YELLOW}Syncing files to remote server...${NC}"
echo -e "Local: ${LOCAL_DIR}"
echo -e "Remote: ${REMOTE_DEST}"

# Check if SSH key exists
if [ ! -f "$SSH_KEY" ]; then
    echo -e "${RED}SSH key not found at: $SSH_KEY${NC}"
    exit 1
fi

# Set proper permissions for SSH key
chmod 600 "$SSH_KEY" 2>/dev/null || true

# Run rsync command
rsync -avz --delete \
    -e "ssh -i $SSH_KEY -o StrictHostKeyChecking=no" \
    "$LOCAL_DIR" \
    "$REMOTE_DEST"

if [ $? -eq 0 ]; then
    echo -e "${GREEN}File sync completed successfully${NC}"
else
    echo -e "${RED}File sync failed${NC}"
    exit 1
fi

echo -e "${GREEN}=== Deployment completed successfully ===${NC}"
