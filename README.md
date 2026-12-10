# Expense Tracker

A command-line expense tracker built with **Bash Shell Scripting**. It
lets users add, view, search, edit, and delete expenses, calculate total
spending, and store records permanently in a CSV file.

## Features

-   **Add Expense** --- save an expense amount, category, and date.
-   **Show All Expenses** --- display all saved expense records.
-   **Search by Date** --- find expenses recorded on a specific date.
-   **Search by Category** --- find expenses by category
    (case-insensitive).
-   **Edit Expense** --- update an existing expense.
-   **Delete Expense** --- remove an expense.
-   **Show Total** --- calculate the total of all recorded expenses.
-   **CSV Persistence** --- save expenses in `expenses.csv` beside the
    script.
-   **Input Validation** --- validate amounts, dates, categories, and
    record numbers.
-   **Record Limit** --- support up to 100 expenses.

## Requirements

-   Bash (with support for lowercase parameter expansion, such as Bash
    4+).
-   `awk`
-   `date` with GNU-style `-d` option.
-   Standard utilities: `mktemp` and `mv`.

## Project Structure

``` text
expense-tracker/
├── expense_tracker.sh
└── expenses.csv          # Created automatically when the program first runs
```

The CSV file is stored in the same directory as the script. If it does
not exist, the program creates it with this header:

``` csv
amount,category,date
```

## Run the Project

1.  Open a terminal and navigate to the directory containing the script.

2.  Make the script executable:

    ``` bash
    chmod +x expense_tracker.sh
    ```

3.  Run it:

    ``` bash
    ./expense_tracker.sh
    ```

    Alternatively, run it with Bash:

    ``` bash
    bash expense_tracker.sh
    ```

## Menu Options

When the program starts, it displays this menu:

``` text
--- Expense Tracker ---
1. Add Expense
2. Show All Expenses
3. Search by Date
4. Search by Category
5. Edit Expense
6. Delete Expense
7. Show Total
8. Exit
```

Choose an option by entering its number and follow the prompts.

## Input Rules

### Amount

-   Must be a positive number.
-   Supports up to two decimal places.
-   Examples: `150`, `99.50`, `1200.75`

### Category

-   Cannot be empty or contain only whitespace.
-   Commas, quotation marks, and newline characters are not accepted.

### Date

-   Must use `YYYY-MM-DD` format.
-   Must be a valid calendar date.
-   Example: `2026-12-10`

### Edit and Delete

-   Select an expense using its displayed list number.
-   The valid range is based on the number of currently stored expenses.

## Data Storage

Expenses are stored in `expenses.csv` in the script's directory. The
file is loaded when the application starts and updated after an expense
is added, edited, or deleted.

The application accepts up to **100 valid expense records**. Invalid CSV
records are skipped with a warning when the file is loaded.

## Implementation Notes

The project demonstrates:

-   Bash arrays for storing amounts, categories, and dates.
-   Functions for separating application operations.
-   `if` statements, `case`, `while`, and `for` loops.
-   Input validation with regular expressions and date checks.
-   CSV file reading and writing.
-   Temporary-file replacement when saving data.
-   Rollback of in-memory changes if an edit or delete cannot be saved.
-   `awk` for validating positive amounts and calculating the total.

## Limitations

-   The CSV format used by this project does not support commas or
    quotation marks inside category names.
-   The application stores an amount but does not assign a currency
    symbol.
-   The application supports up to 100 expenses.
-   Date validation uses the system's `date -d` command, so an
    environment with GNU-compatible `date` is required.

## Future Improvements

Possible enhancements include:

-   Monthly expense reports.
-   Category-wise spending summaries.
-   Highest, lowest, and average expense statistics.
-   CSV backup and restore.
-   Currency display and configurable currency settings.

## Author

**Expense Tracker Project**\
Built as an academic project to practice Bash shell scripting,
functions, arrays, loops, validation, and file handling.
