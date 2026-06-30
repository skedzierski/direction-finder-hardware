#!/bin/bash

FILE_NAMES="obj_at_deg0.bin obj_at_deg45.bin obj_at_deg90.bin obj_at_deg135.bin obj_at_deg180.bin obj_at_deg225.bin obj_at_deg270.bin obj_at_deg315.bin"

for f in $FILE_NAMES 
do
    pushd ../usb3tx || exit
    ./usb3tx -d "$f" &
    popd || exit
    time ../venv/bin/python test_df.py "$f" &
    wait
    # pushd ../usb3tx || exit
    # ./usb3tx -d "$f" &
    # popd || exit
    # time ../venv/bin/python test_energy.py "$f" &
    # wait
done