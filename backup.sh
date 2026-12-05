#!/bin/bash

# ==========================================
#   ChronoBackup Pro - Automated Backup CLI
# ==========================================

# --- Configuration ---
SOURCE_DIR="./my_data"
BACKUP_DIR="./backups"
LOG_FILE="./backup.log"
MAX_BACKUPS=5  # Keep only the last 5 backups

# --- Terminal Colors ---
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# --- Function 1: Write activity to log file ---
log_message() {
    local TYPE=$1
    local MSG=$2
    echo "[$(date +"%Y-%m-%d %H:%M:%S")] [$TYPE] $MSG" >> "$LOG_FILE"
}

# --- Function 2: Create a new backup ---
create_backup() {
    echo -e "${CYAN}--- Starting New Backup ---${NC}"
    
    # Check if source directory exists
    if [ ! -d "$SOURCE_DIR" ]; then
        echo -e "${RED}Error: Source folder '$SOURCE_DIR' not found!${NC}"
        log_message "ERROR" "Source directory $SOURCE_DIR missing."
        return 1
    fi

    # Check if source directory is empty
    if [ -z "$(ls -A "$SOURCE_DIR")" ]; then
        echo -e "${YELLOW}Warning: '$SOURCE_DIR' is empty. Backup cancelled.${NC}"
        log_message "WARNING" "Backup skipped because $SOURCE_DIR is empty."
        return 1
    fi

    mkdir -p "$BACKUP_DIR"
    TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
    BACKUP_NAME="backup_$TIMESTAMP.tar.gz"
    FULL_PATH="$BACKUP_DIR/$BACKUP_NAME"

    # Compress and create archive
    tar -czf "$FULL_PATH" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")" 2>/dev/null

    if [ $? -eq 0 ]; then
        # Get archive file size
        FILE_SIZE=$(du -h "$FULL_PATH" | cut -f1)
        echo -e "${GREEN}✅ Success! Backup created successfully.${NC}"
        echo -e "   📁 File: ${YELLOW}$BACKUP_NAME${NC}"
        echo -e "   📊 Size: ${YELLOW}$FILE_SIZE${NC}"
        log_message "SUCCESS" "Created $BACKUP_NAME (Size: $FILE_SIZE)"
        
        # Cleanup old backups exceeding limit
        cleanup_old_backups
    else
        echo -e "${RED}❌ Backup failed!${NC}"
        log_message "ERROR" "Failed to create archive $BACKUP_NAME"
    fi
}

# --- Function 3: Auto-delete old backups ---
cleanup_old_backups() {
    TOTAL_BACKUPS=$(ls -1 "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null | wc -l)
    
    if [ "$TOTAL_BACKUPS" -gt "$MAX_BACKUPS" ]; then
        DELETE_COUNT=$((TOTAL_BACKUPS - MAX_BACKUPS))
        echo -e "${YELLOW}🧹 Cleaning storage: Removing $DELETE_COUNT old backup(s)...${NC}"
        
        # Find oldest files and remove them
        ls -1t "$BACKUP_DIR"/backup_*.tar.gz | tail -n "$DELETE_COUNT" | xargs rm -f
        log_message "CLEANUP" "Deleted $DELETE_COUNT old backup(s) to maintain limit of $MAX_BACKUPS."
    fi
}

# --- Function 4: Restore from a backup ---
restore_backup() {
    echo -e "${CYAN}--- Available Backups ---${NC}"
    
    FILES=($(ls -1t "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null))
    
    if [ ${#FILES[@]} -eq 0 ]; then
        echo -e "${RED}No backup files found!${NC}"
        return 1
    fi

    # Display list of backups
    for i in "${!FILES[@]}"; do
        SIZE=$(du -h "${FILES[$i]}" | cut -f1)
        echo -e "  ${YELLOW}[$((i+1))]${NC} $(basename "${FILES[$i]}") ($SIZE)"
    done

    echo ""
    read -p "Select a backup to restore (Enter number or 0 to cancel): " CHOICE

    if [[ "$CHOICE" -gt 0 && "$CHOICE" -le ${#FILES[@]} ]]; then
        SELECTED_FILE="${FILES[$((CHOICE-1))]}"
        echo -e "${YELLOW}Restoring from: $(basename "$SELECTED_FILE")...${NC}"
        
        # Extract archive
        tar -xzf "$SELECTED_FILE" -C "$(dirname "$SOURCE_DIR")"
        echo -e "${GREEN}✅ Data successfully restored to '$SOURCE_DIR'!${NC}"
        log_message "RESTORE" "Restored data from $(basename "$SELECTED_FILE")"
    else
        echo "Restore operation cancelled."
    fi
}

# --- Function 5: View activity logs ---
view_logs() {
    echo -e "${CYAN}--- Recent Activity Logs ---${NC}"
    if [ -f "$LOG_FILE" ]; then
        tail -n 10 "$LOG_FILE"
    else
        echo "No logs available yet."
    fi
}

# --- Main Menu Loop ---
while true; do
    echo ""
    echo -e "${CYAN}=========================================${NC}"
    echo -e "${GREEN}      🛡️  CHRONOBACKUP PRO CLI  🛡️      ${NC}"
    echo -e "${CYAN}=========================================${NC}"
    echo "1. 📦 Create Backup"
    echo "2. 🔄 Restore Backup"
    echo "3. 📜 View Activity Logs"
    echo "4. 🚪 Exit"
    echo -e "${CYAN}=========================================${NC}"
    read -p "Choose an option [1-4]: " OPTION

    case $OPTION in
        1) create_backup ;;
        2) restore_backup ;;
        3) view_logs ;;
        4) echo -e "${GREEN}Goodbye!${NC}"; exit 0 ;;
        *) echo -e "${RED}Invalid option! Please choose a number between 1 and 4.${NC}" ;;
    esac
done