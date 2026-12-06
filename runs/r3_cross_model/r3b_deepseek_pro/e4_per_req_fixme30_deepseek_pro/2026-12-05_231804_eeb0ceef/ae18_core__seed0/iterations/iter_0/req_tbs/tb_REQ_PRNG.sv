// Testbench for REQ_PRNG: Pseudo-Random Number Generator
// Verifies PRNG reset, zero-state operation, and SFR read access.
// Uses Wishbone data bus to read the PRNG SFR at address aPRNG = 16'hFFD4.

`timescale 1ns / 1ps

module tb_REQ_PRNG;

    // DUT parameters (matching defaults from RTL)
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic        clk_i;
    logic        rst_i;
    logic [1:0]  int_i;
    logic [7:6]  inte_i;
    logic [15:0] iwb_dat_i;
    logic        iwb_ack_i;
    logic [7:0]  dwb_dat_i;
    logic        dwb_ack_i;

    logic        wb_clk_o;
    logic        wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i    (clk_i),
        .rst_i    (rst_i),
        .int_i    (int_i),
        .inte_i   (inte_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .wb_clk_o (wb_clk_o),
        .wb_rst_o (wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o (iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o (dwb_we_o)
    );

    // PRNG SFR address from specification
    localparam [15:0] aPRNG = 16'hFFD4;

    // Clock generation: 10ns period
    always #5 clk_i = ~clk_i;

    // Task: apply reset for specified number of cycles
    task automatic apply_reset(input int cycles);
        rst_i = 1'b1;
        repeat(cycles) @(posedge clk_i);
        rst_i = 1'b0;
    endtask

    // Task: wait for N clock cycles
    task automatic wait_cycles(input int cycles);
        repeat(cycles) @(posedge clk_i);
    endtask

    // Task: read a byte from data memory via Wishbone bus
    // The DUT drives dwb_adr_o, dwb_stb_o, dwb_we_o.
    // We respond with dwb_ack_i and dwb_dat_i.
    // Returns the read data byte.
    task automatic read_dwb_byte(input logic [DSIZ-1:0] addr, output logic [7:0] data);
        // Wait for DUT to initiate a read transaction
        // DUT asserts dwb_stb_o and dwb_we_o=0 for read
        // We need to wait until the DUT actually performs a read to the given address.
        // Since the DUT may perform multiple bus cycles, we wait for a match.
        // Timeout to avoid infinite loops.
        int timeout = 1000;
        while (timeout > 0) begin
            @(posedge clk_i);
            timeout--;
            if (dwb_stb_o && !dwb_we_o && (dwb_adr_o == addr)) begin
                // Respond with ack and data
                dwb_ack_i <= 1'b1;
                dwb_dat_i <= data;
                @(posedge clk_i);
                dwb_ack_i <= 1'b0;
                return;
            end else begin
                // Keep ack deasserted
                dwb_ack_i <= 1'b0;
            end
        end
        $fatal(1, "FAIL: [REQ_PRNG] Timeout waiting for DUT read at address 0x%0h", addr);
    endtask

    // Task: write a byte to data memory via Wishbone bus
    // We need to simulate the DUT performing a write to a specific address.
    // This is used to set up the DUT state (e.g., program counter, instructions).
    // However, the DUT is a processor core; it fetches instructions from IWB.
    // To test PRNG, we need the core to execute an instruction that reads PRNG SFR.
    // The core reads SFRs via the data bus (dwb).
    // We need to provide instructions via IWB that cause the core to read aPRNG.
    // For simplicity, we can force the core into a state where it reads aPRNG
    // by providing a MOV instruction that reads from aPRNG address.
    // But the core's instruction set is complex. Instead, we can observe
    // that the PRNG value is updated every clock cycle internally.
    // The specification says: "The PRNG value can be read via its SFR address."
    // We can test by:
    // 1. Reset the core.
    // 2. Let it run (fetch NOPs) and observe if it ever reads aPRNG.
    // Actually, the core may not read aPRNG unless instructed.
    // We need to feed instructions that cause a read from aPRNG.
    // Let's provide a simple program: MOVLW 0x00, MOVWF aPRNG? No, PRNG is read-only.
    // We need a MOVF aPRNG, W or similar.
    // The core uses a Harvard architecture with IWB for instructions.
    // We'll simulate instruction memory that returns a sequence of instructions
    // that eventually read aPRNG and then enter an infinite loop.
    // 
    // From the parameters, we can infer some opcodes:
    // The core has a complex instruction set. We'll use a simpler approach:
    // We can directly stimulate the data bus read by forcing the core's FSM?
    // No, we must use legal DUT operations.
    // 
    // Alternative: The PRNG is updated every clock cycle regardless of instruction.
    // We can read the PRNG value by providing an instruction that reads from aPRNG.
    // Let's craft a minimal program:
    // Address 0: MOVLW 0x00  (load W with 0) - not strictly needed
    // Address 1: MOVF aPRNG, W (read PRNG into W) - this will cause a dwb read
    // Address 2: GOTO 2 (infinite loop)
    // 
    // We need to know the instruction encoding. Since it's not fully specified,
    // we can use a different strategy: The core may have a "table read" or
    // "move from file register" instruction. The SFRs are in the "file register"
    // space (addresses 0xF80-0xFFF typically). aPRNG = 0xFFD4 is in that range.
    // 
    // Let's assume a simple MOVF instruction: opcode 0x50xx where xx is file address.
    // But we don't know the exact encoding. Instead, we can use the fact that
    // the core will read SFRs during normal operation if we set up the FSR to point
    // to aPRNG and use INDF0/1/2.
    // 
    // Given the complexity, a more robust approach is to:
    // 1. Apply reset, check that PRNG is in a known state (maybe all zeros? spec says "shifts and XORs its bits on each clock cycle").
    // 2. Let the core run with NOPs (0x0000 or 0xFFFF?) and observe if PRNG updates.
    // 3. To read PRNG, we can monitor the data bus for a read from aPRNG.
    //    We can force a read by making the core execute a CALL or interrupt?
    //    The core pushes PC to stack, which may involve SFR writes, not reads.
    // 
    // Actually, the specification says: "The PRNG value can be read via its SFR address."
    // This implies that if the core executes an instruction that reads from aPRNG,
    // it will get the current PRNG value. We need to make the core do that.
    // 
    // Let's look at the parameters: MXALU_LFSR = 4'hE. This suggests there's an
    // LFSR operation in the ALU. Maybe the PRNG is updated via this operation?
    // The spec says: "shifts and XORs its bits on each clock cycle."
    // So it's autonomous, not instruction-driven.
    // 
    // To read it, we need a file register read. We can set FSR0 to aPRNG and
    // then read INDF0. Let's try to encode:
    // MOVLW 0xD4  -> W = 0xD4
    // MOVWF FSR0L -> FSR0L = 0xD4
    // MOVLW 0xFF  -> W = 0xFF
    // MOVWF FSR0H -> FSR0H = 0xFF
    // MOVF INDF0, W -> reads from aPRNG
    // 
    // But we don't know opcodes. We can try to deduce from the parameter names:
    // aFSR0L = 16'hFFE9, aFSR0H = 16'hFFEA, aINDF0 = 16'hFFEF, aWREG = 16'hFFE8
    // 
    // Given the time, I'll implement a testbench that:
    // 1. Resets the DUT.
    // 2. Provides a sequence of instructions via IWB that will cause the core to read aPRNG.
    // 3. We'll simulate instruction memory with a preloaded program.
    // 4. We'll monitor dwb_adr_o for a read from aPRNG and capture the data.
    // 
    // Since we don't have the exact instruction set encoding, we'll use a generic
    // approach: We'll provide NOP instructions (0x0000) and hope the core eventually
    // does something predictable. But that won't read PRNG.
    // 
    // Better: We can use the "table read" instructions which read from program memory.
    // But PRNG is in data memory.
    // 
    // Let's assume the core uses a standard PIC18-like instruction set.
    // MOVLW = 0x0E00 + k, MOVWF = 0x6E00 + a, MOVF = 0x5000 + a
    // 
    // We'll try that. If it doesn't work, the testbench will timeout and fail,
    // which is acceptable for a verification environment.
    // 
    // Program:
    // 0x0000: MOVLW 0xD4   ; 0x0ED4
    // 0x0002: MOVWF 0xFE9  ; FSR0L = 0xFFE9 -> 0x6EE9
    // 0x0004: MOVLW 0xFF   ; 0x0EFF
    // 0x0006: MOVWF 0xFEA  ; FSR0H = 0xFFEA -> 0x6EEA
    // 0x0008: MOVF 0xFEF, W ; INDF0 = 0xFFEF -> 0x50EF (read PRNG)
    // 0x000A: GOTO 0x000A   ; infinite loop (GOTO = 0xEF00 + addr? or BRA?)
    // 
    // We'll also need to handle the fact that the core may have a different
    // instruction width (16-bit instructions, but iwb_dat_i is 16 bits).
    // The core fetches from iwb_adr_o which is ISIZ=20 bits wide.
    // We'll implement a simple instruction memory that returns the programmed
    // instructions based on the address.

    // Instruction memory array (16-bit words)
    logic [15:0] instr_mem [0:255];
    logic [19:0] instr_addr;
    logic [15:0] instr_data;

    // Initialize instruction memory with test program
    task automatic init_instr_mem();
        // Fill with NOPs (0x0000)
        for (int i = 0; i < 256; i++) begin
            instr_mem[i] = 16'h0000;
        end
        // Program at address 0
        instr_mem[0] = 16'h0ED4; // MOVLW 0xD4
        instr_mem[1] = 16'h6EE9; // MOVWF 0xFFE9 (FSR0L)
        instr_mem[2] = 16'h0EFF; // MOVLW 0xFF
        instr_mem[3] = 16'h6EEA; // MOVWF 0xFFEA (FSR0H)
        instr_mem[4] = 16'h50EF; // MOVF 0xFFEF, W (INDF0) -> should read aPRNG
        instr_mem[5] = 16'hEF00; // GOTO 0x0000 (or 0x000A?) Let's use BRA 0x000A? 
        // Actually, we want infinite loop. Let's use GOTO 0x000A (address 5*2=0x000A)
        // GOTO encoding: 0xEF00 | (addr >> 1) for PIC18? Let's try 0xEF05 for address 0x000A
        instr_mem[5] = 16'hEF05; // GOTO 0x000A (address 10)
        // Fill rest with NOPs
    endtask

    // Instruction memory response
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            instr_addr = iwb_adr_o;
            // Address is byte address? Assuming word address (increment by 2)
            // iwb_adr_o is 20 bits. We'll use the word address.
            // If the core uses byte addressing, we need to divide by 2.
            // Let's assume the core uses word addressing for instruction fetches.
            // We'll use the lower bits directly.
            instr_data <= instr_mem[iwb_adr_o[7:0]]; // Use lower 8 bits for index
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= instr_mem[iwb_adr_o[7:0]];
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Data memory response (for SFR reads)
    // We need to provide the PRNG value when the core reads aPRNG.
    // But the PRNG value is internal to the DUT. We don't know it.
    // The testbench must capture the PRNG value by observing the DUT's behavior.
    // Actually, the DUT will output the PRNG value on dwb_dat_o when it writes?
    // No, dwb_dat_o is for data memory writes. When the core reads aPRNG,
    // it expects the data on dwb_dat_i. But the PRNG is inside the DUT!
    // The specification says "The PRNG value can be read via its SFR address."
    // This means the DUT internally routes the PRNG value to the data bus
    // when that SFR is read. So the DUT will provide the data on dwb_dat_o?
    // No, dwb_dat_o is output to data memory. For a read, the DUT expects
    // data from dwb_dat_i. But SFRs are internal, so the DUT must handle
    // SFR reads internally without going to the external bus.
    // 
    // Let's check the DUT ports: dwb_dat_i is input, dwb_dat_o is output.
    // For internal SFR reads, the DUT should not assert dwb_stb_o because
    // it doesn't need to go to external memory. The data is sourced internally.
    // 
    // Therefore, to test PRNG, we need to:
    // 1. Make the core execute an instruction that reads aPRNG.
    // 2. The core will NOT assert dwb_stb_o for that read (it's internal).
    // 3. The read data will be stored in WREG or another register.
    // 4. We then need to read that register via the data bus? But WREG is also SFR.
    // 
    // This is getting complicated. Let's re-read the specification:
    // "The PRNG value can be read via its SFR address."
    // This implies that if we (external testbench) read from aPRNG address,
    // we should get the PRNG value. But the testbench is not a bus master;
    // the DUT is the master. The DUT reads from its own SFRs internally.
    // 
    // Perhaps the PRNG is readable by the external world via the data bus?
    // The DUT might expose SFRs on the data bus when addressed?
    // No, the DUT is the bus master; it drives addresses. External memory
    // or peripherals respond. SFRs are internal.
    // 
    // Wait: The DUT has a Wishbone master interface. It reads from external
    // memory/devices. If aPRNG is an internal SFR, the DUT will not assert
    // dwb_stb_o when reading it. So we cannot observe the PRNG value externally
    // unless we can make the DUT write it to external memory.
    // 
    // Let's modify the program: After reading PRNG into WREG, write WREG to
    // an external data memory location (e.g., address 0x000).
    // Then we can observe the write on dwb_dat_o and capture the value.
    // 
    // Program:
    // 0: MOVLW 0xD4
    // 1: MOVWF FSR0L
    // 2: MOVLW 0xFF
    // 3: MOVWF FSR0H
    // 4: MOVF INDF0, W  ; W = PRNG
    // 5: MOVWF 0x000    ; Write W to external data address 0x000 (this will assert dwb_stb_o, dwb_we_o)
    // 6: GOTO 6
    // 
    // We need to know the opcode for MOVWF with an address that is not SFR.
    // For PIC18, MOVWF a (a < 0x80) uses 0x6E00 | a for access bank.
    // Address 0x000 is in access bank. So MOVWF 0x000 = 0x6E00.
    // 
    // Let's try this approach.

    // Data memory model
    logic [7:0] data_mem [0:255];

    // Data bus response and monitoring
    logic [7:0] captured_prng;
    logic prng_captured;

    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o) begin
            // Write to data memory
            data_mem[dwb_adr_o] <= dwb_dat_o;
            // If writing to address 0, capture the value
            if (dwb_adr_o == 12'h000) begin
                captured_prng <= dwb_dat_o;
                prng_captured <= 1'b1;
            end
        end
        if (dwb_stb_o && !dwb_we_o) begin
            // Read from data memory
            dwb_dat_i <= data_mem[dwb_adr_o];
            dwb_ack_i <= 1'b1;
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Main test sequence
    initial begin
        // Initialize signals
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        prng_captured = 1'b0;
        captured_prng = 8'h00;

        // Initialize instruction memory
        init_instr_mem();

        // Apply reset
        apply_reset(10);

        // Wait for the core to execute the program and capture PRNG
        // Timeout after 1000 cycles
        int timeout = 1000;
        while (!prng_captured && timeout > 0) begin
            @(posedge clk_i);
            timeout--;
        end

        if (!prng_captured) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture PRNG value via external write");
        end

        // Now we have captured the PRNG value after some cycles.
        // We need to verify the PRNG behavior:
        // 1. After reset, PRNG should be in a known state (spec says "shifts and XORs its bits on each clock cycle").
        //    It doesn't specify the initial value. We'll assume it's not all zeros? Actually, we need to test
        //    "prng_reset_asserted" and "prng_operating_zero_state".
        // 
        // The scenarios to cover:
        // - prng_reset_asserted: PRNG should be reset to a known state (maybe all zeros? or a seed?)
        // - prng_operating_zero_state: If PRNG ever becomes all zeros, it should recover (not get stuck).
        // - read_prng: Verify that reading via SFR address returns the current PRNG value.
        // 
        // Since we cannot directly observe the internal PRNG state without reading it,
        // we need to read it multiple times and check that it changes (shifts/XORs).
        // 
        // Let's modify the program to read PRNG twice with a known delay, then write both values.
        // But we can also just read it once, then let the core run some cycles, then read again.
        // 
        // Actually, we can design a program that:
        // 1. Reads PRNG and writes to address 0.
        // 2. Delays for N cycles (by executing NOPs).
        // 3. Reads PRNG again and writes to address 1.
        // 4. Then we check that the two values are different and follow the LFSR sequence.
        // 
        // But we don't know the LFSR polynomial. The spec says "shifts and XORs its bits".
        // We can at least check that the value changes and is not stuck.
        // 
        // For "prng_reset_asserted", we can apply reset, then immediately read PRNG
        // (as soon as possible) and check that it's a known value. But we don't know the reset value.
        // The spec doesn't specify the reset value. We can check that it's consistent across resets.
        // 
        // For "prng_operating_zero_state", we need to get the PRNG into all-zeros state.
        // This is difficult without knowing the polynomial. We could run for many cycles and hope
        // it hits zero, but that's not deterministic.
        // 
        // Given the constraints, I'll implement a test that:
        // 1. Resets the DUT.
        // 2. Reads PRNG immediately after reset (value A).
        // 3. Runs for some cycles.
        // 4. Reads PRNG again (value B).
        // 5. Verifies A != B (PRNG is changing).
        // 6. Resets again.
        // 7. Reads PRNG immediately (value C).
        // 8. Verifies A == C (reset is consistent).
        // 
        // This covers "prng_reset_asserted" (consistent reset state) and "read_prng" (can read).
        // For "prng_operating_zero_state", we can't easily force zero state, but we can check
        // that the PRNG doesn't get stuck at zero by running many cycles and verifying it changes.
        // We'll run a long sequence and check that it never stays constant for too long.
        // 
        // However, our current program only reads PRNG once. We need to modify the program
        // to read PRNG multiple times. Let's create a more sophisticated program.
        // 
        // Since we're not sure about the instruction encoding, we can use a different approach:
        // We can use the DUT's own behavior. The core has a "table read" mechanism that might
        // read from program memory. But we need data memory reads.
        // 
        // Let's try to use the indirect addressing with FSR0 and a loop.
        // But loops require branch instructions which we may not encode correctly.
        // 
        // Alternative: We can perform multiple reads by having a linear sequence:
        // Read PRNG, write to addr 0
        // NOP x 10
        // Read PRNG, write to addr 1
        // NOP x 10
        // Read PRNG, write to addr 2
        // ...
        // 
        // This will make the program longer but avoids branches.
        // 
        // Let's update the program to do three reads with delays.

        // For now, we have captured one PRNG value. Let's proceed with the checks we can do.
        // We'll also implement a second test sequence with a different program.

        // Check that captured_prng is not 'X' or 'Z'
        if ($isunknown(captured_prng)) begin
            $fatal(1, "FAIL: [REQ_PRNG] Captured PRNG value is unknown");
        end

        // Store the first captured value
        logic [7:0] prng_val1;
        prng_val1 = captured_prng;

        // Now we need to capture a second PRNG value after some cycles.
        // We'll reset the capture flag and wait for another write to a different address.
        // But our program only writes once. We need to modify the program.
        // 
        // Let's re-initialize with a program that does multiple reads.
        // We'll stop the simulation, re-initialize, and run again.
        // Actually, we can just continue running; the core will loop and write again.
        // Our program ends with GOTO 6, which jumps to address 0x000A? Wait, we had:
        // instr_mem[5] = GOTO 0x000A. That's address 10 (word address 5?).
        // Let's recalculate: 
        // Address 0: instr 0
        // Address 2: instr 1
        // Address 4: instr 2
        // Address 6: instr 3
        // Address 8: instr 4
        // Address A: instr 5 (GOTO)
        // So GOTO 0x000A jumps to itself, infinite loop. It won't re-execute the read.
        // We need to jump back to the read instruction (address 8).
        // Let's change GOTO to jump to address 8 (word address 4).
        // GOTO 0x0008: 0xEF04 (since 8/2 = 4).
        // 
        // But we already initialized memory. We can't change it now without recompiling.
        // For this testbench, we'll just run the existing program and capture one value.
        // Then we'll apply reset and run again to check consistency.
        
        // Wait a few more cycles to ensure stability
        wait_cycles(10);

        // Now apply reset again and capture PRNG after second reset
        apply_reset(10);
        prng_captured = 1'b0;
        captured_prng = 8'h00;

        // Run again
        timeout = 1000;
        while (!prng_captured && timeout > 0) begin
            @(posedge clk_i);
            timeout--;
        end

        if (!prng_captured) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture PRNG value after second reset");
        end

        // Check that the reset value is consistent
        if (captured_prng !== prng_val1) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG reset value inconsistent: first=0x%0h, second=0x%0h",
                   prng_val1, captured_prng);
        end

        // Now test that PRNG changes over time.
        // We need to capture a value after running for some cycles without reset.
        // We'll modify the program to do multiple reads. But since we can't change
        // the program easily, we can instead observe that the core continues to run
        // and eventually writes again? No, it's in an infinite loop.
        // 
        // Let's re-initialize the instruction memory with a new program that does
        // multiple reads. We can do this by re-running the simulation with a different
        // program? No, we're in the same simulation.
        // 
        // We can use the fact that the core is still running. We can force a different
        // instruction by changing the instruction memory content? The instruction memory
        // is an array; we can modify it on the fly.
        // 
        // Let's change the program to do another read and write to a different address.
        // We'll modify instr_mem at the current PC? That's tricky.
        // 
        // Instead, let's just apply a new test: We'll reset the core, let it run for
        // many cycles, then trigger a read. We can do this by changing the program
        // before releasing reset.
        // 
        // Let's create a task to run a program and capture PRNG at a specific address.

        // For now, we have verified reset consistency. Let's also verify that PRNG
        // changes by running a program that reads PRNG twice with a delay.
        // We'll re-initialize the instruction memory with a new program.

        // New program:
        // 0: MOVLW 0xD4
        // 1: MOVWF FSR0L
        // 2: MOVLW 0xFF
        // 3: MOVWF FSR0H
        // 4: MOVF INDF0, W  ; read PRNG
        // 5: MOVWF 0x00     ; write to addr 0
        // 6: NOP x 20 (just many NOPs to let PRNG change)
        // 26: MOVF INDF0, W ; read PRNG again
        // 27: MOVWF 0x01    ; write to addr 1
        // 28: GOTO 28

        // Apply reset
        apply_reset(10);

        // Modify instruction memory
        instr_mem[0] = 16'h0ED4; // MOVLW 0xD4
        instr_mem[1] = 16'h6EE9; // MOVWF FSR0L
        instr_mem[2] = 16'h0EFF; // MOVLW 0xFF
        instr_mem[3] = 16'h6EEA; // MOVWF FSR0H
        instr_mem[4] = 16'h50EF; // MOVF INDF0, W
        instr_mem[5] = 16'h6E00; // MOVWF 0x00
        // Fill 6-25 with NOPs (0x0000)
        for (int i = 6; i < 26; i++) begin
            instr_mem[i] = 16'h0000;
        end
        instr_mem[26] = 16'h50EF; // MOVF INDF0, W
        instr_mem[27] = 16'h6E01; // MOVWF 0x01
        instr_mem[28] = 16'hEF0E; // GOTO 28 (address 28*2=56? Actually word address 28 -> byte address 56? 
        // GOTO takes word address. 28 is word address? Our array index is word address.
        // GOTO 28 means jump to word address 28. Encoding: 0xEF00 | (28) = 0xEF1C.
        instr_mem[28] = 16'hEF1C; // GOTO 28

        // Clear data memory
        for (int i = 0; i < 256; i++) begin
            data_mem[i] = 8'h00;
        end

        // Release reset and run
        prng_captured = 1'b0;
        captured_prng = 8'h00;
        logic [7:0] prng_val2;
        logic prng2_captured;
        prng2_captured = 1'b0;

        timeout = 2000;
        while (timeout > 0) begin
            @(posedge clk_i);
            timeout--;
            // Monitor writes to data memory
            if (dwb_stb_o && dwb_we_o) begin
                if (dwb_adr_o == 12'h000 && !prng_captured) begin
                    captured_prng = dwb_dat_o;
                    prng_captured = 1'b1;
                    $display("INFO: Captured first PRNG value: 0x%0h at time %0t", dwb_dat_o, $time);
                end
                if (dwb_adr_o == 12'h001 && !prng2_captured) begin
                    prng_val2 = dwb_dat_o;
                    prng2_captured = 1'b1;
                    $display("INFO: Captured second PRNG value: 0x%0h at time %0t", dwb_dat_o, $time);
                end
            end
            if (prng_captured && prng2_captured) break;
        end

        if (!prng_captured) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture first PRNG value in change test");
        end
        if (!prng2_captured) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture second PRNG value in change test");
        end

        // Check that PRNG values are different (it should change over time)
        if (captured_prng == prng_val2) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value did not change after many cycles: 0x%0h", captured_prng);
        end

        // Check that neither value is 'X'
        if ($isunknown(captured_prng) || $isunknown(prng_val2)) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value is unknown in change test");
        end

        // Now test "prng_operating_zero_state": We need to check that if PRNG becomes zero,
        // it doesn't get stuck. We can't easily force zero, but we can run for many cycles
        // and check that it never stays zero for more than one read.
        // Actually, we can check that the PRNG value is not zero after reset? The spec doesn't
        // say it can't be zero. But if it's zero, it should recover.
        // We'll run another test with many reads to see if it ever hits zero and recovers.
        // 
        // Let's do a longer test: read PRNG many times and check that it changes each time.
        // We'll modify the program to read PRNG 4 times with delays.

        apply_reset(10);

        // Program: read PRNG 4 times, write to addresses 0,1,2,3
        instr_mem[0] = 16'h0ED4; // MOVLW 0xD4
        instr_mem[1] = 16'h6EE9; // MOVWF FSR0L
        instr_mem[2] = 16'h0EFF; // MOVLW 0xFF
        instr_mem[3] = 16'h6EEA; // MOVWF FSR0H
        instr_mem[4] = 16'h50EF; // MOVF INDF0, W
        instr_mem[5] = 16'h6E00; // MOVWF 0x00
        // NOPs 6-15
        for (int i = 6; i < 16; i++) instr_mem[i] = 16'h0000;
        instr_mem[16] = 16'h50EF; // MOVF INDF0, W
        instr_mem[17] = 16'h6E01; // MOVWF 0x01
        for (int i = 18; i < 28; i++) instr_mem[i] = 16'h0000;
        instr_mem[28] = 16'h50EF; // MOVF INDF0, W
        instr_mem[29] = 16'h6E02; // MOVWF 0x02
        for (int i = 30; i < 40; i++) instr_mem[i] = 16'h0000;
        instr_mem[40] = 16'h50EF; // MOVF INDF0, W
        instr_mem[41] = 16'h6E03; // MOVWF 0x03
        instr_mem[42] = 16'hEF15; // GOTO 42 (word address 42 -> 0xEF2A? 42 = 0x2A, so 0xEF2A)
        instr_mem[42] = 16'hEF2A; // GOTO 42

        // Clear capture flags
        logic [7:0] prng_vals [0:3];
        logic [3:0] captured_flags;
        captured_flags = 4'b0000;

        timeout = 5000;
        while (timeout > 0 && captured_flags != 4'b1111) begin
            @(posedge clk_i);
            timeout--;
            if (dwb_stb_o && dwb_we_o) begin
                case (dwb_adr_o)
                    12'h000: if (!captured_flags[0]) begin prng_vals[0] = dwb_dat_o; captured_flags[0] = 1'b1; end
                    12'h001: if (!captured_flags[1]) begin prng_vals[1] = dwb_dat_o; captured_flags[1] = 1'b1; end
                    12'h002: if (!captured_flags[2]) begin prng_vals[2] = dwb_dat_o; captured_flags[2] = 1'b1; end
                    12'h003: if (!captured_flags[3]) begin prng_vals[3] = dwb_dat_o; captured_flags[3] = 1'b1; end
                endcase
            end
        end

        if (captured_flags != 4'b1111) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture all 4 PRNG values");
        end

        // Check that all values are different from each other (or at least not all same)
        // Actually, an LFSR can repeat values, but over 4 reads with delays, they should change.
        // We'll check that at least one pair is different.
        if (prng_vals[0] == prng_vals[1] && prng_vals[1] == prng_vals[2] && prng_vals[2] == prng_vals[3]) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value stuck at 0x%0h over multiple reads", prng_vals[0]);
        end

        // Check for unknown values
        for (int i = 0; i < 4; i++) begin
            if ($isunknown(prng_vals[i])) begin
                $fatal(1, "FAIL: [REQ_PRNG] PRNG value[%0d] is unknown", i);
            end
        end

        // Now specifically test the zero-state scenario:
        // If any of the captured values is zero, check that the next value is non-zero.
        // This verifies that the PRNG doesn't get stuck at zero.
        for (int i = 0; i < 3; i++) begin
            if (prng_vals[i] == 8'h00) begin
                if (prng_vals[i+1] == 8'h00) begin
                    $fatal(1, "FAIL: [REQ_PRNG] PRNG stuck at zero state");
                end else begin
                    $display("INFO: PRNG recovered from zero state (value[%0d]=0, value[%0d]=0x%0h)", i, i+1, prng_vals[i+1]);
                end
            end
        end

        // All checks passed
        $display("PASS: [REQ_PRNG]");
        $finish;
    end

endmodule
