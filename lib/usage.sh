#!/usr/bin/env bash
# =============================================================================
# lib/usage.sh
# Logs daily usage hours and shows today's consumption.
# File format (usage.csv): date,appliance_id,hours
# =============================================================================

# Prints one line per usage record on a given date:
#   id,name,hours,kWh
appliance_daily_breakdown() {
    awk -F, -v d="$1" '
        NR==FNR { if (FNR>1) { name[$1]=$2; watts[$1]=$3 }; next }
        FNR>1 && $1==d {
            id=$2
            printf "%s,%s,%s,%.3f\n", id, name[id], $3, watts[id]*$3/1000
        }
    ' "$APPLIANCES_FILE" "$USAGE_FILE"
}

log_usage() {
    print_header "Log Daily Usage"
    choose_appliance || return 1

    local id="$SELECTED_ID" name usage_date hours existing total today
    name=$(appliance_name "$id")
    today=$(date +%F)

    read -r -p "Date (YYYY-MM-DD) [default: $today]: " usage_date
    usage_date=$(trim "$usage_date")
    usage_date="${usage_date:-$today}"
    if ! is_valid_date "$usage_date"; then
        print_error "Invalid date '$usage_date'. Use YYYY-MM-DD."; return 1
    fi
    if [[ "$usage_date" > "$today" ]]; then
        print_error "Usage cannot be logged for a future date."; return 1
    fi

    read -r -p "Hours used (0-24, decimals allowed, e.g. 2.5): " hours
    hours=$(trim "$hours")
    if ! is_non_negative_number "$hours" || ! awk -v h="$hours" 'BEGIN {exit !(h <= 24)}'; then
        print_error "Hours must be a number between 0 and 24."; return 1
    fi

    existing=$(awk -F, -v id="$id" -v d="$usage_date" \
        'NR>1 && $1==d && $2==id {s+=$3} END {print s+0}' "$USAGE_FILE")
    total=$(awk -v a="$existing" -v b="$hours" 'BEGIN {print a+b}')
    if awk -v t="$total" 'BEGIN {exit !(t > 24)}'; then
        print_error "$name already has ${existing}h on $usage_date. Adding $hours h would exceed 24 h."
        return 1
    fi

    echo "$usage_date,$id,$hours" >> "$USAGE_FILE"
    log_action "ADDED usage $name ${hours}h on $usage_date"
    print_info "Saved: $name, $hours h on $usage_date (total for this appliance that day: $total h)."
}

show_today_usage() {
    local today breakdown total cost
    today=$(date +%F)
    print_header "Today's Consumption ($today)"

    breakdown=$(appliance_daily_breakdown "$today")
    if [[ -z "$breakdown" ]]; then
        print_info "No usage logged for today yet. Use 'Log daily usage' first."
        return 1
    fi

    printf "%-24s %8s %10s\n" "Appliance" "Hours" "kWh"
    printf "%-24s %8s %10s\n" "------------------------" "--------" "----------"
    echo "$breakdown" | awk -F, '{printf "%-24s %8s %10s\n", $2, $3, $4}'

    total=$(echo "$breakdown" | awk -F, '{t+=$4} END {printf "%.3f", t}')
    printf "%-24s %8s %10s\n" "TOTAL" "" "$total"

    cost=$(awk -v k="$total" -v r="$RATE_PER_KWH" 'BEGIN {printf "%.2f", k*r}')
    echo
    print_info "Estimated cost today: $cost $CURRENCY (at $RATE_PER_KWH $CURRENCY per kWh)"
}
