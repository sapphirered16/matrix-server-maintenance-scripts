#!/bin/bash

# Matrix Server Maintenance Script
# Collection of common maintenance tasks for Matrix Synapse servers

set -e  # Exit on any error

# Configuration
CONFIG_FILE="/etc/matrix-synapse/homeserver.yaml"
LOG_FILE="/var/log/matrix-maintenance.log"
BACKUP_DIR="/var/backups/matrix"
DB_BACKUP_RETENTION_DAYS=30
MEDIA_RETENTION_DAYS=90

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | tee -a "$LOG_FILE"
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
}

# Check if running as root (for system-level tasks)
check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "This script should be run as root for full functionality"
        read -p "Continue anyway? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
}

# Purge old remote media using Synapse admin API
purge_old_remote_media() {
    local days_old=${1:-$MEDIA_RETENTION_DAYS}
    local server_url=${2:-"http://localhost:8008"}
    local access_token=${3:-""}
    
    if [[ -z "$access_token" ]]; then
        log_error "Access token required for purging remote media"
        return 1
    fi
    
    log_info "Purging remote media older than $days_old days..."
    
    # Calculate cutoff timestamp (milliseconds since epoch)
    local cutoff_timestamp=$(($(date +%s) - $days_old*24*60*60))
    cutoff_timestamp=$((cutoff_timestamp * 1000))
    
    # Make API call to purge old remote media
    local response
    response=$(curl -s -w "%{http_code}" -X POST \
        -H "Authorization: Bearer $access_token" \
        "$server_url/_synapse/admin/v1/purge_remote_media/$cutoff_timestamp")
    
    local http_code="${response: -3}"
    
    if [[ $http_code -eq 200 ]] || [[ $http_code -eq 204 ]]; then
        log_info "Successfully purged remote media older than $days_old days"
        return 0
    else
        log_error "Failed to purge remote media. HTTP Code: $http_code"
        echo "$response" | head -n -1  # Remove status code from response
        return 1
    fi
}

# Clean up old database entries
cleanup_database() {
    log_info "Starting database cleanup..."
    
    # Check if PostgreSQL is being used
    if sudo -u postgres psql -lqt | cut -d \| -f 1 | grep -qw synapse; then
        log_info "Using PostgreSQL backend"
        
        # Vacuum and analyze the database
        sudo -u postgres psql -d synapse -c "VACUUM ANALYZE;"
        
        # Clean up old state groups (only keep recent ones)
        sudo -u postgres psql -d synapse -c "
            DELETE FROM state_groups_state 
            WHERE state_group NOT IN (
                SELECT DISTINCT state_group 
                FROM events 
                WHERE stream_ordering > (
                    SELECT MAX(stream_ordering) - 1000000 
                    FROM events
                )
            );"
        
        log_info "Database cleanup completed"
    else
        log_warn "Database cleanup only implemented for PostgreSQL. Skipping..."
    fi
}

# Clean up old media files
cleanup_media_store() {
    local retention_days=${1:-$MEDIA_RETENTION_DAYS}
    local media_store_path="/var/lib/matrix-synapse/media"
    
    if [[ ! -d "$media_store_path" ]]; then
        log_warn "Media store path does not exist: $media_store_path"
        return 0
    fi
    
    log_info "Cleaning up media files older than $retention_days days from $media_store_path"
    
    # Find and delete files older than retention period
    find "$media_store_path" -type f -mtime +$retention_days -delete
    
    # Also clean up empty directories
    find "$media_store_path" -type d -empty -delete
    
    log_info "Media store cleanup completed"
}

# Clean up old backup files
cleanup_old_backups() {
    local retention_days=${1:-$DB_BACKUP_RETENTION_DAYS}
    
    if [[ ! -d "$BACKUP_DIR" ]]; then
        log_warn "Backup directory does not exist: $BACKUP_DIR"
        return 0
    fi
    
    log_info "Cleaning up backup files older than $retention_days days from $BACKUP_DIR"
    
    find "$BACKUP_DIR" -name "*.sql*" -mtime +$retention_days -delete
    find "$BACKUP_DIR" -name "*.tar.gz" -mtime +$retention_days -delete
    
    log_info "Old backup cleanup completed"
}

# Create database backup
backup_database() {
    local backup_file="$BACKUP_DIR/synapse_backup_$(date +%Y%m%d_%H%M%S).sql"
    
    mkdir -p "$BACKUP_DIR"
    
    if sudo -u postgres pg_dump synapse > "$backup_file"; then
        log_info "Database backed up to $backup_file"
        
        # Compress the backup
        gzip "$backup_file"
        log_info "Backup compressed to ${backup_file}.gz"
    else
        log_error "Database backup failed"
        return 1
    fi
}

# Restart Matrix Synapse service
restart_synapse() {
    log_info "Restarting Matrix Synapse service..."
    
    if systemctl restart matrix-synapse; then
        log_info "Matrix Synapse restarted successfully"
    else
        log_error "Failed to restart Matrix Synapse"
        return 1
    fi
}

# Check disk space usage
check_disk_usage() {
    local media_store_path="/var/lib/matrix-synapse/media"
    local db_path="/var/lib/postgresql"
    
    log_info "Disk usage report:"
    df -h / /var /var/lib /var/lib/matrix-synapse /var/lib/postgresql
    
    if [[ -d "$media_store_path" ]]; then
        log_info "Media store directory size:"
        du -sh "$media_store_path"
    fi
}

# Show help
show_help() {
    cat << EOF
Matrix Server Maintenance Script

Usage: $0 [OPTIONS] [TASK]

Options:
    -s, --server-url URL      Matrix server URL (default: http://localhost:8008)
    -t, --access-token TOKEN  Admin access token
    -d, --days DAYS          Days for retention (default: 90)
    -h, --help               Show this help message

Tasks:
    purge-remote-media       Purge old remote media files
    cleanup-db              Clean up database entries
    cleanup-media           Clean up local media store
    cleanup-backups         Clean up old backup files
    backup-db               Create database backup
    restart                 Restart Matrix Synapse
    disk-usage              Check disk usage
    all                     Run all maintenance tasks

Examples:
    $0 --access-token ABC123 purge-remote-media
    $0 --access-token ABC123 --days 60 cleanup-media
    $0 all

EOF
}

# Parse command line arguments
SERVER_URL="http://localhost:8008"
ACCESS_TOKEN=""
RETENTION_DAYS=$MEDIA_RETENTION_DAYS
TASK=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -s|--server-url)
            SERVER_URL="$2"
            shift 2
            ;;
        -t|--access-token)
            ACCESS_TOKEN="$2"
            shift 2
            ;;
        -d|--days)
            RETENTION_DAYS="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        -*)
            log_error "Unknown option: $1"
            show_help
            exit 1
            ;;
        *)
            if [[ -z "$TASK" ]]; then
                TASK="$1"
            else
                log_error "Multiple tasks specified: $TASK and $1"
                exit 1
            fi
            shift
            ;;
    esac
done

# Validate required parameters for certain tasks
if [[ "$TASK" == "purge-remote-media" || "$TASK" == "all" ]] && [[ -z "$ACCESS_TOKEN" ]]; then
    log_error "Access token is required for purging remote media"
    exit 1
fi

# Execute the requested task
case $TASK in
    "purge-remote-media")
        purge_old_remote_media "$RETENTION_DAYS" "$SERVER_URL" "$ACCESS_TOKEN"
        ;;
    "cleanup-db")
        cleanup_database
        ;;
    "cleanup-media")
        cleanup_media_store "$RETENTION_DAYS"
        ;;
    "cleanup-backups")
        cleanup_old_backups
        ;;
    "backup-db")
        backup_database
        ;;
    "restart")
        restart_synapse
        ;;
    "disk-usage")
        check_disk_usage
        ;;
    "all")
        log_info "Running all maintenance tasks..."
        backup_database
        purge_old_remote_media "$RETENTION_DAYS" "$SERVER_URL" "$ACCESS_TOKEN"
        cleanup_database
        cleanup_media_store "$RETENTION_DAYS"
        cleanup_old_backups
        check_disk_usage
        log_info "All maintenance tasks completed!"
        ;;
    "")
        log_error "No task specified. Use --help for usage information."
        exit 1
        ;;
    *)
        log_error "Unknown task: $TASK. Use --help for valid tasks."
        exit 1
        ;;
esac

exit 0