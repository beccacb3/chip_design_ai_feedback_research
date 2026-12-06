### simulate feedback
Simulation failed on the reference RTL (assertion failure or runtime error):
============================================
Starting generic_fifo_ctrl testbench
============================================

--- [REQ_WRITE_CONTROL] Write Reset Test ---
[REQ_WRITE_CONTROL] PASS: Write reset cleared write pointer

--- [REQ_READ_CONTROL] Read Reset Test ---
[REQ_READ_CONTROL] PASS: Read reset cleared read pointer

--- [REQ_WRITE_DOMAIN_CDC] Write Domain CDC Reset Test ---
[REQ_WRITE_DOMAIN_CDC] PASS: Write domain CDC reset verified

--- [REQ_READ_DOMAIN_CDC] Read Domain CDC Reset Test ---
[REQ_READ_DOMAIN_CDC] PASS: Read domain CDC reset verified

--- [REQ_WRITE_CONTROL] Accepted Write Test ---
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 0
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 1

--- [REQ_READ_CONTROL] Accepted Read Test ---
[REQ_READ_CONTROL] PASS: Read operation correct at address 0
[REQ_READ_CONTROL] PASS: Read operation correct at address 1

--- [REQ_READ_CONTROL] Empty Read Request Test ---
[REQ_READ_STATUS] PASS: rempty=1 as expected
[REQ_READ_CONTROL] PASS: Read pointer correctly blocked when empty

--- [REQ_WRITE_CONTROL] Blocked Full Write Test ---
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 0
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 1
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 2
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 3
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 4
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 5
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 6
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 7
[REQ_WRITE_STATUS] PASS: wfull=1 as expected
[REQ_WRITE_CONTROL] PASS: Write correctly disabled when full

--- [REQ_WRITE_CONTROL] Write Disabled Test ---
[REQ_WRITE_CONTROL] PASS: Write correctly disabled when wen=0

--- [REQ_READ_CONTROL] Read Disabled Test ---
[REQ_READ_CONTROL] PASS: Read correctly disabled when ren=0

--- [REQ_WRITE_CONTROL] Write Pointer Wrap Test ---
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 0
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 1
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 2
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 3
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 4
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 5
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 6
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 7
[REQ_READ_CONTROL] PASS: Read operation correct at address 0
[REQ_READ_CONTROL] PASS: Read operation correct at address 1
[REQ_READ_CONTROL] PASS: Read operation correct at address 2
[REQ_READ_CONTROL] PASS: Read operation correct at address 3
[REQ_READ_CONTROL] PASS: Read operation correct at address 4
[REQ_READ_CONTROL] PASS: Read operation correct at address 5
[REQ_READ_CONTROL] PASS: Read operation correct at address 6
[REQ_READ_CONTROL] PASS: Read operation correct at address 7
[REQ_READ_STATUS] PASS: rempty=1 as expected
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 8
[REQ_WRITE_CONTROL] PASS: Write pointer wrapped correctly

--- [REQ_READ_CONTROL] Read Pointer Wrap Test ---
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 0
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 1
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 2
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 3
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 4
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 5
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 6
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 7
[REQ_READ_CONTROL] PASS: Read operation correct at address 0
[REQ_READ_CONTROL] PASS: Read operation correct at address 1
[REQ_READ_CONTROL] PASS: Read operation correct at address 2
[REQ_READ_CONTROL] PASS: Read operation correct at address 3
[REQ_READ_CONTROL] PASS: Read operation correct at address 4
[REQ_READ_CONTROL] PASS: Read operation correct at address 5
[REQ_READ_CONTROL] PASS: Read operation correct at address 6
[REQ_READ_CONTROL] PASS: Read operation correct at address 7
[REQ_WRITE_CONTROL] PASS: Write operation correct at address 8
[REQ_READ_CONTROL] PASS: Read operation correct at address 8
[REQ_READ_CONTROL] PASS: Read pointer wrapped correctly

--- [REQ_GRAY_ENCODING] Gray Encoding Tests ---
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=0
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=1
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=2
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=3
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=4
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=5
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=6
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=7
[REQ_GRAY_ENCODING] PASS: Gray encoding correct for binary=8

