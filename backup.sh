#!/bin/bash

# ==========================================
#   ChronoBackup Pro - Automated Backup CLI
# ==========================================

# --- Configuration ---
SOURCE_DIR="./my_data"
BACKUP_DIR="./backups"
LOG_FILE="./backup.log"
MAX_BACKUPS=5  # Sirf aakhri 5 backups save rahenge

# --- Colors for Terminal ---
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# --- Function 1: Logs likhne ke liye ---
log_message() {
    local TYPE=$1
    local MSG=$2
    echo "[$(date +"%Y-%m-%d %H:%M:%S")] [$TYPE] $MSG" >> "$LOG_FILE"
}

# --- Function 2: Naya Backup Banana ---
create_backup() {
    echo -e "${CYAN}--- Naya Backup Shuru Ho Raha Hai ---${NC}"
    
    # Check karein ke source folder mojood hai ya nahi
    if [ ! -d "$SOURCE_DIR" ]; then
        echo -e "${RED}Error: '$SOURCE_DIR' folder nahi mila!${NC}"
        log_message "ERROR" "Source directory $SOURCE_DIR missing."
        return 1
    fi

    # Check karein ke folder khali to nahi
    if [ -z "$(ls -A "$SOURCE_DIR")" ]; then
        echo -e "${YELLOW}Warning: '$SOURCE_DIR' bilkul khali hai. Backup cancel kiya gaya.${NC}"
        log_message "WARNING" "Backup skipped because $SOURCE_DIR is empty."
        return 1
    fi

    mkdir -p "$BACKUP_DIR"
    TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
    BACKUP_NAME="backup_$TIMESTAMP.tar.gz"
    FULL_PATH="$BACKUP_DIR/$BACKUP_NAME"

    # Compression aur Backup
    tar -czf "$FULL_PATH" -C "$(dirname "$SOURCE_DIR")" "$(basename "$SOURCE_DIR")" 2>/dev/null

    if [ $? -eq 0 ]; then
        # File ka size maloom karein
        FILE_SIZE=$(du -h "$FULL_PATH" | cut -f1)
        echo -e "${GREEN}✅ Kamyabi! Backup ban gaya.${NC}"
        echo -e "   📁 File: ${YELLOW}$BACKUP_NAME${NC}"
        echo -e "   📊 Size: ${YELLOW}$FILE_SIZE${NC}"
        log_message "SUCCESS" "Created $BACKUP_NAME (Size: $FILE_SIZE)"
        
        # Purane backups check aur delete karein
        cleanup_old_backups
    else
        echo -e "${RED}❌ Backup fail ho gaya!${NC}"
        log_message "ERROR" "Failed to create archive $BACKUP_NAME"
    fi
}

# --- Function 3: Purane Backups Auto-Delete Karna ---
cleanup_old_backups() {
    # Total backups ginen
    TOTAL_BACKUPS=$(ls -1 "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null | wc -l)
    
    if [ "$TOTAL_BACKUPS" -gt "$MAX_BACKUPS" ]; then
        DELETE_COUNT=$((TOTAL_BACKUPS - MAX_BACKUPS))
        echo -e "${YELLOW}🧹 Storage saaf ho rahi hai: $DELETE_COUNT purane backup delete ho rahe hain...${NC}"
        
        # Sabse purani files dhoond kar delete karein
        ls -1t "$BACKUP_DIR"/backup_*.tar.gz | tail -n "$DELETE_COUNT" | xargs rm -f
        log_message "CLEANUP" "Deleted $DELETE_COUNT old backup(s) to maintain limit of $MAX_BACKUPS."
    fi
}

# --- Function 4: Backup Restore Karna ---
restore_backup() {
    echo -e "${CYAN}--- Mojooda Backups ---${NC}"
    
    # Backups ki list banayein
    FILES=($(ls -1t "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null))
    
    if [ ${#FILES[@]} -eq 0 ]; then
        echo -e "${RED}Koi backup file nahi mili!${NC}"
        return 1
    fi

    # List print karein
    for i in "${!FILES[@]}"; do
        SIZE=$(du -h "${FILES[$i]}" | cut -f1)
        echo -e "  ${YELLOW}[$((i+1))]${NC} $(basename "${FILES[$i]}") ($SIZE)"
    done

    echo ""
    read -p "Kaunsa backup restore karna hai? (Number likhein ya 0 cancel ke liye): " CHOICE

    if [[ "$CHOICE" -gt 0 && "$CHOICE" -le ${#FILES[@]} ]]; then
        SELECTED_FILE="${FILES[$((CHOICE-1))]}"
        echo -e "${YELLOW}Restore ho raha hai: $(basename "$SELECTED_FILE")...${NC}"
        
        # Extract karein
        tar -xzf "$SELECTED_FILE" -C "$(dirname "$SOURCE_DIR")"
        echo -e "${GREEN}✅ Data kamyabi se '$SOURCE_DIR' mein restore ho gaya hai!${NC}"
        log_message "RESTORE" "Restored data from $(basename "$SELECTED_FILE")"
    else
        echo "Restore cancel kar diya gaya."
    fi
}

# --- Function 5: Logs Dekhna ---
view_logs() {
    echo -e "${CYAN}--- Recent Activity Logs ---${NC}"
    if [ -f "$LOG_FILE" ]; then
        tail -n 10 "$LOG_FILE"
    else
        echo "Abhi tak koi log mojood nahi hai."
    fi
}

# --- Main Menu Loop ---
while true; do
    echo ""
    echo -e "${CYAN}=========================================${NC}"
    echo -e "${GREEN}      🛡️  CHRONOBACKUP PRO CLI  🛡️      ${NC}"
    echo -e "${CYAN}=========================================${NC}"
    echo "1. 📦 Abhi Backup Banayein (Create Backup)"
    echo "2. 🔄 Purana Backup Restore Karein (Restore)"
    echo "3. 📜 Activity Logs Dekhein (View Logs)"
    echo "4. 🚪 Bahar Niklein (Exit)"
    echo -e "${CYAN}=========================================${NC}"
    read -p "Apna option chunein [1-4]: " OPTION

    case $OPTION in
        1) create_backup ;;
        2) restore_backup ;;
        3) view_logs ;;
        4) echo -e "${GREEN}Allah Hafiz!${NC}"; exit 0 ;;
        *) echo -e "${RED}Galat option! 1 se 4 ke darmiyan number chunein.${NC}" ;;
    esac
done