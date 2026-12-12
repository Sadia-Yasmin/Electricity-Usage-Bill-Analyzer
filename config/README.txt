CONFIG FOLDER
=============

settings.conf holds the values the bill calculations use:

  RATE_PER_KWH       Price of one kilowatt-hour (kWh). Default: 1.50
  CURRENCY           Currency code shown in reports. Default: GHS
  FIXED_CHARGE       Fixed amount added to each monthly bill. Default: 0
  HIGH_USAGE_PERCENT An appliance is flagged HIGH USE when its share of
                     the monthly total is at or above this value. Default: 25

You can edit the file by hand or use the Settings menu in the program.
If the file is missing, the program uses the default values and shows a
warning. If a value is invalid, the program keeps the default for that
value and shows a warning.
