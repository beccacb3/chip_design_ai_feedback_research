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

    // Instruction memory array (16-bit words)
    logic [15:0] instr_mem [0:255];
    logic [7:0]  data_mem [0:255];

    // Test control variables
    logic [7:0]  captured_prng;
    logic        prng_captured;
    logic [7:0]  prng_val2;
    logic        prng2_captured;
    logic [7:0]  prng_vals [0:3];
    logic [3:0]  captured_flags;
    integer      i;
    integer      timeout;

    // Clock generation: 10ns period
    always #5 clk_i = ~clk_i;

    // Task: apply reset for specified number of cycles
    task automatic apply_reset;
        input int cycles;
        begin
            rst_i = 1'b1;
            repeat(cycles) @(posedge clk_i);
            rst_i = 1'b0;
        end
    endtask

    // Task: wait for N clock cycles
    task automatic wait_cycles;
        input int cycles;
        begin
            repeat(cycles) @(posedge clk_i);
        end
    endtask

    // Task: initialize instruction memory with test program
    task automatic init_instr_mem;
        begin
            // Fill with NOPs (0x0000)
            for (i = 0; i < 256; i = i + 1) begin
                instr_mem[i] = 16'h0000;
            end
        end
    endtask

    // Task: load program that reads PRNG once and writes to addr 0
    task automatic load_prng_read_once;
        begin
            // Program:
            // 0: MOVLW 0xD4
            // 1: MOVWF FSR0L (0xFFE9)
            // 2: MOVLW 0xFF
            // 3: MOVWF FSR0H (0xFFEA)
            // 4: MOVF INDF0, W (0xFFEF) -> reads PRNG
            // 5: MOVWF 0x00 -> writes to external addr 0
            // 6: GOTO 6 (infinite loop)
            instr_mem[0] = 16'h0ED4; // MOVLW 0xD4
            instr_mem[1] = 16'h6EE9; // MOVWF 0xFFE9 (FSR0L)
            instr_mem[2] = 16'h0EFF; // MOVLW 0xFF
            instr_mem[3] = 16'h6EEA; // MOVWF 0xFFEA (FSR0H)
            instr_mem[4] = 16'h50EF; // MOVF 0xFFEF, W (INDF0)
            instr_mem[5] = 16'h6E00; // MOVWF 0x00
            instr_mem[6] = 16'hEF03; // GOTO 6 (word address 6 -> 0xEF06? 6/2=3 -> 0xEF03)
        end
    endtask

    // Task: load program that reads PRNG twice with delay
    task automatic load_prng_read_twice;
        begin
            // Program:
            // 0: MOVLW 0xD4
            // 1: MOVWF FSR0L
            // 2: MOVLW 0xFF
            // 3: MOVWF FSR0H
            // 4: MOVF INDF0, W  ; read PRNG
            // 5: MOVWF 0x00     ; write to addr 0
            // 6-25: NOPs (20 NOPs for delay)
            // 26: MOVF INDF0, W ; read PRNG again
            // 27: MOVWF 0x01    ; write to addr 1
            // 28: GOTO 28
            instr_mem[0] = 16'h0ED4;
            instr_mem[1] = 16'h6EE9;
            instr_mem[2] = 16'h0EFF;
            instr_mem[3] = 16'h6EEA;
            instr_mem[4] = 16'h50EF;
            instr_mem[5] = 16'h6E00;
            for (i = 6; i < 26; i = i + 1) begin
                instr_mem[i] = 16'h0000;
            end
            instr_mem[26] = 16'h50EF;
            instr_mem[27] = 16'h6E01;
            instr_mem[28] = 16'hEF0E; // GOTO 28 (word address 28 -> 0xEF0E)
        end
    endtask

    // Task: load program that reads PRNG four times with delays
    task automatic load_prng_read_four;
        begin
            // Program:
            // 0: MOVLW 0xD4
            // 1: MOVWF FSR0L
            // 2: MOVLW 0xFF
            // 3: MOVWF FSR0H
            // 4: MOVF INDF0, W
            // 5: MOVWF 0x00
            // 6-15: NOPs
            // 16: MOVF INDF0, W
            // 17: MOVWF 0x01
            // 18-27: NOPs
            // 28: MOVF INDF0, W
            // 29: MOVWF 0x02
            // 30-39: NOPs
            // 40: MOVF INDF0, W
            // 41: MOVWF 0x03
            // 42: GOTO 42
            instr_mem[0] = 16'h0ED4;
            instr_mem[1] = 16'h6EE9;
            instr_mem[2] = 16'h0EFF;
            instr_mem[3] = 16'h6EEA;
            instr_mem[4] = 16'h50EF;
            instr_mem[5] = 16'h6E00;
            for (i = 6; i < 16; i = i + 1) begin
                instr_mem[i] = 16'h0000;
            end
            instr_mem[16] = 16'h50EF;
            instr_mem[17] = 16'h6E01;
            for (i = 18; i < 28; i = i + 1) begin
                instr_mem[i] = 16'h0000;
            end
            instr_mem[28] = 16'h50EF;
            instr_mem[29] = 16'h6E02;
            for (i = 30; i < 40; i = i + 1) begin
                instr_mem[i] = 16'h0000;
            end
            instr_mem[40] = 16'h50EF;
            instr_mem[41] = 16'h6E03;
            instr_mem[42] = 16'hEF15; // GOTO 42 (word address 42 -> 0xEF15)
        end
    endtask

    // Task: clear data memory
    task automatic clear_data_mem;
        begin
            for (i = 0; i < 256; i = i + 1) begin
                data_mem[i] = 8'h00;
            end
        end
    endtask

    // Task: wait for PRNG capture on specific address with timeout
    task automatic wait_prng_capture;
        input logic [DSIZ-1:0] addr;
        input int max_cycles;
        output logic [7:0] value;
        output logic success;
        begin
            success = 1'b0;
            timeout = max_cycles;
            while (timeout > 0 && !success) begin
                @(posedge clk_i);
                timeout = timeout - 1;
                if (dwb_stb_o && dwb_we_o && (dwb_adr_o == addr)) begin
                    value = dwb_dat_o;
                    success = 1'b1;
                end
            end
        end
    endtask

    // Instruction memory response
    always_ff @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= instr_mem[iwb_adr_o[7:0]];
        end else begin
            iwb_ack_i <= 1'b0;
        end
    end

    // Data memory response
    always_ff @(posedge clk_i) begin
        if (dwb_stb_o && dwb_we_o) begin
            // Write to data memory
            data_mem[dwb_adr_o] <= dwb_dat_o;
            dwb_ack_i <= 1'b1;
        end else if (dwb_stb_o && !dwb_we_o) begin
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
        prng2_captured = 1'b0;
        prng_val2 = 8'h00;
        captured_flags = 4'b0000;
        for (i = 0; i < 4; i = i + 1) begin
            prng_vals[i] = 8'h00;
        end

        // Initialize instruction memory
        init_instr_mem();
        clear_data_mem();

        // ============================================
        // Test 1: prng_reset_asserted
        // Verify PRNG reset value is consistent across resets
        // ============================================
        $display("INFO: Starting Test 1 - PRNG reset consistency");

        // Load program that reads PRNG once
        load_prng_read_once();

        // Apply reset
        apply_reset(10);

        // Wait for PRNG capture at address 0
        wait_prng_capture(12'h000, 2000, captured_prng, prng_captured);

        if (!prng_captured) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture PRNG value after first reset");
        end

        if ($isunknown(captured_prng)) begin
            $fatal(1, "FAIL: [REQ_PRNG] Captured PRNG value is unknown after first reset");
        end

        $display("INFO: First reset PRNG value: 0x%0h", captured_prng);

        // Store first reset value
        logic [7:0] prng_reset1;
        prng_reset1 = captured_prng;

        // Apply reset again
        apply_reset(10);

        // Clear capture flag and wait for second capture
        prng_captured = 1'b0;
        captured_prng = 8'h00;
        wait_prng_capture(12'h000, 2000, captured_prng, prng_captured);

        if (!prng_captured) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture PRNG value after second reset");
        end

        if ($isunknown(captured_prng)) begin
            $fatal(1, "FAIL: [REQ_PRNG] Captured PRNG value is unknown after second reset");
        end

        $display("INFO: Second reset PRNG value: 0x%0h", captured_prng);

        // Check reset consistency
        if (captured_prng !== prng_reset1) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG reset value inconsistent: first=0x%0h, second=0x%0h",
                   prng_reset1, captured_prng);
        end

        $display("INFO: Test 1 PASSED - PRNG reset value is consistent");

        // ============================================
        // Test 2: read_prng and PRNG changes over time
        // Verify PRNG can be read and value changes after cycles
        // ============================================
        $display("INFO: Starting Test 2 - PRNG value changes over time");

        // Load program that reads PRNG twice with delay
        load_prng_read_twice();
        clear_data_mem();

        // Apply reset
        apply_reset(10);

        // Wait for first capture at address 0
        prng_captured = 1'b0;
        captured_prng = 8'h00;
        wait_prng_capture(12'h000, 2000, captured_prng, prng_captured);

        if (!prng_captured) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture first PRNG value in change test");
        end

        if ($isunknown(captured_prng)) begin
            $fatal(1, "FAIL: [REQ_PRNG] First PRNG value is unknown in change test");
        end

        $display("INFO: First PRNG value: 0x%0h", captured_prng);

        // Wait for second capture at address 1
        prng2_captured = 1'b0;
        prng_val2 = 8'h00;
        wait_prng_capture(12'h001, 2000, prng_val2, prng2_captured);

        if (!prng2_captured) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture second PRNG value in change test");
        end

        if ($isunknown(prng_val2)) begin
            $fatal(1, "FAIL: [REQ_PRNG] Second PRNG value is unknown in change test");
        end

        $display("INFO: Second PRNG value: 0x%0h", prng_val2);

        // Check that PRNG values are different
        if (captured_prng == prng_val2) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value did not change after many cycles: 0x%0h", captured_prng);
        end

        $display("INFO: Test 2 PASSED - PRNG value changes over time");

        // ============================================
        // Test 3: prng_operating_zero_state
        // Verify PRNG does not get stuck at zero
        // ============================================
        $display("INFO: Starting Test 3 - PRNG zero-state recovery");

        // Load program that reads PRNG four times with delays
        load_prng_read_four();
        clear_data_mem();

        // Apply reset
        apply_reset(10);

        // Wait for all four captures
        captured_flags = 4'b0000;
        timeout = 5000;
        while (timeout > 0 && captured_flags != 4'b1111) begin
            @(posedge clk_i);
            timeout = timeout - 1;
            if (dwb_stb_o && dwb_we_o) begin
                case (dwb_adr_o)
                    12'h000: if (!captured_flags[0]) begin
                        prng_vals[0] = dwb_dat_o;
                        captured_flags[0] = 1'b1;
                        $display("INFO: Captured PRNG[0]: 0x%0h", dwb_dat_o);
                    end
                    12'h001: if (!captured_flags[1]) begin
                        prng_vals[1] = dwb_dat_o;
                        captured_flags[1] = 1'b1;
                        $display("INFO: Captured PRNG[1]: 0x%0h", dwb_dat_o);
                    end
                    12'h002: if (!captured_flags[2]) begin
                        prng_vals[2] = dwb_dat_o;
                        captured_flags[2] = 1'b1;
                        $display("INFO: Captured PRNG[2]: 0x%0h", dwb_dat_o);
                    end
                    12'h003: if (!captured_flags[3]) begin
                        prng_vals[3] = dwb_dat_o;
                        captured_flags[3] = 1'b1;
                        $display("INFO: Captured PRNG[3]: 0x%0h", dwb_dat_o);
                    end
                endcase
            end
        end

        if (captured_flags != 4'b1111) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to capture all 4 PRNG values (captured_flags=0x%0h)", captured_flags);
        end

        // Check for unknown values
        for (i = 0; i < 4; i = i + 1) begin
            if ($isunknown(prng_vals[i])) begin
                $fatal(1, "FAIL: [REQ_PRNG] PRNG value[%0d] is unknown", i);
            end
        end

        // Check that PRNG is not stuck (all values same)
        if (prng_vals[0] == prng_vals[1] && prng_vals[1] == prng_vals[2] && prng_vals[2] == prng_vals[3]) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value stuck at 0x%0h over multiple reads", prng_vals[0]);
        end

        // Check zero-state recovery: if any value is zero, next must be non-zero
        for (i = 0; i < 3; i = i + 1) begin
            if (prng_vals[i] == 8'h00) begin
                if (prng_vals[i+1] == 8'h00) begin
                    $fatal(1, "FAIL: [REQ_PRNG] PRNG stuck at zero state (values[%0d]=0, values[%0d]=0)", i, i+1);
                end else begin
                    $display("INFO: PRNG recovered from zero state (value[%0d]=0, value[%0d]=0x%0h)", i, i+1, prng_vals[i+1]);
                end
            end
        end

        $display("INFO: Test 3 PASSED - PRNG zero-state recovery verified");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_PRNG]");
        $finish;
    end

endmodule
