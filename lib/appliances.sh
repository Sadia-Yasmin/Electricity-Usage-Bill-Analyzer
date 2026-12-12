#!/usr/bin/env bash
# =============================================================================
# lib/appliances.sh
# Add, list, edit, and delete appliances stored in data/appliances.csv.
# File format: id,name,wattage
# =============================================================================

appliance_exists() {
    awk -F, -v id="$1" 'NR>1 && $1==id {found=1} END {exit !found}' "$APPLIANCES_FILE"
}

name_exists() {
    awk -F, -v n="$1" 'NR>1 && tolower($2)==tolower(n) {found=1} END {exit !found}' "$APPLIANCES_FILE"
}

appliance_name() {
    awk -F, -v id="$1" 'NR>1 && $1==id {print $2; exit}' "$APPLIANCES_FILE"
}

appliance_wattage() {
    awk -F, -v id="$1" 'NR>1 && $1==id {print $3; exit}' "$APPLIANCES_FILE"
}

next_appliance_id() {
    awk -F, 'NR>1 && $1+0 > max {max=$1+0} END {print max+1}' "$APPLIANCES_FILE"
}

list_appliances() {
    local count
    count=$(awk 'NR>1' "$APPLIANCES_FILE" | wc -l | tr -d ' ')
    if (( count == 0 )); then
        print_info "No appliances registered yet. Add one from the Appliance menu."
        return 1
    fi
    printf "%-5s %-24s %10s\n" "ID" "Name" "Watts"
    printf "%-5s %-24s %10s\n" "-----" "------------------------" "----------"
    awk -F, 'NR>1 {printf "%-5s %-24s %10s\n", $1, $2, $3}' "$APPLIANCES_FILE"
}

# Lists appliances, then asks for an ID. Stores the result in SELECTED_ID.
choose_appliance() {
    list_appliances || return 1
    local id
    read -r -p "Enter appliance ID: " id
    id=$(trim "$id")
    if ! is_positive_integer "$id" || ! appliance_exists "$id"; then
        print_error "No appliance with ID '$id'."
        return 1
    fi
    SELECTED_ID="$id"
}

add_appliance() {
    print_header "Add Appliance"
    local name wattage id

    read -r -p "Appliance name: " name
    name=$(trim "$name")
    if [[ -z "$name" ]]; then
        print_error "Name cannot be empty."; return 1
    fi
    if [[ "$name" == *,* ]]; then
        print_error "Name cannot contain commas."; return 1
    fi
    if name_exists "$name"; then
        print_error "An appliance named '$name' already exists."; return 1
    fi

    read -r -p "Power rating in watts (whole number, e.g. 100): " wattage
    wattage=$(trim "$wattage")
    if ! is_positive_integer "$wattage"; then
        print_error "Wattage must be a positive whole number."; return 1
    fi

    id=$(next_appliance_id)
    echo "$id,$name,$wattage" >> "$APPLIANCES_FILE"
    log_action "ADDED appliance $name (${wattage}W, ID $id)"
    print_info "Added '$name' with ID $id ($wattage W)."
}

edit_appliance() {
    print_header "Edit Appliance"
    choose_appliance || return 1

    local id="$SELECTED_ID" old_name old_watt new_name new_watt tmp
    old_name=$(appliance_name "$id")
    old_watt=$(appliance_wattage "$id")

    read -r -p "New name [$old_name] (Enter to keep): " new_name
    new_name=$(trim "$new_name")
    new_name="${new_name:-$old_name}"
    if [[ "$new_name" == *,* ]]; then
        print_error "Name cannot contain commas."; return 1
    fi
    if [[ "$new_name" != "$old_name" ]] && name_exists "$new_name"; then
        print_error "An appliance named '$new_name' already exists."; return 1
    fi

    read -r -p "New wattage [$old_watt] (Enter to keep): " new_watt
    new_watt=$(trim "$new_watt")
    new_watt="${new_watt:-$old_watt}"
    if ! is_positive_integer "$new_watt"; then
        print_error "Wattage must be a positive whole number."; return 1
    fi

    tmp=$(mktemp)
    awk -F, -v OFS=, -v id="$id" -v n="$new_name" -v w="$new_watt" '
        NR>1 && $1==id { $2=n; $3=w }
        { print }
    ' "$APPLIANCES_FILE" > "$tmp" && mv "$tmp" "$APPLIANCES_FILE"

    log_action "EDITED appliance ID $id: $old_name -> $new_name (${new_watt}W)"
    print_info "Appliance updated."
}

delete_appliance() {
    print_header "Delete Appliance"
    choose_appliance || return 1

    local id="$SELECTED_ID" name tmp
    name=$(appliance_name "$id")

    if ! confirm "Delete '$name' and all of its usage records?"; then
        print_info "Cancelled."
        return 0
    fi

    tmp=$(mktemp)
    awk -F, -v id="$id" 'NR==1 || $1!=id' "$APPLIANCES_FILE" > "$tmp" && mv "$tmp" "$APPLIANCES_FILE"

    tmp=$(mktemp)
    awk -F, -v id="$id" 'NR==1 || $2!=id' "$USAGE_FILE" > "$tmp" && mv "$tmp" "$USAGE_FILE"

    log_action "DELETED appliance $name (ID $id) and its usage records"
    print_info "'$name' deleted."
}

appliance_menu() {
    local choice
    while true; do
        print_header "Appliance Management"
        echo "  1) List appliances"
        echo "  2) Add appliance"
        echo "  3) Edit appliance"
        echo "  4) Delete appliance"
        echo "  0) Back to main menu"
        read -r -p "Choose an option: " choice

        case "$(trim "$choice")" in
            1) list_appliances; pause ;;
            2) add_appliance; pause ;;
            3) edit_appliance; pause ;;
            4) delete_appliance; pause ;;
            0) return ;;
            *) print_error "Invalid option."; pause ;;
        esac
    done
}
