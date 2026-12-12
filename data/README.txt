DATA FOLDER - FILE DESCRIPTIONS
===============================

This folder holds all the data the program reads and writes. The files are
plain text, so you can open them in any editor. Do not add spaces around
commas, and do not put commas inside names.


1. appliances.csv
-----------------
Stores one row per electrical appliance.

Columns:  id , name , wattage
  id      - unique whole number, assigned automatically when you add an appliance
  name    - appliance name (no commas)
  wattage - power rating in watts (W), a whole number

Example row:  1,Refrigerator,150
Meaning: the refrigerator is rated at 150 W.


2. usage.csv
------------
Stores how many hours each appliance ran on each day.

Columns:  date , appliance_id , hours
  date         - YYYY-MM-DD
  appliance_id - the id from appliances.csv
  hours        - hours used that day (0 to 24, decimals allowed, e.g. 2.5)

Example row:  2026-12-01,2,8
Meaning: the ceiling fan ran for 8 hours on 1 December 2026.

Several rows for the same appliance and date are allowed, but their
hours must add up to 24 or less.


3. usage.log
------------
A history of actions in the program. Each line has a timestamp, followed
by the action. The program appends to this file and never rewrites it.

Format:  YYYY-MM-DD HH:MM ACTION details

Example line:
2026-12-01 21:30 ADDED usage Refrigerator 24h on 2026-12-01

The log is useful for checking what changed and when, and for debugging.


How the energy numbers are calculated
-------------------------------------
Energy (kWh) for one usage row = wattage x hours / 1000

Example: a 75 W fan used for 8 hours
  75 x 8 / 1000 = 0.6 kWh

The monthly bill is:
  total kWh x rate per kWh + fixed monthly charge
