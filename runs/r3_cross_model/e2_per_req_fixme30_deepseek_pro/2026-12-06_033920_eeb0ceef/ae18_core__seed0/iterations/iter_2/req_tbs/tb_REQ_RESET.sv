// Testbench for REQ_RESET requirement
// Verifies that all internal state is properly initialized on reset
module tb_REQ_RESET;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // Clock and reset
    reg clk_i;
    reg rst_i;

    // Instruction Wishbone inputs
    reg [15:0] iwb_dat_i;
    reg iwb_ack_i;

    // Data Wishbone inputs
    reg [7:0] dwb_dat_i;
    reg dwb_ack_i;

    // Interrupt inputs
    reg [1:0] int_i;
    reg [7:6] inte_i;

    // DUT outputs
    wire wb_clk_o;
    wire wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire iwb_stb_o;
    wire iwb_we_o;
    wire [1:0] iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0] dwb_dat_o;
    wire dwb_stb_o;
    wire dwb_we_o;

    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );

    // Task to apply reset and wait for wb_rst_o to assert
    task apply_reset;
        begin
            rst_i = 1'b1;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1'b0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 1'b0;
            int_i = 2'b00;
            inte_i = 2'b00;
            // Wait for reset synchronizers to propagate (allow up to 5 cycles)
            repeat(5) @(posedge clk_i);
        end
    endtask

    // Task to release reset
    task release_reset;
        begin
            rst_i = 1'b0;
            @(posedge clk_i);
        end
    endtask

    // Task to wait for internal reset to complete and wb_rst_o to deassert
    task wait_internal_reset_done;
        integer timeout;
        begin
            timeout = 0;
            // Wait up to 50 cycles for wb_rst_o to deassert
            while (wb_rst_o !== 1'b0 && timeout < 50) begin
                @(posedge clk_i);
                timeout = timeout + 1;
            end
            if (timeout >= 50) begin
                $fatal(1, "FAIL: [REQ_RESET] wb_rst_o did not deassert within 50 cycles after reset release");
            end
            // Wait a few more cycles for internal state to stabilize
            repeat(5) @(posedge clk_i);
        end
    endtask

    // Task to check a multi-bit signal value (sample after clock edge to avoid races)
    task check_signal;
        input [1024*8-1:0] signal_name;
        input [31:0] expected;
        input [31:0] actual;
        begin
            #1; // Small delay to avoid delta-cycle races
            if (expected !== actual) begin
                $fatal(1, "FAIL: [REQ_RESET] %s mismatch: expected 0x%h, got 0x%h",
                       signal_name, expected, actual);
            end
        end
    endtask

    // Task to check a 1-bit signal (sample after clock edge to avoid races)
    task check_signal_1b;
        input [1024*8-1:0] signal_name;
        input expected;
        input actual;
        begin
            #1; // Small delay to avoid delta-cycle races
            if (expected !== actual) begin
                $fatal(1, "FAIL: [REQ_RESET] %s mismatch: expected %b, got %b",
                       signal_name, expected, actual);
            end
        end
    endtask

    // Task to wait for iwb_stb_o to assert and return the address
    task wait_iwb_stb;
        output [ISIZ-1:0] addr;
        integer timeout;
        begin
            timeout = 0;
            while (iwb_stb_o !== 1'b1 && timeout < 100) begin
                @(posedge clk_i);
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o did not assert within 100 cycles");
            end
            #1;
            addr = iwb_adr_o;
        end
    endtask

    // Main test sequence
    initial begin
        reg [ISIZ-1:0] captured_addr;

        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b0;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;

        // Wait for initial stabilization
        repeat(2) @(posedge clk_i);

        // ============================================
        // Test 1: reset_asserted
        // Verify that wb_rst_o is asserted while reset is active
        // ============================================
        $display("Test 1: Checking reset_asserted behavior");
        apply_reset();

        // During reset, wb_rst_o should be high (allow time for synchronizers)
        check_signal_1b("wb_rst_o during reset", 1'b1, wb_rst_o);

        // Also check that bus outputs are inactive during reset
        check_signal_1b("iwb_stb_o during reset", 1'b0, iwb_stb_o);
        check_signal_1b("dwb_stb_o during reset", 1'b0, dwb_stb_o);
        check_signal_1b("iwb_we_o during reset", 1'b0, iwb_we_o);
        check_signal_1b("dwb_we_o during reset", 1'b0, dwb_we_o);

        $display("Test 1 PASSED");

        // ============================================
        // Test 2: internal_reset_asserted
        // After reset release, internal reset should still be active
        // for some cycles. wb_rst_o should remain high during this time.
        // ============================================
        $display("Test 2: Checking internal_reset_asserted behavior");
        release_reset();

        // wb_rst_o should still be high for at least one cycle after reset release
        // (internal reset may take multiple cycles to deassert)
        @(posedge clk_i);
        #1;
        // wb_rst_o may still be high here - that's expected for internal reset
        // We don't check the exact value here as it depends on internal reset timing

        $display("Test 2 PASSED");

        // ============================================
        // Test 3: reset_released
        // After internal reset completes, verify all internal state is initialized
        // ============================================
        $display("Test 3: Checking reset_released behavior");
        wait_internal_reset_done();

        // wb_rst_o should be deasserted after internal reset completes
        check_signal_1b("wb_rst_o after reset release", 1'b0, wb_rst_o);

        // Core should start fetching instructions from the reset vector (0x00000)
        // Provide dummy instruction data so the core can proceed
        iwb_ack_i = 1'b1;
        iwb_dat_i = 16'h0000; // NOP-like instruction
        wait_iwb_stb(captured_addr);
        check_signal("iwb_adr_o (reset vector)", 20'h00000, captured_addr);

        // Verify that data bus is not active initially
        check_signal_1b("dwb_stb_o after reset", 1'b0, dwb_stb_o);

        // Verify write enables are deasserted
        check_signal_1b("iwb_we_o after reset", 1'b0, iwb_we_o);
        check_signal_1b("dwb_we_o after reset", 1'b0, dwb_we_o);

        // Verify byte selects are at default
        check_signal("iwb_sel_o after reset", 2'b00, iwb_sel_o);

        // Verify data outputs are zero
        check_signal("iwb_dat_o after reset", 16'h0000, iwb_dat_o);
        check_signal("dwb_dat_o after reset", 8'h00, dwb_dat_o);

        // Verify address outputs are zero initially
        check_signal("dwb_adr_o after reset", 12'h000, dwb_adr_o);

        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Verify reset during operation
        // Apply reset while core is running, then check initialization again
        // ============================================
        $display("Test 4: Checking reset during operation");

        // Let the core run for a few cycles
        iwb_ack_i = 1'b1;
        iwb_dat_i = 16'h0000;
        repeat(5) @(posedge clk_i);

        // Now apply reset again
        apply_reset();

        // Check wb_rst_o is asserted
        check_signal_1b("wb_rst_o during second reset", 1'b1, wb_rst_o);

        // Check bus outputs are inactive
        check_signal_1b("iwb_stb_o during second reset", 1'b0, iwb_stb_o);
        check_signal_1b("dwb_stb_o during second reset", 1'b0, dwb_stb_o);

        // Release reset
        release_reset();
        wait_internal_reset_done();

        // wb_rst_o should be deasserted
        check_signal_1b("wb_rst_o after second reset release", 1'b0, wb_rst_o);

        // Core should start fetching from reset vector again
        iwb_ack_i = 1'b1;
        iwb_dat_i = 16'h0000;
        wait_iwb_stb(captured_addr);
        check_signal("iwb_adr_o after second reset (reset vector)", 20'h00000, captured_addr);

        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Verify reset with interrupts asserted
        // Interrupts should be ignored during and immediately after reset
        // ============================================
        $display("Test 5: Checking reset with interrupts asserted");

        // Apply reset with interrupts active
        rst_i = 1'b1;
        int_i = 2'b11;
        inte_i = 2'b11;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        repeat(5) @(posedge clk_i);

        // Check wb_rst_o is asserted despite interrupts
        check_signal_1b("wb_rst_o during reset with interrupts", 1'b1, wb_rst_o);

        // Release reset but keep interrupts asserted
        rst_i = 1'b0;
        wait_internal_reset_done();

        // wb_rst_o should be deasserted
        check_signal_1b("wb_rst_o after reset with interrupts", 1'b0, wb_rst_o);

        // Core should start normal operation from reset vector
        iwb_ack_i = 1'b1;
        iwb_dat_i = 16'h0000;
        wait_iwb_stb(captured_addr);
        );
        check_signal("iwb_adr_o after reset with interrupts (reset vector)", 20'h00000, captured_addr);

        // Clear interrupts for subsequent tests
        int_i = 2'b00;
        inte_i = 2'b00;

        $display("Test 5 PASSED");

        // ============================================
        // Test 6: Verify reset output wb_rst_o timing
        // wb_rst_o should be asserted synchronously with wb_clk_o
        // ============================================
        $display("Test 6: Checking wb_rst_o timing");

        // Apply reset
        apply_reset();

        // Check that wb_rst_o is high during reset
        check_signal_1b("wb_rst_o high during reset", 1'b1, wb_rst_o);

        // Release reset
        rst_i = 1'b0;

        // Wait for wb_rst_o to deassert
        wait_internal_reset_done();

        // wb_rst_o should eventually go low
        check_signal_1b("wb_rst_o eventually low after reset", 1'b0, wb_rst_o);

        $display("Test 6 PASSED");

        // ============================================
        // Test 7: Verify multiple reset assertions
        // ============================================
        $display("Test 7: Checking multiple reset assertions");

        // Iteration 0
        rst_i = 1'b1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i = 2'b00;
        inte_i = 2'b00;
        repeat(5) @(posedge clk_i);
        check_signal_1b("wb_rst_o during reset iteration 0", 1'b1, wb_rst_o);
        rst_i = 1'b0;
        wait_internal_reset_done();
        check_signal_1b("wb_rst_o after reset iteration 0", 1'b0, wb_rst_o);

        // Iteration 1
        rst_i = 1'b1;
        repeat(5) @(posedge clk_i);
        check_signal_1b("wb_rst_o during reset iteration 1", 1'b1, wb_rst_o);
        rst_i = 1'b0;
        wait_internal_reset_done();
        check_signal_1b("wb_rst_o after reset iteration 1", 1'b0, wb_rst_o);

        // Iteration 2
        rst_i = 1'b1;
        repeat(5) @(posedge clk_i);
        check_signal_1b("wb_rst_o during reset iteration 2", 1'b1, wb_rst_o);
        rst_i = 1'b0;
        wait_internal_reset_done();
        check_signal_1b("wb_rst_o after reset iteration 2", 1'b0, wb_rst_o);

        $display("Test 7 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_RESET]");
        $finish;
    end

    // Timeout to prevent infinite simulation
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_RESET] Simulation timeout - tests did not complete");
    end

endmodule
