#!/usr/bin/env bash
# =============================================================================
# Smart Electricity Usage & Bill Analyzer
# Main entry point: sets up paths, loads modules, and runs the main menu.
# Usage: ./electricity.sh
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/config/settings.conf"
APPLIANCES_FILE="$SCRIPT_DIR/data/appliances.csv"
USAGE_FILE="$SCRIPT_DIR/data/usage.csv"
LOG_FILE="$SCRIPT_DIR/data/usage.log"
REPORT_DIR="$SCRIPT_DIR/reports"

for module in utils appliances usage billing reports; do
    # shellcheck source=/dev/null
    source "$SCRIPT_DIR/lib/$module.sh" || { echo "Cannot load lib/$module.sh"; exit 1; }
done

trap 'echo; print_info "Interrupted. Exiting."; exit 130' INT

init_environment() {
    mkdir -p "$SCRIPT_DIR/data" "$SCRIPT_DIR/config" "$REPORT_DIR"
    [[ -f "$APPLIANCES_FILE" ]] || echo "id,name,wattage" > "$APPLIANCES_FILE"
    [[ -f "$USAGE_FILE" ]] || echo "date,appliance_id,hours" > "$USAGE_FILE"
    [[ -f "$LOG_FILE" ]] || touch "$LOG_FILE"
}

main_menu() {
    local choice
    while true; do
        print_header "Smart Electricity Usage & Bill Analyzer"
        cat << 'MENU'
  1) Manage appliances
  2) Log daily usage
  3) Show today's consumption
  4) Monthly bill estimate
  5) Rank appliances by energy use
  6) Compare two months
  7) Settings (rate, currency, fixed charge)
  8) Export monthly report
  9) Exit
MENU
        read -r -p "Choose an option [1-9]: " choice

        case "$(trim "$choice")" in
            1) appliance_menu ;;
            2) log_usage; pause ;;
            3) show_today_usage; pause ;;
            4)
                if ask_month; then print_monthly_bill "$ASKED_MONTH"; fi
                pause ;;
            5)
                if ask_month; then rank_appliances "$ASKED_MONTH"; fi
                pause ;;
            6) compare_months; pause ;;
            7) change_settings ;;
            8) export_report; pause ;;
            9) print_info "Goodbye!"; exit 0 ;;
            *) print_error "Invalid option '$choice'. Choose a number from 1 to 9."; pause ;;
        esac
    done
}

init_environment
load_config
main_menu
