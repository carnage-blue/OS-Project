#!/usr/bin/env bash

# Expense Tracker with CSV persistence
# CSV file is stored beside this script as expenses.csv.

amounts=()
categories=()
dates=()
max_expenses=100
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
data_file="$script_dir/expenses.csv"

show_expense() {
    local idx=$1
    printf 'Amount: %s, Category: %s, Date: %s\n' \
        "${amounts[$idx]}" "${categories[$idx]}" "${dates[$idx]}"
}

valid_amount() {
    local value=$1

    [[ $value =~ ^[0-9]+([.][0-9]{1,2})?$ ]] || return 1
    awk -v amount="$value" 'BEGIN { exit !(amount > 0) }'
}

valid_date() {
    local value=$1
    local normalized

    [[ $value =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || return 1
    normalized=$(date -d "$value" '+%Y-%m-%d' 2>/dev/null) || return 1
    [[ $normalized == "$value" ]]
}

valid_category() {
    local value=$1

    [[ -n ${value//[[:space:]]/} ]] || return 1
    # Keep fields on one CSV line and avoid ambiguous unquoted CSV fields.
    [[ $value != *','* && $value != *'"'* && $value != *$'\n'* && $value != *$'\r'* ]]
}

save_expenses() {
    local tmp_file
    local i

    tmp_file=$(mktemp "$script_dir/.expenses.XXXXXX") || {
        echo "Error: Could not create a temporary data file."
        return 1
    }

    if ! printf 'amount,category,date\n' > "$tmp_file"; then
        rm -f -- "$tmp_file"
        echo "Error: Could not write expense data."
        return 1
    fi

    for (( i = 0; i < ${#amounts[@]}; i++ )); do
        if ! printf '%s,%s,%s\n' "${amounts[$i]}" "${categories[$i]}" "${dates[$i]}" >> "$tmp_file"; then
            rm -f -- "$tmp_file"
            echo "Error: Could not write expense data."
            return 1
        fi
    done

    if ! mv -f -- "$tmp_file" "$data_file"; then
        rm -f -- "$tmp_file"
        echo "Error: Could not save expenses to $data_file."
        return 1
    fi
}

load_expenses() {
    local amount category dt extra
    local line_number=0

    amounts=()
    categories=()
    dates=()

    if [[ ! -f $data_file ]]; then
        save_expenses || return 1
        return 0
    fi

    while IFS= read -r line || [[ -n $line ]]; do
        ((line_number += 1))

        if (( line_number == 1 )) && [[ $line == 'amount,category,date' ]]; then
            continue
        fi

        IFS=',' read -r amount category dt extra <<< "$line"
        if [[ -n $extra ]] || ! valid_amount "$amount" || \
            ! valid_category "$category" || ! valid_date "$dt"; then
            echo "Warning: Skipping invalid CSV record on line $line_number." >&2
            continue
        fi

        if (( ${#amounts[@]} >= max_expenses )); then
            echo "Warning: Only the first $max_expenses valid expenses were loaded." >&2
            break
        fi

        amounts+=("$amount")
        categories+=("$category")
        dates+=("$dt")
    done < "$data_file"
}

add_expense() {
    local amt=$1
    local cat=$2
    local dt=$3
    local count=${#amounts[@]}

    if (( count >= max_expenses )); then
        echo "Limit reached!"
        return 1
    fi

    if ! valid_amount "$amt"; then
        echo "Invalid amount. Enter a positive number with up to 2 decimal places."
        return 1
    fi
    if ! valid_category "$cat"; then
        echo "Invalid category. It must not be empty or contain commas or quotation marks."
        return 1
    fi
    if ! valid_date "$dt"; then
        echo "Invalid date. Use a real date in YYYY-MM-DD format."
        return 1
    fi

    amounts+=("$amt")
    categories+=("$cat")
    dates+=("$dt")

    if save_expenses; then
        echo "Expense added and saved!"
    else
        unset 'amounts[count]' 'categories[count]' 'dates[count]'
        return 1
    fi
}

show_all() {
    local count=${#amounts[@]}
    local i

    if (( count == 0 )); then
        echo "No expenses."
        return
    fi

    echo ""
    echo "--- All Expenses ---"
    for (( i = 0; i < count; i++ )); do
        printf '%d. ' "$((i + 1))"
        show_expense "$i"
    done
}

search_by_date() {
    local dt=$1
    local count=${#amounts[@]}
    local found=0
    local i

    if ! valid_date "$dt"; then
        echo "Invalid date. Use a real date in YYYY-MM-DD format."
        return 1
    fi

    echo ""
    echo "Expenses on $dt:"
    for (( i = 0; i < count; i++ )); do
        if [[ "${dates[$i]}" == "$dt" ]]; then
            show_expense "$i"
            found=1
        fi
    done

    if (( found == 0 )); then
        echo "No expenses found."
    fi
}

search_by_category() {
    local cat=$1
    local count=${#amounts[@]}
    local found=0
    local i

    if ! valid_category "$cat"; then
        echo "Invalid category."
        return 1
    fi

    echo ""
    echo "Expenses in category $cat:"
    for (( i = 0; i < count; i++ )); do
        if [[ "${categories[$i],,}" == "${cat,,}" ]]; then
            show_expense "$i"
            found=1
        fi
    done

    if (( found == 0 )); then
        echo "No expenses found."
    fi
}

valid_index() {
    local index=$1
    local count=$2

    [[ $index =~ ^[0-9]{1,3}$ ]] || return 1
    # The 10# prefix forces base-10 interpretation, including leading zeroes.
    (( 10#$index >= 1 && 10#$index <= count ))
}

delete_expense() {
    local index=$1
    local count=${#amounts[@]}
    local target
    local old_amounts=("${amounts[@]}")
    local old_categories=("${categories[@]}")
    local old_dates=("${dates[@]}")

    if ! valid_index "$index" "$count"; then
        echo "Invalid index. Enter an expense number from 1 to $count."
        return 1
    fi

    target=$((10#$index - 1))
    unset 'amounts[target]' 'categories[target]' 'dates[target]'
    amounts=("${amounts[@]}")
    categories=("${categories[@]}")
    dates=("${dates[@]}")

    if save_expenses; then
        echo "Deleted and saved!"
    else
        amounts=("${old_amounts[@]}")
        categories=("${old_categories[@]}")
        dates=("${old_dates[@]}")
        echo "Delete was rolled back because saving failed."
        return 1
    fi
}

edit_expense() {
    local index=$1
    local amt=$2
    local cat=$3
    local dt=$4
    local count=${#amounts[@]}
    local target
    local old_amount old_category old_date

    if ! valid_index "$index" "$count"; then
        echo "Invalid index. Enter an expense number from 1 to $count."
        return 1
    fi
    if ! valid_amount "$amt"; then
        echo "Invalid amount. Enter a positive number with up to 2 decimal places."
        return 1
    fi
    if ! valid_category "$cat"; then
        echo "Invalid category. It must not be empty or contain commas or quotation marks."
        return 1
    fi
    if ! valid_date "$dt"; then
        echo "Invalid date. Use a real date in YYYY-MM-DD format."
        return 1
    fi

    target=$((10#$index - 1))
    old_amount=${amounts[$target]}
    old_category=${categories[$target]}
    old_date=${dates[$target]}

    amounts[$target]="$amt"
    categories[$target]="$cat"
    dates[$target]="$dt"

    if save_expenses; then
        echo "Updated and saved!"
    else
        amounts[$target]="$old_amount"
        categories[$target]="$old_category"
        dates[$target]="$old_date"
        echo "Update was rolled back because saving failed."
        return 1
    fi
}

show_total() {
    awk 'BEGIN { sum = 0 }
        { sum += $1 }
        END { printf "Total = %.2f\n", sum }' < <(printf '%s\n' "${amounts[@]}")
}

read_value() {
    local prompt=$1
    printf '\n%s\n' "$prompt"
    IFS= read -r REPLY
}

menu() {
    echo ""
    echo "--- Expense Tracker ---"
    echo "1. Add Expense"
    echo "2. Show All Expenses"
    echo "3. Search by Date"
    echo "4. Search by Category"
    echo "5. Edit Expense"
    echo "6. Delete Expense"
    echo "7. Show Total"
    echo "8. Exit"
    printf "\nChoose: "
}

main() {
    local choice amount cat dt i amt

    if ! load_expenses; then
        echo "Could not initialize expense storage. Exiting."
        return 1
    fi

    echo "Loaded ${#amounts[@]} expense(s) from: $data_file"

    while true; do
        menu
        if ! IFS= read -r choice; then
            echo ""
            echo "Goodbye!"
            break
        fi

        case "$choice" in
            1)
                if ! read_value "Amount: "; then echo "Input ended. Goodbye!"; break; fi
                amount=$REPLY
                if ! read_value "Category: "; then echo "Input ended. Goodbye!"; break; fi
                cat=$REPLY
                if ! read_value "Date (YYYY-MM-DD): "; then echo "Input ended. Goodbye!"; break; fi
                dt=$REPLY
                add_expense "$amount" "$cat" "$dt"
                ;;
            2)
                show_all
                ;;
            3)
                if ! read_value "Date (YYYY-MM-DD): "; then echo "Input ended. Goodbye!"; break; fi
                search_by_date "$REPLY"
                ;;
            4)
                if ! read_value "Category: "; then echo "Input ended. Goodbye!"; break; fi
                search_by_category "$REPLY"
                ;;
            5)
                show_all
                if (( ${#amounts[@]} == 0 )); then continue; fi
                if ! read_value "Expense number to edit: "; then echo "Input ended. Goodbye!"; break; fi
                i=$REPLY
                if ! read_value "New amount: "; then echo "Input ended. Goodbye!"; break; fi
                amt=$REPLY
                if ! read_value "New category: "; then echo "Input ended. Goodbye!"; break; fi
                cat=$REPLY
                if ! read_value "New date (YYYY-MM-DD): "; then echo "Input ended. Goodbye!"; break; fi
                dt=$REPLY
                edit_expense "$i" "$amt" "$cat" "$dt"
                ;;
            6)
                show_all
                if (( ${#amounts[@]} == 0 )); then continue; fi
                if ! read_value "Expense number to delete: "; then echo "Input ended. Goodbye!"; break; fi
                delete_expense "$REPLY"
                ;;
            7)
                show_total
                ;;
            8)
                echo "Goodbye!"
                break
                ;;
            *)
                echo "Invalid choice! Please choose 1-8."
                ;;
        esac
    done
}

main "$@"
