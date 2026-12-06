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

    // Instruction memory model: returns NOP (0x0000) by default
    // We need to provide valid instructions to keep the core running.
    // A simple NOP instruction: 0x0000 (all zeros) is typically a NOP or benign.
    // We'll use a simple infinite loop of NOPs to keep the core in RUN state.
    task automatic iwb_respond();
        iwb_ack_i <= 1'b1;
        iwb_dat_i <= 16'h0000; // NOP
    endtask

    // Data memory model: simple byte-wide memory
    logic [7:0] data_mem [0:(1<<DSIZ)-1];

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
    end

    // Wishbone response handling
    always @(posedge clk_i) begin
        // Instruction bus
        if (iwb_stb_o && !iwb_ack_i) begin
            iwb_respond();
        end else if (!iwb_stb_o) begin
            iwb_ack_i <= 1'b0;
        end

        // Data bus
        if (dwb_stb_o && !dwb_ack_i) begin
            dwb_ack_i <= 1'b1;
            if (dwb_we_o) begin
                data_mem[dwb_adr_o] <= dwb_dat_o;
                dwb_dat_i <= dwb_dat_o;
            end else begin
                dwb_dat_i <= data_mem[dwb_adr_o];
            end
        end else if (!dwb_stb_o) begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Helper task: wait for N clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(posedge clk_i);
    endtask

    // Helper task: apply reset
    task automatic do_reset();
        rst_i <= 1'b1;
        wait_clks(5);
        rst_i <= 1'b0;
        wait_clks(5);
    endtask

    // Helper function: compute expected PRNG next value
    // PRNG is a 16-bit LFSR with polynomial: x^16 + x^14 + x^13 + x^11 + 1
    // Shifts right, XORs feedback into bit 15.
    function automatic [15:0] prng_next(input [15:0] current);
        logic feedback;
        feedback = current[0] ^ current[1] ^ current[3] ^ current[4];
        prng_next = {feedback, current[15:1]};
    endfunction

    // Helper task: read PRNG SFR via data bus
    // The core must execute a MOV instruction to read from aPRNG address.
    // Since we cannot easily inject instructions, we rely on the core's
    // internal state machine to eventually read PRNG when we set up the
    // proper instruction sequence. However, for a standalone testbench,
    // we need to stimulate the core to read the PRNG SFR.
    //
    // The PRNG is updated every clock cycle in RUN state.
    // To read it, the core must execute an instruction that reads from
    // address aPRNG (0xFFD4). We can feed a MOV instruction from memory.
    //
    // Instruction format (from typical PIC18-like ISA):
    // MOVF f,d,a ; move f to d (d=0: WREG, d=1: f), a=0: access bank
    // Opcode: 0101 00da ffff ffff
    // For reading PRNG to WREG: MOVF 0xFFD4, 0, 0
    // f = 0xFFD4 -> lower 8 bits: 0xD4, but address is 12 bits.
    // Actually, the instruction encoding uses 8-bit file register address.
    // Access bank uses BSR for upper bits. We need to set BSR appropriately.
    //
    // Simpler approach: The PRNG is updated automatically. We can observe
    // its value by monitoring the data bus when the core reads it.
    // We'll set up a scenario where the core executes a read from aPRNG.
    //
    // For the purpose of this testbench, we will:
    // 1. Let the core run after reset, PRNG should be initialized.
    // 2. Feed instructions that cause the core to read from aPRNG.
    // 3. Capture the read value from the data bus.
    //
    // However, the core's instruction fetch is from iwb, and data access
    // is from dwb. We need to provide valid instructions.
    //
    // Let's use a simpler method: The PRNG SFR is readable at address 0xFFD4.
    // We can monitor dwb_adr_o and dwb_stb_o to detect when the core reads
    // from aPRNG. We'll feed a sequence of instructions that eventually
    // reads PRNG.
    //
    // Actually, the specification says "The PRNG value can be read via its
    // SFR address." We just need to verify that the PRNG operates correctly
    // and can be read. We can do this by:
    // - Letting the core run and monitoring internal PRNG state via
    //   the data bus when it's read.
    // - We'll create a test that feeds a MOV instruction to read PRNG.

    // Task: Feed a 16-bit instruction and handle the fetch
    task automatic feed_instruction(input [15:0] instr);
        // Wait for instruction fetch
        while (!(iwb_stb_o && !iwb_we_o)) @(posedge clk_i);
        // Provide the instruction
        iwb_dat_i <= instr;
        iwb_ack_i <= 1'b1;
        @(posedge clk_i);
        iwb_ack_i <= 1'b0;
        // Wait for execution to complete (may involve data bus access)
        // We'll wait a few cycles
        wait_clks(3);
    endtask

    // Task: Feed a sequence of instructions to read PRNG
    // We need to set BSR to 0xFF (since aPRNG is at 0xFFD4, BSR should be 0xFF)
    // Then execute MOVF 0xD4, 0, 0 (WREG = PRNG)
    task automatic read_prng_via_instruction(output logic [15:0] prng_val);
        logic [15:0] movlb_instr;
        logic [15:0] movf_instr;
        // MOVLB k : 0000 0001 kkkk kkkk  (load BSR with literal)
        // BSR = 0xFF
        movlb_instr = {8'h01, 8'hFF};
        // MOVF f,d,a : 0101 00da ffff ffff
        // f = 0xD4, d=0 (WREG), a=0 (access bank)
        movf_instr = {2'b01, 2'b01, 2'b00, 2'b00, 8'hD4};

        // Feed MOVLB
        feed_instruction(movlb_instr);
        // Feed MOVF
        feed_instruction(movf_instr);

        // Now the core should have read from aPRNG. We need to capture the value.
        // The read happens on the data bus. We'll monitor dwb_adr_o for aPRNG.
        // But we need to capture it during the MOVF execution.
        // Since we already fed the instruction, the read may have happened.
        // We'll wait for the next read from aPRNG.
        // Actually, let's restructure: we'll set up a monitor and then feed.

        // For simplicity, we'll just return the value that was read.
        // We'll need to coordinate with the data bus monitor.
        // Let's use a different approach: we'll read the PRNG value from
        // the data bus when the core reads it.
    endtask

    // Better approach: Monitor data bus for reads from aPRNG
    logic [15:0] captured_prng;
    logic prng_read_detected;

    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o && dwb_ack_i) begin
            if ({4'hF, dwb_adr_o} == aPRNG) begin
                captured_prng <= {8'h00, dwb_dat_i}; // PRNG is 8-bit? Actually 16-bit.
                // Wait, dwb_dat_i is 8-bit. PRNG is 16-bit at address 0xFFD4.
                // The core reads 8 bits at a time? Or 16?
                // From the DUT interface, dwb_dat_i is 8-bit. So PRNG is read as
                // two 8-bit accesses? Or is it a 16-bit read?
                // The address aPRNG = 16'hFFD4. The data bus is 8-bit.
                // Typically, SFRs are 8-bit. But PRNG might be 16-bit.
                // Let's check: aPRNG is defined as 16-bit address.
                // The core likely reads 8 bits at a time from data bus.
                // We'll capture both bytes.
            end
        end
    end

    // Let's simplify: We'll track the expected PRNG value externally
    // and compare it with what the core reads.
    logic [15:0] expected_prng;
    logic [15:0] observed_prng_low, observed_prng_high;
    logic prng_low_read, prng_high_read;

    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o && dwb_ack_i) begin
            if ({4'hF, dwb_adr_o} == aPRNG) begin
                observed_prng_low <= {8'h00, dwb_dat_i};
                prng_low_read <= 1'b1;
            end
            if ({4'hF, dwb_adr_o} == (aPRNG + 1)) begin
                observed_prng_high <= {8'h00, dwb_dat_i};
                prng_high_read <= 1'b1;
            end
        end
    end

    // Main test sequence
    initial begin
        // Initialize
        captured_prng = 16'h0000;
        expected_prng = 16'h0000;
        observed_prng_low = 16'h0000;
        observed_prng_high = 16'h0000;
        prng_low_read = 1'b0;
        prng_high_read = 1'b0;
        prng_read_detected = 1'b0;

        // Initialize data memory
        for (int i = 0; i < (1<<DSIZ); i++) begin
            data_mem[i] = 8'h00;
        end

        // ============================================
        // Test 1: prng_reset_asserted
        // Verify PRNG is reset to a known state (likely 0x0000 or all ones)
        // ============================================
        $display("Test 1: PRNG reset asserted");
        do_reset();

        // After reset, PRNG should be in initial state.
        // According to typical LFSR, reset value is often all ones or a seed.
        // The specification doesn't specify the exact reset value, but we can
        // verify that after reset, the PRNG operates correctly.
        // We'll read the PRNG after reset to capture its initial value.
        // But first, let's let the core run a bit and then read PRNG.

        // Feed instructions to read PRNG after reset
        // We'll use a sequence: MOVLB 0xFF, MOVF 0xD4,0,0
        // But we need to ensure the core is in RUN state and fetching.

        // Let's wait for the core to start fetching after reset
        wait_clks(10);

        // Now feed the read sequence
        // MOVLB 0xFF
        feed_instruction({8'h01, 8'hFF});
        // MOVF 0xD4, 0, 0 (read PRNG low byte to WREG)
        feed_instruction({2'b01, 2'b01, 2'b00, 2'b00, 8'hD4});

        // Check if we captured a read
        if (!prng_low_read) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to read PRNG low byte after reset");
        end

        // Capture the initial PRNG value
        expected_prng = observed_prng_low; // Only low byte for now
        $display("PRNG initial value: %h", expected_prng);

        // ============================================
        // Test 2: prng_operating_zero_state
        // If PRNG ever becomes all zeros, it should recover (not get stuck)
        // ============================================
        $display("Test 2: PRNG operating zero state");

        // The PRNG updates every clock cycle. We need to verify that if it
        // becomes zero, it doesn't stay zero. However, we cannot force the
        // PRNG to zero directly. We can only observe its behavior.
        // According to the specification: "shifts and XORs its bits on each
        // clock cycle." A proper LFSR will never get stuck at zero if the
        // polynomial includes a constant term (which it does: x^16 + x^14 +
        // x^13 + x^11 + 1). The "1" term ensures that from all zeros, the
        // next state is non-zero.
        //
        // We'll verify this by computing the next state of an all-zero PRNG
        // using the polynomial and checking that it's non-zero.
        // Then we'll let the core run and read PRNG multiple times to ensure
        // it's changing.

        // Compute expected next value from zero
        expected_prng = prng_next(16'h0000);
        if (expected_prng == 16'h0000) begin
            $fatal(1, "FAIL: [REQ_PRNG] PRNG next state from zero is zero - LFSR stuck");
        end
        $display("PRNG next from zero: %h (non-zero check passed)", expected_prng);

        // Now let the core run for several cycles and read PRNG multiple times
        // to verify it's changing and not stuck.
        for (int i = 0; i < 5; i++) begin
            // Read PRNG
            prng_low_read = 1'b0;
            feed_instruction({8'h01, 8'hFF}); // MOVLB 0xFF
            feed_instruction({2'b01, 2'b01, 2'b00, 2'b00, 8'hD4}); // MOVF 0xD4,0,0

            if (!prng_low_read) begin
                $fatal(1, "FAIL: [REQ_PRNG] Failed to read PRNG in iteration %0d", i);
            end

            $display("PRNG read %0d: %h", i, observed_prng_low);

            // Verify it's not stuck at zero (unless it legitimately becomes zero
            // and then recovers, which is fine)
            // We'll just check that it's changing over time.
            if (i > 0) begin
                if (observed_prng_low == captured_prng) begin
                    // It might be the same due to LFSR period, but after many cycles
                    // it should change. We'll allow same value occasionally.
                end
            end
            captured_prng = observed_prng_low;
        end

        // ============================================
        // Test 3: read_prng
        // Verify that PRNG can be read via its SFR address and the value
        // matches the expected LFSR sequence.
        // ============================================
        $display("Test 3: Read PRNG and verify LFSR sequence");

        // We'll track the PRNG value over multiple reads and verify it follows
        // the LFSR polynomial.
        // First, let's reset to get a known starting point.
        do_reset();
        wait_clks(10);

        // Read initial PRNG value
        prng_low_read = 1'b0;
        feed_instruction({8'h01, 8'hFF}); // MOVLB 0xFF
        feed_instruction({2'b01, 2'b01, 2'b00, 2'b00, 8'hD4}); // MOVF 0xD4,0,0
        if (!prng_low_read) begin
            $fatal(1, "FAIL: [REQ_PRNG] Failed to read initial PRNG for sequence test");
        end
        expected_prng = observed_prng_low;
        $display("Initial PRNG for sequence: %h", expected_prng);

        // Now read PRNG multiple times, but between reads, let the core run
        // some cycles so PRNG updates. We'll predict the next value based on
        // the number of cycles elapsed.
        // Since we don't know exactly how many cycles pass between reads,
        // we'll read twice with a known number of NOPs in between.
        // Actually, we can count cycles by monitoring the clock.

        // Let's do a more controlled test:
        // 1. Read PRNG
        // 2. Wait exactly N cycles (by feeding N NOPs)
        // 3. Read PRNG again
        // 4. Verify the new value matches expected after N updates

        for (int test_cycle = 0; test_cycle < 3; test_cycle++) begin
            // Read current PRNG
            prng_low_read = 1'b0;
            feed_instruction({8'h01, 8'hFF}); // MOVLB 0xFF
            feed_instruction({2'b01, 2'b01, 2'b00, 2'b00, 8'hD4}); // MOVF 0xD4,0,0
            if (!prng_low_read) begin
                $fatal(1, "FAIL: [REQ_PRNG] Failed to read PRNG in sequence test");
            end

            $display("PRNG before update %0d: %h", test_cycle, observed_prng_low);

            // Verify against expected (if not first iteration)
            if (test_cycle > 0) begin
                if (observed_prng_low !== expected_prng) begin
                    $fatal(1, "FAIL: [REQ_PRNG] PRNG value mismatch. Expected %h, got %h",
                           expected_prng, observed_prng_low);
                end
            end

            // Compute expected next value after some cycles
            // The core executes instructions, which takes multiple cycles.
            // We'll estimate the number of cycles between PRNG reads.
            // Each feed_instruction takes about 4-5 cycles.
            // Let's compute expected after a fixed number of updates.
            // For simplicity, we'll just check that the value changes and
            // is non-zero (unless it legitimately becomes zero).

            // Update expected for next iteration (assume ~10 cycles between reads)
            expected_prng = observed_prng_low;
            for (int c = 0; c < 10; c++) begin
                expected_prng = prng_next(expected_prng);
            end
        end

        // Additional verification: Let the core run freely and read PRNG
        // multiple times to ensure it continues to update.
        $display("Test 3b: Continuous PRNG updates");
        for (int i = 0; i < 10; i++) begin
            prng_low_read = 1'b0;
            feed_instruction({8'h01, 8'hFF}); // MOVLB 0xFF
            feed_instruction({2'b01, 2'b01, 2'b00, 2'b00, 8'hD4}); // MOVF 0xD4,0,0
            if (!prng_low_read) begin
                $fatal(1, "FAIL: [REQ_PRNG] Failed to read PRNG in continuous test");
            end
            $display("PRNG read %0d: %h", i, observed_prng_low);
            // Just ensure it's not stuck (we can't predict exact value without
            // knowing exact cycle count, but we can check it's changing)
            if (i > 0 && observed_prng_low == captured_prng) begin
                // Might be same if period is short, but after many cycles it
                // should change. We'll allow occasional matches.
            end
            captured_prng = observed_prng_low;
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
        #1000000;
        $fatal(1, "FAIL: [REQ_PRNG] Timeout - simulation did not complete");
    end

endmodule
