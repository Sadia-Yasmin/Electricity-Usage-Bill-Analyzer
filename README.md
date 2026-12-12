# Smart Electricity Usage & Bill Analyzer

A menu-driven Bash application that tracks household appliances, records
how long each one runs, and estimates monthly electricity use and bills.
It is built for the CSE 210 Operating Systems Lab Bash project.

## Features

1. Manage appliances: add, list, edit, and delete (with confirmation)
2. Log daily usage per appliance, with validation for hours and dates
3. Show today's consumption, with the estimated cost
4. Monthly bill estimate with a per-appliance breakdown and projection
5. Rank appliances by energy use and flag high-use appliances
6. Compare the energy use and bills of two months
7. Settings menu for rate per kWh, currency, fixed charge, and threshold
8. Export a monthly report to the `reports/` folder
9. Exit

## How the Calculations Work

- Energy per usage record (kWh) = watts x hours / 1000
- Monthly bill = total kWh x rate per kWh + fixed charge

Example: a 100 W fan running 8 hours a day for 30 days uses
100 x 8 x 30 / 1000 = 24 kWh. At 1.50 per kWh the bill for the fan is 36.00.

Bash only handles integers, so `awk` does all the decimal arithmetic.

## Requirements

- A Linux system (Ubuntu or similar)
- Bash 4 or newer
- GNU coreutils (`date` with the `-d` option)
- `awk` (gawk or mawk), `sed`, `grep`, `sort`, `wc`, `mktemp`

Check your Bash version with:

    bash --version

## Setup

1. Get the project (clone the repository or unzip the folder):

       git clone <your-repository-url>
       cd electricity-analyzer

2. Make the main script executable:

       chmod +x electricity.sh

3. Check that the lib and config files are present:

       ls lib config data

## Running the Program

    ./electricity.sh

or

    bash electricity.sh

Use the numbered menu to choose an option. Press Ctrl+C at any time to exit.

## Example Session

    Choose an option [1-9]: 4
    Month (YYYY-MM) [default: 2026-12]: 2026-12

The program prints a table of each appliance's hours and kWh, then the
total energy, the energy charge, and the estimated bill.

## Project Structure

    electricity-analyzer/
    ├── electricity.sh        Main entry point and main menu
    ├── lib/
    │   ├── utils.sh          Messages, validation, config loading, logging
    │   ├── appliances.sh     Appliance add, list, edit, delete
    │   ├── usage.sh          Daily usage logging and today's consumption
    │   ├── billing.sh        Monthly totals, bill estimate, settings
    │   └── reports.sh        Ranking, month comparison, report export
    ├── config/
    │   ├── settings.conf     Rate, currency, fixed charge, threshold
    │   └── README.txt        Explanation of the settings
    ├── data/
    │   ├── appliances.csv    Appliance list (id, name, wattage)
    │   ├── usage.csv         Daily hours per appliance (date, id, hours)
    │   ├── usage.log         History of actions
    │   └── README.txt        Explanation of the data files
    ├── reports/
    │   ├── README.txt        Explanation of the report folder
    │   └── report_YYYY-MM.txt  Exported reports (created on export)
    ├── tests/
    │   └── test_cases.txt    Test cases with expected results
    └── README.md             This file

## Module Responsibilities (Team Split)

| Member | Files | Responsibilities |
|---|---|---|
| 1 | `lib/appliances.sh`, `lib/utils.sh` | Appliance CRUD, validation helpers, logging |
| 2 | `lib/usage.sh` | Usage logging, daily totals, duplicate-day checks |
| 3 | `lib/billing.sh`, `config/` | Monthly kWh, bill estimate, settings |
| 4 | `lib/reports.sh`, `electricity.sh`, `tests/` | Rankings, comparison, export, main menu, testing |

## Validation and Error Handling

- Wattage must be a positive whole number.
- Hours must be between 0 and 24, and a day's total cannot exceed 24.
- Dates must be real and in YYYY-MM-DD format, and cannot be in the future.
- Months must be in YYYY-MM format.
- Appliance IDs must exist before usage can be logged.
- Names cannot be empty, cannot contain commas, and must be unique.
- A missing or invalid setting falls back to a default with a warning.

## Testing

See `tests/test_cases.txt` for 27 test cases covering validation,
calculations, reports, settings, and error handling.

## Limitations

- Estimates assume each appliance runs at its rated wattage. Real devices
  such as refrigerators cycle on and off, so results are approximate.
- The rate is a single flat rate. Many utilities use tiered pricing.
- Usage is entered by hand; there is no automatic meter reading.
- Dates are checked with GNU `date`, so the program is designed for Linux.

## Author Notes

Developed by a CSE 210 team. See the project report for individual
contributions.
