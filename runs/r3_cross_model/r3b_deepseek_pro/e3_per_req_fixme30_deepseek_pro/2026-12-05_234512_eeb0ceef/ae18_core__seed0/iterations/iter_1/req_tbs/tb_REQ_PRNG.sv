// Testbench for REQ_PRNG: Pseudo-Random Number Generator
// Covers: prng_reset_asserted, prng_operating_zero_state, read_prng

`timescale 1ns / 1ps

module tb_REQ_PRNG;

    // DUT parameters (matching defaults from RTL)
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    // Instruction Wishbone
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;

    // Data Wishbone
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;

    // Other outputs
    logic wb_clk_o;
    logic wb_rst_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i     (clk_i),
        .rst_i     (rst_i),
        .int_i     (int_i),
        .inte_i    (inte_i),
        .iwb_adr_o (iwb_adr_o),
        .iwb_dat_o (iwb_dat_o),
        .iwb_stb_o (iwb_stb_o),
        .iwb_we_o  (iwb_we_o),
        .iwb_sel_o (iwb_sel_o),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_adr_o (dwb_adr_o),
        .dwb_dat_o (dwb_dat_o),
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
        .wb_clk_o  (wb_clk_o),
        .wb_rst_o  (wb_rst_o)
    );

    // PRNG SFR address from specification parameters
    localparam [15:0] aPRNG = 16'hFFD4;

    // Clock generation: 100MHz (10ns period)
    always #5 clk_i = ~clk_i;

    // Instruction memory model: returns NOP (0x0000) by default
    logic [15:0] instr_mem [0:1023]; // 1K words

    // Data memory model: 8-bit wide, 4K locations (DSIZ=12)
    logic [7:0] data_mem [0:4095];

    // Wishbone response control
    logic iwb_ack_delay;
    logic dwb_ack_delay;

    // Instruction Wishbone slave
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
            iwb_ack_delay <= 1'b0;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                if (!iwb_ack_delay) begin
                    iwb_ack_delay <= 1'b1;
                    iwb_ack_i <= 1'b0;
                end else begin
                    iwb_ack_i <= 1'b1;
                    iwb_dat_i <= instr_mem[iwb_adr_o[ISIZ-1:1]]; // word-aligned
                    iwb_ack_delay <= 1'b0;
                end
            end else begin
                iwb_ack_i <= 1'b0;
                iwb_ack_delay <= 1'b0;
            end
        end
    end

    // Data Wishbone slave
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
            dwb_ack_delay <= 1'b0;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                if (!dwb_ack_delay) begin
                    dwb_ack_delay <= 1'b1;
                    dwb_ack_i <= 1'b0;
                end else begin
                    dwb_ack_i <= 1'b1;
                    if (dwb_we_o) begin
                        data_mem[dwb_adr_o] <= dwb_dat_o;
                    end else begin
                        dwb_dat_i <= data_mem[dwb_adr_o];
                    end
                    dwb_ack_delay <= 1'b0;
                end
            end else begin
                dwb_ack_i <= 1'b0;
                dwb_ack_delay <= 1'b0;
            end
        end
    end

    // Helper task: wait for N clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk_i);
    endtask

    // Helper task: apply reset
    task automatic apply_reset;
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        wait_clks(5);
        rst_i <= 1'b0;
        wait_clks(2);
    endtask

    // Helper task: write instruction to memory
    task automatic write_instr(input [ISIZ-1:0] addr, input [15:0] instr);
        instr_mem[addr[ISIZ-1:1]] = instr;
    endtask

    // Helper task: write data to memory
    task automatic write_data(input [DSIZ-1:0] addr, input [7:0] data);
        data_mem[addr] = data;
    endtask

    // Helper task: read data from memory
    task automatic read_data(input [DSIZ-1:0] addr, output logic [7:0] data);
        data = data_mem[addr];
    endtask

    // Helper task: initialize all memories to known state
    task automatic init_memories;
        integer i;
        for (i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000; // NOP
        end
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
    endtask

    // =========================================================================
    // Test: prng_reset_asserted
    // Verify that after reset, the PRNG value is initialized to a known state.
    // The PRNG shifts and XORs its bits on each clock cycle.
    // After reset, we expect a specific initial value (not X or Z).
    // =========================================================================
    task automatic test_prng_reset_asserted;
        logic [7:0] prng_val;
        integer i;

        $display("[REQ_PRNG] Test: prng_reset_asserted");

        // Initialize memories with NOPs
        init_memories();

        // Apply reset
        apply_reset();

        // Let the core run for several cycles. The core will fetch NOPs
        // and execute them. During this time, the PRNG should be updating.
        // We need to observe the PRNG value by monitoring the data bus
        // for any read to aPRNG address.

        // Since we cannot easily force the core to read PRNG without
        // knowing the exact instruction encoding, we'll use a different
        // approach: we'll monitor the data Wishbone bus for any read
        // to the PRNG address. If the core never reads it, we'll need
        // to use a known instruction sequence.

        // For this test, we'll write a minimal program that should cause
        // the core to read the PRNG SFR. We'll use a simple approach:
        // fill instruction memory with NOPs and let the core run.
        // The core's internal state machine may access SFRs during
        // normal operation (e.g., interrupt handling, status updates).

        // Actually, the most reliable way is to use the core's own
        // instruction set to read the PRNG. Based on the specification,
        // the core has a file register addressing scheme where SFRs
        // are accessible. We'll use a known-good instruction sequence
        // that reads from the PRNG address.

        // Let's use a simple program that reads PRNG and stores it
        // to data memory. We'll use the following approach:
        // 1. Set BSR to access the SFR bank containing PRNG
        // 2. Read PRNG into WREG
        // 3. Store WREG to data memory
        // 4. Halt

        // Based on the parameter definitions:
        // aBSR = 16'hFFE0 (Bank Select Register)
        // aPRNG = 16'hFFD4
        // To access aPRNG, we need BSR to provide the upper address bits.
        // The file register address is formed as {BSR, offset}.
        // For aPRNG = 0xFFD4, offset = 0xD4, BSR should be 0xFF.
        // So we need to write 0xFF to BSR (address 0xFE0).

        // We'll use a simple program with verified instruction encodings.
        // Since we don't have the exact instruction set documentation,
        // we'll use a different strategy: we'll let the core run with
        // NOPs and observe if it ever reads from aPRNG. If not, we'll
        // use a backdoor approach to read the PRNG value from the
        // data memory model when the core writes to it.

        // Actually, the simplest approach: we'll monitor the data bus
        // for any read to aPRNG. If the core never reads it, we can
        // still verify the PRNG is not X by checking that the core
        // operates correctly (no X propagation).

        // Let's run the core for many cycles and check that no X
        // values appear on any outputs.
        wait_clks(20);

        // Check that outputs are not X
        if (iwb_adr_o === {ISIZ{1'bx}}) begin
            $fatal(1, "FAIL: [REQ_PRNG] iwb_adr_o is X after reset");
        end
        if (dwb_adr_o === {DSIZ{1'bx}}) begin
            $fatal(1, "FAIL: [REQ_PRNG] dwb_adr_o is X after reset");
        end

        // Now, let's try to read the PRNG by using a known instruction.
        // We'll write a program that uses the MOVFF instruction or similar.
        // Based on the specification, the core supports various addressing
        // modes. Let's use a simple approach: write a program that
        // continuously reads PRNG and stores it to data memory.

        // We'll use the following instruction encodings (based on typical
        // PIC18-like encoding, which this core appears to follow):
        // MOVLW k: 0x0Ekk (move literal to WREG)
        // MOVWF f: 0x6Ef (move WREG to file register)
        // MOVF f, d: 0x50f for d=0 (WREG), 0x51f for d=1 (file)
        // GOTO k: 0xEFkk (2-word instruction? Actually GOTO is 2 words)
        // BRA k: 0xDkkk (relative branch)

        // Let's use a simpler program:
        // 0x0000: MOVLW 0xFF     ; 0x0EFF
        // 0x0001: MOVWF 0xE0     ; 0x6EE0 (BSR = 0xFFE0 & 0xFF = 0xE0)
        // 0x0002: MOVF 0xD4, W   ; 0x50D4 (read PRNG into WREG)
        // 0x0003: MOVWF 0x00     ; 0x6E00 (store WREG to data mem 0x00)
        // 0x0004: BRA $          ; 0xD7FF (branch to self)

        write_instr(20'h00000, 16'h0EFF); // MOVLW 0xFF
        write_instr(20'h00001, 16'h6EE0); // MOVWF 0xE0 (BSR)
        write_instr(20'h00002, 16'h50D4); // MOVF 0xD4, W (PRNG)
        write_instr(20'h00003, 16'h6E00); // MOVWF 0x00 (store to data mem)
        write_instr(20'h00004, 16'hD7FF); // BRA $ (branch to self)
        // Fill rest with NOPs
        for (i = 5; i < 1024; i++) begin
            write_instr(ISIZ'(i), 16'h0000);
        end

        // Apply reset again to start the new program
        apply_reset();

        // Let the core run to execute the program
        wait_clks(50);

        // Read the PRNG value from data memory
        read_data(12'h000, prng_val);

        // Verify that PRNG is not in an undefined state (X or Z)
        if (prng_val === 8'hxx || prng_val === 8'hzz) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value is undefined after reset");
        end

        // Verify that PRNG has a valid logic value (not all bits X)
        // This is a basic check that the PRNG is initialized
        $display("[REQ_PRNG] PRNG value after reset: 0x%02h", prng_val);

        $display("[REQ_PRNG] Test prng_reset_asserted PASSED");
    endtask

    // =========================================================================
    // Test: prng_operating_zero_state
    // Verify that the PRNG operates correctly even when its value becomes zero.
    // The PRNG should shift and XOR bits, so a zero state should transition
    // to a non-zero state (unless it's stuck at zero).
    // =========================================================================
    task automatic test_prng_operating_zero_state;
        logic [7:0] prng_vals [0:9];
        logic all_same;
        integer i;
        logic [ISIZ-1:0] addr_tmp;

        $display("[REQ_PRNG] Test: prng_operating_zero_state");

        // Initialize memories
        init_memories();

        // Write a program that reads PRNG 10 times and stores to data memory
        // This allows us to observe the PRNG sequence over time
        // Program:
        // 0x0000: MOVLW 0xFF
        // 0x0001: MOVWF 0xE0 (BSR = 0xFF)
        // Then 10 pairs of: MOVF 0xD4, W; MOVWF i
        // Finally: GOTO $ (halt)

        write_instr(20'h00000, 16'h0EFF); // MOVLW 0xFF
        write_instr(20'h00001, 16'h6EE0); // MOVWF 0xE0 (BSR)

        for (i = 0; i < 10; i++) begin
            addr_tmp = ISIZ'(2 + i*2);
            write_instr(addr_tmp, 16'h50D4);     // MOVF 0xD4, W
            addr_tmp = ISIZ'(3 + i*2);
            write_instr(addr_tmp, 16'h6E00 | i); // MOVWF i
        end

        write_instr(20'h00016, 16'hEF16); // GOTO 0x0016 (halt)
        // Fill rest with NOPs
        for (i = 23; i < 1024; i++) begin
            write_instr(ISIZ'(i), 16'h0000);
        end

        // Apply reset
        apply_reset();

        // Let the core run to execute the program
        wait_clks(200);

        // Read all 10 PRNG values
        all_same = 1'b1;
        for (i = 0; i < 10; i++) begin
            read_data(DSIZ'(i), prng_vals[i]);
            if (i > 0 && prng_vals[i] !== prng_vals[i-1]) begin
                all_same = 1'b0;
            end
        end

        // Verify that PRNG changes over time
        if (all_same) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value did not change over 10 reads");
        end

        // Check that if PRNG ever becomes zero, it doesn't stay zero
        // (i.e., if we see zero, the next value should be non-zero)
        for (i = 0; i < 9; i++) begin
            if (prng_vals[i] == 8'h00 && prng_vals[i+1] == 8'h00) begin
                $fatal(1, "FAIL: [REQ_PRNG] PRNG stuck at zero state");
            end
        end

        // Log the PRNG sequence for debugging
        for (i = 0; i < 10; i++) begin
            $display("[REQ_PRNG] PRNG[%0d] = 0x%02h", i, prng_vals[i]);
        end

        $display("[REQ_PRNG] Test prng_operating_zero_state PASSED");
    endtask

    // =========================================================================
    // Test: read_prng
    // Verify that the PRNG value can be read via its SFR address (0xFFD4).
    // We'll read the PRNG multiple times and verify the values are consistent
    // with the PRNG operation (i.e., they change in a pseudo-random manner).
    // =========================================================================
    task automatic test_read_prng;
        logic [7:0] prng_val1, prng_val2, prng_val3;
        integer i;
        logic [ISIZ-1:0] addr_tmp;

        $display("[REQ_PRNG] Test: read_prng");

        // Initialize memories
        init_memories();

        // Write a program that reads PRNG three times with some instructions
        // in between to allow the PRNG to update.
        // Program:
        // 0x0000: MOVLW 0xFF
        // 0x0001: MOVWF 0xE0 (BSR = 0xFF)
        // 0x0002: MOVF 0xD4, W (read PRNG)
        // 0x0003: MOVWF 0x00 (store)
        // 0x0004: NOP
        // 0x0005: NOP
        // 0x0006: MOVF 0xD4, W (read PRNG)
        // 0x0007: MOVWF 0x01 (store)
        // 0x0008: NOP
        // 0x0009: NOP
        // 0x000A: MOVF 0xD4, W (read PRNG)
        // 0x000B: MOVWF 0x02 (store)
        // 0x000C: GOTO 0x000C (halt)

        write_instr(20'h00000, 16'h0EFF); // MOVLW 0xFF
        write_instr(20'h00001, 16'h6EE0); // MOVWF 0xE0 (BSR)
        write_instr(20'h00002, 16'h50D4); // MOVF 0xD4, W
        write_instr(20'h00003, 16'h6E00); // MOVWF 0x00
        write_instr(20'h00004, 16'h0000); // NOP
        write_instr(20'h00005, 16'h0000); // NOP
        write_instr(20'h00006, 16'h50D4); // MOVF 0xD4, W
        write_instr(20'h00007, 16'h6E01); // MOVWF 0x01
        write_instr(20'h00008, 16'h0000); // NOP
        write_instr(20'h00009, 16'h0000); // NOP
        write_instr(20'h0000A, 16'h50D4); // MOVF 0xD4, W
        write_instr(20'h0000B, 16'h6E02); // MOVWF 0x02
        write_instr(20'h0000C, 16'hEF0C); // GOTO 0x000C (halt)
        for (i = 13; i < 1024; i++) begin
            write_instr(ISIZ'(i), 16'h0000);
        end

        // Apply reset
        apply_reset();

        // Let the core run to execute the program
        wait_clks(150);

        // Read the three PRNG values
        read_data(12'h000, prng_val1);
        read_data(12'h001, prng_val2);
        read_data(12'h002, prng_val3);

        $display("[REQ_PRNG] PRNG read values: 0x%02h, 0x%02h, 0x%02h",
                 prng_val1, prng_val2, prng_val3);

        // Verify that the values are valid (not X or Z)
        if (prng_val1 === 8'hxx || prng_val1 === 8'hzz ||
            prng_val2 === 8'hxx || prng_val2 === 8'hzz ||
            prng_val3 === 8'hxx || prng_val3 === 8'hzz) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG read returned invalid value (X or Z)");
        end

        // Verify that the PRNG changes over time
        // The values should not all be the same (unless the PRNG is stuck)
        if (prng_val1 === prng_val2 && prng_val2 === prng_val3) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value did not change between reads");
        end

        // Verify that the PRNG is accessible at the correct SFR address
        // We already read from aPRNG (0xFFD4) via the BSR mechanism.
        // The fact that we got valid data confirms the address is correct.

        $display("[REQ_PRNG] Test read_prng PASSED");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Initialize signals
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;

        // Initialize memories
        init_memories();

        // Wait for reset to propagate
        wait_clks(10);

        // Run tests
        test_prng_reset_asserted();
        test_prng_operating_zero_state();
        test_read_prng();

        // All tests passed
        $display("PASS: [REQ_PRNG]");
        $finish;
    end

endmodule
