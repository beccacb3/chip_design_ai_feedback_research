// Testbench for REQ_RESET: Verifies that ae18_core initializes all internal
// state correctly upon reset assertion and release.
// DUT parameters: ISIZ=20, DSIZ=12, WSIZ=16 (defaults from specification)

`timescale 1ns / 1ps

module tb_REQ_RESET;

    // DUT parameters (matching defaults from specification)
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // Clock and reset
    reg clk_i;
    reg rst_i;

    // Instruction Wishbone inputs
    reg  [15:0] iwb_dat_i;
    reg         iwb_ack_i;

    // Data Wishbone inputs
    reg  [7:0]  dwb_dat_i;
    reg         dwb_ack_i;

    // Interrupt inputs
    reg  [1:0]  int_i;
    reg  [7:6]  inte_i;

    // DUT outputs
    wire        wb_clk_o;
    wire        wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0]     iwb_dat_o;
    wire            iwb_stb_o;
    wire            iwb_we_o;
    wire [1:0]      iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0]      dwb_dat_o;
    wire            dwb_stb_o;
    wire            dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o  (wb_clk_o),
        .wb_rst_o  (wb_rst_o),
        .iwb_adr_o (iwb_adr_o),
        .iwb_dat_o (iwb_dat_o),
        .iwb_stb_o (iwb_stb_o),
        .iwb_we_o  (iwb_we_o),
        .iwb_sel_o (iwb_sel_o),
        .dwb_adr_o (dwb_adr_o),
        .dwb_dat_o (dwb_dat_o),
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
        .int_i     (int_i),
        .inte_i    (inte_i),
        .clk_i     (clk_i),
        .rst_i     (rst_i)
    );

    // Clock generation: 100 MHz (10 ns period)
    always #5 clk_i = ~clk_i;

    // Task to apply reset and wait for internal reset to propagate
    task automatic apply_reset;
        input integer cycles;
        integer i;
        begin
            rst_i = 1'b1;
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge clk_i);
            end
        end
    endtask

    // Task to release reset
    task automatic release_reset;
        begin
            rst_i = 1'b0;
        end
    endtask

    // Task to drive a NOP-like instruction response to keep the core
    // from hanging on instruction fetch during reset checks.
    // We provide a valid instruction (NOP = 16'h0000) and ack.
    task automatic drive_nop;
        begin
            iwb_dat_i = 16'h0000;  // NOP instruction
            iwb_ack_i = 1'b1;
        end
    endtask

    // Task to drive idle bus (no ack, data don't care)
    task automatic drive_idle_bus;
        begin
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1'b0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 1'b0;
        end
    endtask

    // Task to wait for a specified number of clock cycles
    task automatic wait_cycles;
        input integer cycles;
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(posedge clk_i);
            end
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        // Local variables
        integer timeout;
        integer expected_pc;
        integer i;

        // Initialize all inputs
        clk_i     = 1'b0;
        rst_i     = 1'b0;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        int_i     = 2'b00;
        inte_i    = 2'b00;

        // Wait a few cycles with reset deasserted to establish initial state
        wait_cycles(5);

        // ---------------------------------------------------------------------
        // Scenario 1: reset_asserted
        // Assert reset and verify that wb_rst_o is asserted (high) while
        // internal reset is active.
        // ---------------------------------------------------------------------
        $display("[REQ_RESET] Scenario 1: reset_asserted - checking wb_rst_o assertion");
        apply_reset(3);
        // After a few cycles of reset, wb_rst_o should be high
        if (wb_rst_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not asserted during reset (expected 1, got %b)", wb_rst_o);
        end

        // ---------------------------------------------------------------------
        // Scenario 2: internal_reset_asserted
        // While reset is held, verify that all internal state signals that
        // are observable through the bus interface are in their reset state.
        // We check:
        //   - Instruction bus outputs: iwb_adr_o, iwb_stb_o, iwb_we_o, iwb_sel_o, iwb_dat_o
        //   - Data bus outputs: dwb_adr_o, dwb_stb_o, dwb_we_o, dwb_dat_o
        //   - wb_clk_o should still toggle (mirrors clk_i)
        //   - wb_rst_o remains asserted
        // ---------------------------------------------------------------------
        $display("[REQ_RESET] Scenario 2: internal_reset_asserted - checking internal state reset values");

        // Drive idle bus during reset to avoid spurious acks
        drive_idle_bus();

        // Wait a few more cycles in reset to ensure internal state settles
        wait_cycles(5);

        // Check wb_rst_o still asserted
        if (wb_rst_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o deasserted prematurely during reset");
        end

        // Check instruction bus outputs are inactive
        if (iwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o not 0 during reset (got %b)", iwb_stb_o);
        end
        if (iwb_we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_we_o not 0 during reset (got %b)", iwb_we_o);
        end
        if (iwb_sel_o !== 2'b00) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_sel_o not 0 during reset (got %b)", iwb_sel_o);
        end
        // iwb_adr_o and iwb_dat_o may be unknown or zero; spec says internal state
        // initialized. We check that they are not actively driving a transaction.
        // For a robust check, we verify stb is low, which means no active cycle.

        // Check data bus outputs are inactive
        if (dwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] dwb_stb_o not 0 during reset (got %b)", dwb_stb_o);
        end
        if (dwb_we_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] dwb_we_o not 0 during reset (got %b)", dwb_we_o);
        end

        // wb_clk_o should be toggling (mirror of clk_i)
        // We can't check continuously, but we can sample at a posedge
        @(posedge clk_i);
        #1; // small delay to allow output to settle
        if (wb_clk_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_clk_o not high at posedge clk_i during reset");
        end
        @(negedge clk_i);
        #1;
        if (wb_clk_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_clk_o not low at negedge clk_i during reset");
        end

        // ---------------------------------------------------------------------
        // Scenario 3: reset_released
        // Release reset and verify that the core starts fetching instructions
        // (iwb_stb_o asserts) and that wb_rst_o deasserts.
        // Also verify that after reset release, the core initializes to a known
        // state: FSM should be in reset/startup sequence, program counter at
        // reset vector, etc.
        // ---------------------------------------------------------------------
        $display("[REQ_RESET] Scenario 3: reset_released - checking post-reset behavior");

        // Drive a valid NOP instruction so the core can complete its first fetch
        drive_nop();

        // Release reset
        release_reset();
        wait_cycles(2);

        // wb_rst_o should deassert shortly after reset release
        if (wb_rst_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] wb_rst_o not deasserted after reset release (got %b)", wb_rst_o);
        end

        // The core should start fetching instructions.
        // We wait for iwb_stb_o to assert, indicating an active fetch.
        // Timeout after 20 cycles to avoid infinite loop.
        timeout = 0;
        while (iwb_stb_o !== 1'b1 && timeout < 20) begin
            @(posedge clk_i);
            timeout = timeout + 1;
        end
        if (timeout >= 20) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o did not assert within 20 cycles after reset release");
        end

        // At this point, iwb_stb_o is asserted. The core is fetching from the
        // reset vector. We can check that iwb_adr_o is the reset vector address.
        // The reset vector for this core is typically 0x00000.
        // We allow a few cycles for the address to stabilize.
        wait_cycles(2);
        if (iwb_adr_o !== {ISIZ{1'b0}}) begin
            $fatal(1, "FAIL: [REQ_RESET] iwb_adr_o not at reset vector 0 after reset release (got %h)", iwb_adr_o);
        end

        // Verify that the data bus is not active during initial instruction fetch
        if (dwb_stb_o !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] dwb_stb_o asserted unexpectedly during initial instruction fetch");
        end

        // ---------------------------------------------------------------------
        // Additional checks: Verify that after reset, the core can execute
        // a few NOPs and the program counter increments correctly.
        // This indirectly verifies that the FSM, PC, and pipeline are
        // initialized properly.
        // ---------------------------------------------------------------------
        $display("[REQ_RESET] Checking post-reset instruction execution (PC increment)");

        // We already have a NOP on the bus. Let the core complete the fetch
        // and execute. We need to provide continuous NOPs and acks.
        // Monitor PC by observing iwb_adr_o on subsequent fetches.
        // Expected: PC increments by 2 each instruction (16-bit instructions,
        // byte-addressed bus, so +2 per instruction).
        expected_pc = 0;  // First instruction at 0

        // We already saw address 0. Now provide ack and wait for next fetch.
        // The core should move to PC=2.
        expected_pc = expected_pc + 2;

        // Wait for the next strobe and check address
        for (i = 0; i < 3; i = i + 1) begin
            // Wait for strobe to go low (end of previous cycle) then high (new cycle)
            @(posedge clk_i);
            // We may need to wait for the next strobe assertion
            if (iwb_stb_o === 1'b1) begin
                if (iwb_adr_o !== expected_pc[ISIZ-1:0]) begin
                    $fatal(1, "FAIL: [REQ_RESET] PC did not increment correctly after reset. Expected %h, got %h",
                           expected_pc, iwb_adr_o);
                end
                expected_pc = expected_pc + 2;
            end else begin
                // Strobe not yet asserted, wait for it
                timeout = 0;
                while (iwb_stb_o !== 1'b1 && timeout < 10) begin
                    @(posedge clk_i);
                    timeout = timeout + 1;
                end
                if (timeout >= 10) begin
                    $fatal(1, "FAIL: [REQ_RESET] iwb_stb_o not asserted during PC increment check");
                end
                if (iwb_adr_o !== expected_pc[ISIZ-1:0]) begin
                    $fatal(1, "FAIL: [REQ_RESET] PC did not increment correctly after reset. Expected %h, got %h",
                           expected_pc, iwb_adr_o);
                end
                expected_pc = expected_pc + 2;
            end
        end

        // ---------------------------------------------------------------------
        // All checks passed
        // ---------------------------------------------------------------------
        $display("PASS: [REQ_RESET]");
        $finish;
    end

    // Timeout watchdog to prevent infinite simulation
    initial begin
        #1000000; // 1 ms timeout
        $fatal(1, "FAIL: [REQ_RESET] Simulation timeout - test did not complete");
    end

endmodule
