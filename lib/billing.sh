#!/usr/bin/env bash
# =============================================================================
# lib/billing.sh
# Monthly energy totals, bill estimates, and settings management.
# Bill formula: (total kWh x rate per kWh) + fixed charge
# =============================================================================

# Prints one line per appliance for a month, sorted by kWh (highest first):
#   id,name,kWh,hours
month_breakdown() {
    awk -F, -v m="$1" '
        NR==FNR { if (FNR>1) { name[$1]=$2; watts[$1]=$3 }; next }
        FNR>1 && substr($1,1,7)==m {
            id=$2
            kwh[id] += watts[id]*$3/1000
            hrs[id] += $3
        }
        END {
            for (id in kwh) printf "%s,%s,%.3f,%.2f\n", id, name[id], kwh[id], hrs[id]
        }
    ' "$APPLIANCES_FILE" "$USAGE_FILE" | sort -t, -k3,3gr
}

month_total_kwh() {
    month_breakdown "$1" | awk -F, '{t+=$3} END {printf "%.3f", t+0}'
}

# Counts how many different days have usage logged in a month.
days_logged() {
    awk -F, -v m="$1" 'NR>1 && substr($1,1,7)==m {seen[$1]=1}
        END {n=0; for (d in seen) n++; print n+0}' "$USAGE_FILE"
}

energy_charge() {
    awk -v k="$1" -v r="$RATE_PER_KWH" 'BEGIN {printf "%.2f", k*r}'
}

calculate_bill() {
    awk -v k="$1" -v r="$RATE_PER_KWH" -v f="$FIXED_CHARGE" 'BEGIN {printf "%.2f", k*r+f}'
}

print_monthly_bill() {
    local month="$1" breakdown total energy bill days dim proj_kwh proj_bill

    print_header "Monthly Bill Estimate: $month"
    breakdown=$(month_breakdown "$month")
    if [[ -z "$breakdown" ]]; then
        print_info "No usage recorded for $month."
        return 1
    fi

    total=$(month_total_kwh "$month")
    printf "%-24s %8s %10s %8s\n" "Appliance" "Hours" "kWh" "Share"
    printf "%-24s %8s %10s %8s\n" "------------------------" "--------" "----------" "--------"
    echo "$breakdown" | awk -F, -v t="$total" '{
        share = (t > 0) ? $3 / t * 100 : 0
        printf "%-24s %8s %10s %7.1f%%\n", $2, $4, $3, share
    }'

    energy=$(energy_charge "$total")
    bill=$(calculate_bill "$total")
    echo
    echo "Total energy used : $total kWh"
    echo "Energy charge     : $energy $CURRENCY  ($RATE_PER_KWH $CURRENCY per kWh)"
    echo "Fixed charge      : $FIXED_CHARGE $CURRENCY"
    echo "Estimated bill    : $bill $CURRENCY"

    days=$(days_logged "$month")
    dim=$(days_in_month "$month")
    if (( days > 0 && days < 10#$dim )); then
        proj_kwh=$(awk -v t="$total" -v d="$days" -v n="$dim" 'BEGIN {printf "%.3f", t/d*n}')
        proj_bill=$(calculate_bill "$proj_kwh")
        echo
        print_info "Projection: based on $days logged day(s), the full month would use about $proj_kwh kWh (approx. $proj_bill $CURRENCY)."
    fi
}

show_settings() {
    print_header "Current Settings"
    echo "  Rate per kWh          : $RATE_PER_KWH $CURRENCY"
    echo "  Currency              : $CURRENCY"
    echo "  Fixed monthly charge  : $FIXED_CHARGE $CURRENCY"
    echo "  High-use threshold    : $HIGH_USAGE_PERCENT% of the monthly total"
}

# Writes KEY=VALUE to settings.conf and updates the live variable.
set_config_value() {
    local key="$1" value="$2"
    mkdir -p "$(dirname "$CONFIG_FILE")"
    touch "$CONFIG_FILE"
    if grep -q "^$key=" "$CONFIG_FILE"; then
        sed -i "s|^$key=.*|$key=$value|" "$CONFIG_FILE"
    else
        echo "$key=$value" >> "$CONFIG_FILE"
    fi
    printf -v "$key" '%s' "$value"
    log_action "SETTING $key changed to $value"
    print_info "$key updated to $value."
}

change_settings() {
    local choice value
    while true; do
        show_settings
        echo
        echo "  1) Change rate per kWh"
        echo "  2) Change currency"
        echo "  3) Change fixed monthly charge"
        echo "  4) Change high-use threshold (%)"
        echo "  0) Back to main menu"
        read -r -p "Choose an option: " choice

        case "$(trim "$choice")" in
            1)
                read -r -p "New rate per kWh (e.g. 1.50): " value
                value=$(trim "$value")
                if is_non_negative_number "$value"; then
                    set_config_value RATE_PER_KWH "$value"
                else
                    print_error "Enter a non-negative number."
                fi
                pause ;;
            2)
                read -r -p "New currency code (letters only, e.g. GHS): " value
                value=$(trim "$value")
                if [[ "$value" =~ ^[A-Za-z]{1,6}$ ]]; then
                    set_config_value CURRENCY "$value"
                else
                    print_error "Currency must be 1 to 6 letters."
                fi
                pause ;;
            3)
                read -r -p "New fixed monthly charge (e.g. 5.00): " value
                value=$(trim "$value")
                if is_non_negative_number "$value"; then
                    set_config_value FIXED_CHARGE "$value"
                else
                    print_error "Enter a non-negative number."
                fi
                pause ;;
            4)
                read -r -p "New high-use threshold (1-100): " value
                value=$(trim "$value")
                if is_positive_integer "$value" && (( 10#$value <= 100 )); then
                    set_config_value HIGH_USAGE_PERCENT "$value"
                else
                    print_error "Enter a whole number from 1 to 100."
                fi
                pause ;;
            0) return ;;
            *) print_error "Invalid option."; pause ;;
        esac
    done
}
