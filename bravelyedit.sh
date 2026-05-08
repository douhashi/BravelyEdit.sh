#!/bin/bash

# AZAHAR SDMC ROOT (LINUX). OVERRIDE WITH `SDMC_ROOT=...` IF YOUR INSTALL DIFFERS.
SDMC_ROOT="${SDMC_ROOT:-$HOME/.local/share/azahar-emu/sdmc/Nintendo 3DS}"

# LOCATES THE COLONY*.sav DIRECTORY UNDER title/00040000/<TitleID>/data/00000001
# AUTO-DETECTS BOTH BRAVELY DEFAULT (US/EU, 000fc500) AND
# BRAVELY DEFAULT: FOR THE SEQUEL (JP, e.g. 000db600) — WHATEVER IS PRESENT.
shopt -s nullglob
candidates=("$SDMC_ROOT"/*/*/title/00040000/*/data/*/COLONY0.sav)
shopt -u nullglob

if [ "${#candidates[@]}" -eq 0 ]; then
  echo "Couldn't find any COLONY0.sav under $SDMC_ROOT."
  echo "Make sure Azahar is installed and you've started a new save in Bravely Default / For the Sequel."
  exit 1
fi

# IF MULTIPLE TITLE IDS HAVE COLONY0.sav, LET THE USER PICK ONE.
if [ "${#candidates[@]}" -gt 1 ]; then
  echo "Found multiple Bravely Default save folders:"
  i=1
  for c in "${candidates[@]}"; do
    tid=$(echo "$c" | sed -nE 's#.*/title/00040000/([^/]+)/.*#\1#p')
    echo "  $i) Title ID: $tid"
    i=$((i+1))
  done
  echo "Which one would you like to edit?"
  read -r pick
  if [ "$pick" -lt 1 ] || [ "$pick" -gt "${#candidates[@]}" ]; then
    echo "Invalid choice." && exit 1
  fi
  savedir=$(dirname "${candidates[$((pick-1))]}")
else
  savedir=$(dirname "${candidates[0]}")
fi

# READS SAVE SLOT TO EDIT
echo "What is the save file you'd like to edit?"
echo "(enter 1, 2, or 3)"
read -r savefile
case "$savefile" in
  1) savepath="$savedir/COLONY0.sav" ;;
  2) savepath="$savedir/COLONY1.sav" ;;
  3) savepath="$savedir/COLONY2.sav" ;;
  *) echo "That is not a known save file." && exit 1 ;;
esac

# CHECKS WHETHER FILE EXISTS
if [ ! -f "$savepath" ]; then echo "Couldn't find $savepath." && exit 1; fi

# FETCHES CURRENT POPULATION COUNT
prehexcount=$(xxd -p -s 4 -l 1 "$savepath")
predeccount=$((16#${prehexcount}))
echo "Norende Village currently has $predeccount residents."

# READS THE DESIRED POPULATION COUNT IN DECIMAL
echo "How many Norende Village residents would you like?"
echo "(enter an integer between 1 and 255)"
read -r deccount
if [ "$deccount" -lt 1 ]; then
  echo "Norende's population cannot be lower than 1." && exit 1
elif [ "$deccount" -gt 255 ]; then
  echo "This script does not support populations greater than 255." && exit 1
fi

# CONVERTS DECIMAL TO HEXADECIMAL
hexcount=$(printf "%02X" "$deccount")

# WRITES HEXADECIMAL TO SAVE FILE
printf '%s' "$hexcount" | xxd -r -p | dd of="$savepath" bs=1 seek=4 count=1 conv=notrunc status=none
echo "Norende Village now has $deccount residents."
