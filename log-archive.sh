#!/usr/bin/env bash

# ============================================================
# log-archive — compress and archive a log directory
# Usage: log-archive <log-directory>
# ============================================================

set -euo pipefail

# ── colours ──────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

# ── helpers ──────────────────────────────────────────────────
info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
success() { echo -e "${GREEN}[OK]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}[ERROR]${RESET} $*" >&2; }
die()     { error "$*"; exit 1; }

usage() {
  echo -e "${BOLD}Usage:${RESET}  log-archive <log-directory> [options]"
  echo
  echo -e "${BOLD}Options:${RESET}"
  echo "  -o, --output DIR    Directory to store archives (default: \$HOME/log_archives)"
  echo "  -k, --keep DAYS     Delete archives older than N days (default: disabled)"
  echo "  -h, --help          Show this help message"
  echo
  echo -e "${BOLD}Examples:${RESET}"
  echo "  log-archive /var/log"
  echo "  log-archive /var/log -o /backup/logs -k 30"
  exit 0
}

# ── argument parsing ─────────────────────────────────────────
LOG_DIR=""
ARCHIVE_DIR="${HOME}/log_archives"
KEEP_DAYS=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)   usage ;;
    -o|--output) ARCHIVE_DIR="$2"; shift 2 ;;
    -k|--keep)   KEEP_DAYS="$2";   shift 2 ;;
    -*)          die "Unknown option: $1" ;;
    *)
      [[ -z "$LOG_DIR" ]] && LOG_DIR="$1" || die "Unexpected argument: $1"
      shift ;;
  esac
done

[[ -z "$LOG_DIR" ]] && { error "No log directory specified."; echo; usage; }
[[ -d "$LOG_DIR" ]] || die "Log directory does not exist: $LOG_DIR"

# ── setup ────────────────────────────────────────────────────
TIMESTAMP="$(date '+%Y%m%d_%H%M%S')"
ARCHIVE_NAME="logs_archive_${TIMESTAMP}.tar.gz"
ARCHIVE_PATH="${ARCHIVE_DIR}/${ARCHIVE_NAME}"
AUDIT_LOG="${ARCHIVE_DIR}/archive_history.log"

mkdir -p "$ARCHIVE_DIR"

# ── banner ───────────────────────────────────────────────────
echo
echo -e "${BOLD}╔══════════════════════════════════════╗${RESET}"
echo -e "${BOLD}║        Log Archive Tool v1.0         ║${RESET}"
echo -e "${BOLD}╚══════════════════════════════════════╝${RESET}"
echo
info "Source  : ${LOG_DIR}"
info "Output  : ${ARCHIVE_PATH}"
echo

# ── count files ──────────────────────────────────────────────
FILE_COUNT="$(find "$LOG_DIR" -type f | wc -l | tr -d ' ')"
info "Files found: ${FILE_COUNT}"

if [[ "$FILE_COUNT" -eq 0 ]]; then
  warn "No files found in ${LOG_DIR}. Nothing to archive."
  exit 0
fi

# ── compress ─────────────────────────────────────────────────
info "Compressing logs…"

tar -czf "$ARCHIVE_PATH" -C "$(dirname "$LOG_DIR")" "$(basename "$LOG_DIR")" 2>/dev/null \
  || tar -czf "$ARCHIVE_PATH" "$LOG_DIR" 2>/dev/null \
  || die "Failed to create archive. Check permissions."

ARCHIVE_SIZE="$(du -sh "$ARCHIVE_PATH" | cut -f1)"
success "Archive created: ${ARCHIVE_NAME} (${ARCHIVE_SIZE})"

# ── audit log ────────────────────────────────────────────────
{
  echo "────────────────────────────────────────"
  echo "Date/Time   : $(date '+%Y-%m-%d %H:%M:%S')"
  echo "Source      : ${LOG_DIR}"
  echo "Archive     : ${ARCHIVE_PATH}"
  echo "Files       : ${FILE_COUNT}"
  echo "Size        : ${ARCHIVE_SIZE}"
} >> "$AUDIT_LOG"

success "Audit log updated: ${AUDIT_LOG}"

# ── optional pruning ─────────────────────────────────────────
if [[ -n "$KEEP_DAYS" ]]; then
  info "Removing archives older than ${KEEP_DAYS} days…"
  DELETED="$(find "$ARCHIVE_DIR" -name 'logs_archive_*.tar.gz' \
              -mtime "+${KEEP_DAYS}" -print -delete | wc -l | tr -d ' ')"
  [[ "$DELETED" -gt 0 ]] \
    && success "Removed ${DELETED} old archive(s)." \
    || info "No old archives to remove."
fi

# ── summary ──────────────────────────────────────────────────
echo
echo -e "${GREEN}${BOLD}Done!${RESET}"
echo -e "  Archive : ${BOLD}${ARCHIVE_PATH}${RESET}"
echo -e "  Log     : ${BOLD}${AUDIT_LOG}${RESET}"
echo

