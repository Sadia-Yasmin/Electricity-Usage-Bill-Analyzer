#!/usr/bin/env bash
# =============================================================================
# lib/utils.sh
# Shared helpers: messages, input validation, config loading, and logging.
# =============================================================================

# Default settings. Used when settings.conf is missing or a value is invalid.
RATE_PER_KWH=1.50
CURRENCY="GHS"
FIXED_CHARGE=0
HIGH_USAGE_PERCENT=25
ASKED_MONTH=""

# ---------- Messages ----------
print_info()  { echo "[INFO] $*"; }
print_warn()  { echo "[WARNING] $*" >&2; }
print_error() { echo "[ERROR] $*" >&2; }

print_header() {
    echo
    echo "=============================================="
    echo "  $*"
    echo "=============================================="
}

pause() {
    local _
    read -r -p "Press Enter to continue..." _
}

confirm() {
    local answer
    read -r -p "$1 [y/N]: " answer
    [[ "$answer" =~ ^[Yy]$ ]]
}

# ---------- String helpers ----------
# Removes leading and trailing spaces.
trim() {
    local s="$*"
    s="${s#"${s%%[![:space:]]*}"}"
    s="${s%"${s##*[![:space:]]}"}"
    printf '%s' "$s"
}

# ---------- Validation ----------
is_positive_integer() {
    local re='^[0-9]+$'
    [[ "$1" =~ $re ]] && (( 10#$1 > 0 ))
}

is_non_negative_number() {
    local re='^[0-9]+(\.[0-9]+)?$'
    [[ "$1" =~ $re ]]
}

# Accepts YYYY-MM-DD only, and rejects impossible dates such as 2026-02-30.
is_valid_date() {
    local d="$1" re='^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
    [[ "$d" =~ $re ]] || return 1
    [[ "$(date -d "$d" +%F 2>/dev/null)" == "$d" ]]
}

is_valid_month() {
    local re='^[0-9]{4}-(0[1-9]|1[0-2])$'
    [[ "$1" =~ $re ]]
}

# Prints the number of days in a month. Argument: YYYY-MM.
days_in_month() {
    date -d "$1-01 +1 month -1 day" +%d
}

# Asks for a month (default: current month) and stores it in ASKED_MONTH.
ask_month() {
    local input
    read -r -p "Month (YYYY-MM) [default: $(date +%Y-%m)]: " input
    input=$(trim "$input")
    input="${input:-$(date +%Y-%m)}"
    if ! is_valid_month "$input"; then
        print_error "Invalid month '$input'. Use the format YYYY-MM, e.g. 2026-12."
        return 1
    fi
    ASKED_MONTH="$input"
}

# ---------- Configuration ----------
# Reads KEY=VALUE pairs from settings.conf. Invalid values keep their defaults.
load_config() {
    if [[ ! -f "$CONFIG_FILE" ]]; then
        print_warn "settings.conf not found. Using default settings."
        return
    fi

    local line key value re_kv='^([A-Z_]+)=(.*)$'
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=$(trim "$line")
        [[ -z "$line" || "$line" == \#* ]] && continue

        if [[ ! "$line" =~ $re_kv ]]; then
            print_warn "Skipping malformed line in settings.conf: $line"
            continue
        fi
        key="${BASH_REMATCH[1]}"
        value="${BASH_REMATCH[2]}"

        case "$key" in
            RATE_PER_KWH)
                if is_non_negative_number "$value"; then
                    RATE_PER_KWH="$value"
                else
                    print_warn "Invalid RATE_PER_KWH '$value'. Using $RATE_PER_KWH."
                fi ;;
            CURRENCY)
                if [[ "$value" =~ ^[A-Za-z]{1,6}$ ]]; then
                    CURRENCY="$value"
                else
                    print_warn "Invalid CURRENCY '$value'. Using $CURRENCY."
                fi ;;
            FIXED_CHARGE)
                if is_non_negative_number "$value"; then
                    FIXED_CHARGE="$value"
                else
                    print_warn "Invalid FIXED_CHARGE '$value'. Using $FIXED_CHARGE."
                fi ;;
            HIGH_USAGE_PERCENT)
                if is_positive_integer "$value" && (( 10#$value <= 100 )); then
                    HIGH_USAGE_PERCENT="$value"
                else
                    print_warn "Invalid HIGH_USAGE_PERCENT '$value'. Using $HIGH_USAGE_PERCENT."
                fi ;;
            *)
                print_warn "Unknown setting '$key' ignored." ;;
        esac
    done < "$CONFIG_FILE"
}

# ---------- Logging ----------
# Appends a timestamped line to data/usage.log.
log_action() {
    mkdir -p "$(dirname "$LOG_FILE")"
    printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M')" "$*" >> "$LOG_FILE"
}
