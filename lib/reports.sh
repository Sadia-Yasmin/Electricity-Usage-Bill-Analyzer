#!/usr/bin/env bash
# =============================================================================
# lib/reports.sh
# Appliance ranking, two-month comparison, and exported text reports.
# =============================================================================

rank_appliances() {
    local month="$1" breakdown total
    print_header "Appliance Ranking: $month"

    breakdown=$(month_breakdown "$month")
    if [[ -z "$breakdown" ]]; then
        print_info "No usage recorded for $month."
        return 1
    fi
    total=$(month_total_kwh "$month")

    echo "Appliances at or above $HIGH_USAGE_PERCENT% of the monthly total are flagged."
    echo
    echo "$breakdown" | awk -F, -v t="$total" -v th="$HIGH_USAGE_PERCENT" '{
        rank++
        share = (t > 0) ? $3 / t * 100 : 0
        flag = (share >= th) ? "  <-- HIGH USE" : ""
        printf "%2d. %-22s %10s kWh  %6.1f%%%s\n", rank, $2, $3, share, flag
    }'
}

compare_months() {
    local m1 m2 k1 k2 c1 c2
    print_header "Compare Two Months"

    ask_month || return 1
    m1="$ASKED_MONTH"
    ask_month || return 1
    m2="$ASKED_MONTH"

    if (( $(days_logged "$m1") == 0 )) || (( $(days_logged "$m2") == 0 )); then
        print_warn "At least one of these months has no usage data."
    fi

    k1=$(month_total_kwh "$m1")
    k2=$(month_total_kwh "$m2")
    c1=$(calculate_bill "$k1")
    c2=$(calculate_bill "$k2")

    echo
    printf "%-10s %12s %16s\n" "Month" "kWh" "Bill ($CURRENCY)"
    printf "%-10s %12s %16s\n" "$m1" "$k1" "$c1"
    printf "%-10s %12s %16s\n" "$m2" "$k2" "$c2"
    echo
    awk -v a="$k1" -v b="$k2" 'BEGIN {
        diff = b - a
        if (a > 0) printf "Change from %s to second month: %+.3f kWh (%+.1f%%)\n", "first", diff, diff / a * 100
        else printf "Change: %+.3f kWh\n", diff
    }'
}

export_report() {
    local month file
    print_header "Export Monthly Report"

    ask_month || return 1
    month="$ASKED_MONTH"

    if [[ -z "$(month_breakdown "$month")" ]]; then
        print_info "No usage recorded for $month. Nothing to export."
        return 1
    fi

    mkdir -p "$REPORT_DIR"
    file="$REPORT_DIR/report_$month.txt"
    {
        echo "SMART ELECTRICITY USAGE & BILL ANALYZER"
        echo "Monthly report for $month"
        echo "Generated : $(date '+%Y-%m-%d %H:%M')"
        echo "Rate      : $RATE_PER_KWH $CURRENCY per kWh | Fixed charge: $FIXED_CHARGE $CURRENCY"
        print_monthly_bill "$month"
        rank_appliances "$month"
    } > "$file"

    log_action "EXPORTED report for $month to reports/$(basename "$file")"
    print_info "Report saved to $file"
}
