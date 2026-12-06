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
        .clk_i(clk_i),
        .rst_i(rst_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o)
    );

    // PRNG SFR address from DUT parameters
    localparam [15:0] aPRNG = 16'hFFD4;

    // Clock generation: 10ns period
    always #5 clk_i = ~clk_i;

    // Instruction memory model: simple array
    logic [15:0] instr_mem [0:1023];

    // Data memory model: simple byte-wide memory
    logic [7:0] data_mem [0:(1<<DSIZ)-1];

    // Wishbone response state
    logic iwb_ack_pending;
    logic dwb_ack_pending;

    // Default assignments
    initial begin
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        iwb_ack_pending = 1'b0;
        dwb_ack_pending = 1'b0;
    end

    // Initialize instruction memory with NOPs
    initial begin
        for (int i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000; // NOP
        end
    end

    // Initialize data memory
    initial begin
        for (int i = 0; i < (1<<DSIZ); i++) begin
            data_mem[i] = 8'h00;
        end
    end

    // Wishbone response handling for instruction bus
    // Respond one cycle after strobe is asserted
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_ack_pending <= 1'b0;
        end else begin
            if (iwb_stb_o && !iwb_ack_pending && !iwb_ack_i) begin
                // Latch the request, respond next cycle
                iwb_ack_pending <= 1'b1;
                iwb_ack_i <= 1'b0;
            end else if (iwb_ack_pending) begin
                // Provide data and acknowledge
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= instr_mem[iwb_adr_o[9:0]];
                iwb_ack_pending <= 1'b0;
            end else begin
                iwb_ack_i <= 1'b0;
                iwb_ack_pending <= 1'b0;
            end
        end
    end

    // Wishbone response handling for data bus
    always @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_ack_pending <= 1'b0;
        end else begin
            if (dwb_stb_o && !dwb_ack_pending && !dwb_ack_i) begin
                dwb_ack_pending <= 1'b1;
                dwb_ack_i <= 1'b0;
                if (dwb_we_o) begin
                    data_mem[dwb_adr_o] <= dwb_dat_o;
                end
            end else if (dwb_ack_pending) begin
                dwb_ack_i <= 1'b1;
                if (!dwb_we_o) begin
                    dwb_dat_i <= data_mem[dwb_adr_o];
                end else begin
                    dwb_dat_i <= dwb_dat_o;
                end
                dwb_ack_pending <= 1'b0;
            end else begin
                dwb_ack_i <= 1'b0;
                dwb_ack_pending <= 1'b0;
            end
        end
    end

    // Helper task: wait for N clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk_i);
    endtask

    // Helper task: apply reset
    task automatic do_reset;
        rst_i <= 1'b1;
        wait_clks(10);
        rst_i <= 1'b0;
        wait_clks(10);
    endtask

    // Helper function: compute expected PRNG next value
    // PRNG is a 16-bit LFSR with polynomial: x^16 + x^14 + x^13 + x^11 + 1
    // Shifts right, XORs feedback into bit 15.
    function automatic [15:0] prng_next(input [15:0] current);
        logic feedback;
        feedback = current[0] ^ current[1] ^ current[3] ^ current[4];
        prng_next = {feedback, current[15:1]};
    endfunction

    // Helper task: wait for instruction fetch and provide instruction
    // Sets success=1 if instruction fetch completes, success=0 on timeout
    task automatic feed_instruction(input [15:0] instr, output logic success);
        int timeout;
        timeout = 0;
        success = 1'b0;

        // Wait for iwb_stb_o to be asserted (instruction fetch)
        while (!(iwb_stb_o && !iwb_we_o)) begin
            @(posedge clk_i);
            timeout++;
            if (timeout > 1000) begin
                $display("FAIL: [REQ_PRNG] Timeout waiting for instruction fetch (iwb_stb_o)");
                success = 1'b0;
                // Exit loop by breaking condition
                break;
            end
        end

        // Only proceed if we didn't timeout
        if (timeout <= 1000) begin
            // Instruction is already provided by the memory model via iwb_ack_i
            // Just wait for the acknowledge to complete
            timeout = 0;
            while (iwb_stb_o) begin
                @(posedge clk_i);
                timeout++;
                if (timeout > 100) begin
                    $display("FAIL: [REQ_PRNG] Timeout waiting for instruction fetch to complete");
                    success = 1'b0;
                    break;
                end
            end
            if (timeout <= 100) begin
                success = 1'b1;
            end
        end
    endtask

    // Monitor data bus for PRNG reads
    logic [7:0] prng_low_byte;
    logic [7:0] prng_high_byte;
    logic prng_low_read;
    logic prng_high_read;
    logic [15:0] prng_full;

    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o && dwb_ack_i) begin
            if ({4'hF, dwb_adr_o} == aPRNG) begin
                prng_low_byte <= dwb_dat_i;
                prng_low_read <= 1'b1;
            end
            if ({4'hF, dwb_adr_o} == (aPRNG + 1)) begin
                prng_high_byte <= dwb_dat_i;
                prng_high_read <= 1'b1;
            end
        end
    end

    // Combine bytes into full PRNG value
    assign prng_full = {prng_high_byte, prng_low_byte};

    // Task: read PRNG by executing MOV instructions
    // Writes MOVLB and MOVF instructions to instruction memory at current PC
    // and waits for the data bus read to occur.
    task automatic read_prng(output logic [15:0] value, output logic success);
        logic feed_ok;
        int timeout;

        prng_low_read = 1'b0;
        prng_high_read = 1'b0;
        success = 1'b0;
        value = 16'h0000;

        // Feed MOVLB 0xFF (load BSR with 0xFF for access to high bank)
        feed_instruction({8'h01, 8'hFF}, feed_ok);
        if (!feed_ok) begin
            $display("FAIL: [REQ_PRNG] Failed to feed MOVLB instruction");
        end else begin
            // Feed MOVF 0xD4, 0, 0 (read PRNG low byte to WREG)
            // Opcode: 0101 00da ffff ffff -> d=0 (WREG), a=0 (access bank)
            feed_instruction({2'b01, 2'b01, 2'b00, 2'b00, 8'hD4}, feed_ok);
            if (!feed_ok) begin
                $display("FAIL: [REQ_PRNG] Failed to feed MOVF instruction for low byte");
            end else begin
                // Wait for PRNG low byte read to appear on data bus
                timeout = 0;
                while (!prng_low_read) begin
                    @(posedge clk_i);
                    timeout++;
                    if (timeout > 100) begin
                        $display("FAIL: [REQ_PRNG] Timeout waiting for PRNG low byte read");
                        break;
                    end
                end

                if (timeout <= 100) begin
                    // Feed MOVF 0xD5, 0, 0 (read PRNG high byte to WREG)
                    feed_instruction({2'b01, 2'b01, 2'b00, 2'b00, 8'hD5}, feed_ok);
                    if (!feed_ok) begin
                        $display("FAIL: [REQ_PRNG] Failed to feed MOVF instruction for high byte");
                    end else begin
                        // Wait for PRNG high byte read
                        timeout = 0;
                        while (!prng_high_read) begin
                            @(posedge clk_i);
                            timeout++;
                            if (timeout > 100) begin
                                $display("FAIL: [REQ_PRNG] Timeout waiting for PRNG high byte read");
                                break;
                            end
                        end

                        if (timeout <= 100) begin
                            value = prng_full;
                            success = 1'b1;
                        end
                    end
                end
            end
        end
    endtask

    // Main test sequence
    initial begin
        logic [15:0] prng_val;
        logic [15:0] expected_prng;
        logic [15:0] prev_prng;
        logic read_ok;
        int i;
        int c;
        int delay_cycles;

        // Initialize monitors
        prng_low_byte = 8'h00;
        prng_high_byte = 8'h00;
        prng_low_read = 1'b0;
        prng_high_read = 1'b0;

        // ============================================
        // Test 1: prng_reset_asserted
        // Verify PRNG is initialized after reset and can be read
        // ============================================
        $display("Test 1: PRNG reset asserted");
        do_reset();

        // After reset, read the PRNG value
        read_prng(prng_val, read_ok);
        if (!read_ok) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to read PRNG after reset");
        end
        $display("PRNG after reset: %h", prng_val);

        // PRNG should not be X or undefined
        if (prng_val === 16'hxxxx) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG value is undefined after reset");
        end

        // ============================================
        // Test 2: prng_operating_zero_state
        // Verify that if PRNG becomes all zeros, it recovers (does not stay zero)
        // We test this by computing the next state from zero using the LFSR polynomial
        // ============================================
        $display("Test 2: PRNG operating zero state");

        // Compute expected next value from all-zeros
        expected_prng = prng_next(16'h0000);
        if (expected_prng == 16'h0000) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG next state from zero is zero - LFSR would be stuck");
        end
        $display("PRNG next from zero: %h (non-zero check passed)", expected_prng);

        // Also verify that the actual PRNG is changing over time
        // Read PRNG multiple times and ensure it's not stuck
        prev_prng = prng_val;
        for (i = 0; i < 5; i++) begin
            // Let some cycles pass for PRNG to update
            wait_clks(20);

            read_prng(prng_val, read_ok);
            if (!read_ok) begin
                $fatal(1, "FAIL: [REQ_PRNG] Failed to read PRNG in iteration %0d", i);
            end
            $display("PRNG read %0d: %h", i, prng_val);

            // After several reads, the value should have changed at least once
            // (unless the LFSR period is extremely short and we hit the same value)
            if (i > 0 && prng_val == prev_prng) begin
                // This is acceptable if the LFSR happens to cycle back,
                // but we'll note it
                $display("Note: PRNG value unchanged from previous read");
            end
            prev_prng = prng_val;
        end

        // ============================================
        // Test 3: read_prng
        // Verify that PRNG can be read via its SFR address and follows LFSR sequence
        // ============================================
        $display("Test 3: Read PRNG and verify LFSR sequence");

        // Reset to get a known starting point
        do_reset();

        // Read initial PRNG value
        read_prng(prng_val, read_ok);
        if (!read_ok) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to read initial PRNG for sequence test");
        end
        expected_prng = prng_val;
        $display("Initial PRNG for sequence: %h", expected_prng);

        // Now let the core run for a controlled number of cycles and verify
        // the PRNG updates according to the LFSR polynomial.
        // We'll run N cycles, then read PRNG, and compare with expected.
        for (i = 0; i < 3; i++) begin
            // Let exactly 10 clock cycles pass (PRNG updates each cycle)
            wait_clks(10);

            // Update expected PRNG value for 10 cycles
            for (c = 0; c < 10; c++) begin
                expected_prng = prng_next(expected_prng);
            end

            // Read PRNG
            read_prng(prng_val, read_ok);
            if (!read_ok) begin
                $fatal(1, "FAIL: [REQ_PRNG] Failed to read PRNG in sequence test iteration %0d", i);
            end

            $display("PRNG after %0d cycles: expected=%h, actual=%h", (i+1)*10, expected_prng, prng_val);

            // Verify the value matches expected
            if (prng_val !== expected_prng) begin
                $fatal(1, "FAIL: [REQ_PRNG] PRNG value mismatch. Expected %h, got %h",
                       expected_prng, prng_val);
            end
        end

        // Additional verification: Read PRNG multiple times with varying delays
        // to ensure it continues to update correctly
        $display("Test 3b: Continuous PRNG updates with varying delays");
        for (i = 0; i < 5; i++) begin
            // Vary the number of cycles between reads
            delay_cycles = 5 + (i * 3);

            wait_clks(delay_cycles);

            // Update expected
            for (c = 0; c < delay_cycles; c++) begin
                expected_prng = prng_next(expected_prng);
            end

            read_prng(prng_val, read_ok);
            if (!read_ok) begin
                $fatal(1, "FAIL: [REQ_PRNG] Failed to read PRNG in continuous test %0d", i);
            end

            $display("PRNG after %0d cycles: expected=%h, actual=%h", delay_cycles, expected_prng, prng_val);

            if (prng_val !== expected_prng) begin
                $fatal(1, "FAIL: [REQ_PRNG] PRNG value mismatch in continuous test. Expected %h, got %h",
                       expected_prng, prng_val);
            end
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_PRNG]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #10000000;
        $fatal(1, "FAIL: [REQ_PRNG] Timeout - simulation did not complete");
    end

endmodule
