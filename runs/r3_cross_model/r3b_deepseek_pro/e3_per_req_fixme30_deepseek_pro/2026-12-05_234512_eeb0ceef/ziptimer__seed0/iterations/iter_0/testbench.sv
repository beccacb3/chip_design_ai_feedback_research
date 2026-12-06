`timescale 1ns/1ps

// ===== Requirement Group: REQ_WB_WRITE_DETECTION =====
module tb_REQ_WB_WRITE_DETECTION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    reg                     i_clk;
    reg                     i_rst;
    reg                     i_ce;
    reg                     i_wb_cyc;
    reg                     i_wb_stb;
    reg                     i_wb_we;
    reg  [(BW-1):0]         i_wb_data;
    wire                    o_wb_ack;
    wire                    o_wb_stall;
    wire [(BW-1):0]         o_wb_data;
    wire                    o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) u_dut (
        .i_clk      (i_clk),
        .i_rst      (i_rst),
        .i_ce       (i_ce),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data),
        .o_int      (o_int)
    );

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Task to apply reset
    task automatic apply_reset();
        i_rst <= 1'b1;
        i_ce  <= 1'b0;
        i_wb_cyc <= 1'b0;
        i_wb_stb <= 1'b0;
        i_wb_we  <= 1'b0;
        i_wb_data <= {BW{1'b0}};
        @(posedge i_clk);
        @(negedge i_clk);
        i_rst <= 1'b0;
        @(posedge i_clk);
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone write operation
    task automatic wb_write(input [(BW-1):0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        i_wb_data <= {BW{1'b0}};
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone read operation
    task automatic wb_read(output [(BW-1):0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Task to check that a write operation actually updates the timer value
    task automatic check_write_updates_value(input [(BW-1):0] write_val);
        reg [(BW-1):0] read_val;
        wb_write(write_val);
        wb_read(read_val);
        if (read_val !== write_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write value 0x%08h not reflected in readback (got 0x%08h)", write_val, read_val); end
        end
    endtask

    // Task to check that a non-write bus cycle does NOT update the timer value
    task automatic check_nonwrite_does_not_update();
        reg [(BW-1):0] initial_val;
        reg [(BW-1):0] read_val;
        // First, set a known value
        wb_write(32'hDEADBEEF);
        wb_read(initial_val);
        if (initial_val !== 32'hDEADBEEF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Initial write failed, got 0x%08h", initial_val); end
        end

        // Now perform a read cycle (non-write) - should not change value
        wb_read(read_val);
        if (read_val !== 32'hDEADBEEF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read cycle unexpectedly changed timer value from 0xDEADBEEF to 0x%08h", read_val); end
        end

        // Perform a cycle with cyc and stb but we=0 (read-like) - should not change value
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'hCAFECAFE;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);

        wb_read(read_val);
        if (read_val !== 32'hDEADBEEF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Non-write bus cycle (we=0) changed timer value from 0xDEADBEEF to 0x%08h", read_val); end
        end
    endtask

    // Task to check that partial strobe/cycle assertion does not trigger a write
    task automatic check_partial_signals_no_write();
        reg [(BW-1):0] initial_val;
        reg [(BW-1):0] read_val;
        // Set known value
        wb_write(32'hAAAAAAAA);
        wb_read(initial_val);
        if (initial_val !== 32'hAAAAAAAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Initial write failed, got 0x%08h", initial_val); end
        end

        // cyc=1, stb=0, we=1 -> no write
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b1;
        i_wb_data <= 32'h55555555;
        @(negedge i_clk);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        wb_read(read_val);
        if (read_val !== 32'hAAAAAAAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] cyc=1,stb=0,we=1 incorrectly triggered write (expected 0xAAAAAAAA, got 0x%08h)", read_val); end
        end

        // cyc=0, stb=1, we=1 -> no write
        @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= 32'h55555555;
        @(negedge i_clk);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        wb_read(read_val);
        if (read_val !== 32'hAAAAAAAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] cyc=0,stb=1,we=1 incorrectly triggered write (expected 0xAAAAAAAA, got 0x%08h)", read_val); end
        end

        // cyc=1, stb=1, we=0 -> no write
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        i_wb_data <= 32'h55555555;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
        wb_read(read_val);
        if (read_val !== 32'hAAAAAAAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] cyc=1,stb=1,we=0 incorrectly triggered write (expected 0xAAAAAAAA, got 0x%08h)", read_val); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = {BW{1'b0}};

        // Apply reset
        apply_reset();

        // Enable clock enable for timer operation
        i_ce <= 1'b1;
        @(negedge i_clk);

        // ============================================
        // Test 1: wb_write_asserted
        // Verify that when cyc, stb, and we are all asserted,
        // a write operation is detected and the timer value is updated.
        // ============================================
        $display("Test 1: wb_write_asserted - checking write detection with all signals asserted");
        check_write_updates_value(32'h12345678);
        check_write_updates_value(32'hFEDCBA98);
        check_write_updates_value(32'h00000000);
        check_write_updates_value(32'hFFFFFFFF);
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: wb_write_deasserted
        // Verify that when any of cyc, stb, or we is deasserted,
        // no write is detected and the timer value remains unchanged.
        // ============================================
        $display("Test 2: wb_write_deasserted - checking that non-write cycles do not update timer");
        check_nonwrite_does_not_update();
        check_partial_signals_no_write();
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: Verify that write detection gates configuration updates
        // Specifically, check that auto_reload and reload_value are only
        // updated on a valid write (cyc & stb & we).
        // ============================================
        $display("Test 3: Verifying write detection gates auto_reload configuration");
        begin
            reg [(BW-1):0] read_val;
            // Set a value with auto_reload bit set (MSB = 1 for RELOADABLE=1)
            wb_write({1'b1, {(BW-1){1'b0}}});  // MSB=1, rest=0
            wb_read(read_val);
            if (read_val !== {1'b1, {(BW-1){1'b0}}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write with auto_reload=1 failed, got 0x%08h", read_val); end
            end

            // Now attempt a non-write cycle with different data - should not change auto_reload
            @(negedge i_clk);
            i_wb_cyc  <= 1'b1;
            i_wb_stb  <= 1'b1;
            i_wb_we   <= 1'b0;  // Read, not write
            i_wb_data <= {1'b0, {(BW-1){1'b1}}};
            @(negedge i_clk);
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end
            i_wb_cyc  <= 1'b0;
            i_wb_stb  <= 1'b0;
            @(negedge i_clk);

            wb_read(read_val);
            if (read_val !== {1'b1, {(BW-1){1'b0}}}) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Non-write cycle changed auto_reload configuration (expected MSB=1, got 0x%08h)", read_val); end
            end
        end
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Verify write detection during timer running state
        // A write should update the timer value even while running.
        // ============================================
        $display("Test 4: Write detection while timer is running");
        begin
            reg [(BW-1):0] read_val;
            // Start timer with a large value
            wb_write(32'h00000010);
            // Let it count down a bit
            repeat(3) @(posedge i_clk);
            // Write a new value while running
            wb_write(32'h00000020);
            wb_read(read_val);
            if (read_val !== 32'h00000020) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write while running did not update timer value (expected 0x00000020, got 0x%08h)", read_val); end
            end
        end
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Verify that write detection properly handles back-to-back writes
        // ============================================
        $display("Test 5: Back-to-back write detection");
        begin
            reg [(BW-1):0] read_val;
            wb_write(32'h11111111);
            wb_read(read_val);
            if (read_val !== 32'h11111111) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] First back-to-back write failed, got 0x%08h", read_val); end
            end
            wb_write(32'h22222222);
            wb_read(read_val);
            if (read_val !== 32'h22222222) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Second back-to-back write failed, got 0x%08h", read_val); end
            end
        end
        $display("Test 5 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_RUNNING_CONTROL =====
module tb_REQ_RUNNING_CONTROL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // DUT signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task: perform a Wishbone write
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: perform a Wishbone read
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: wait for N clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Test variables
    logic [BW-1:0] read_data;
    int i;

    // Initial block for test execution
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset at start
        apply_reset();

        // Enable clock enable for all tests
        i_ce = 1'b1;

        // =============================================
        // Test 1: start_with_nonzero
        // Description: Write a non-zero value starts the timer.
        // =============================================
        $display("Running: start_with_nonzero");
        // Write value 10 (non-zero)
        wb_write(32'd10);
        // Check that timer is running: read back value should be less than 10 after some clocks
        wait_clks(3);
        wb_read(read_data);
        if (read_data >= 32'd10) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_nonzero: Timer did not start counting down after non-zero write. Read value: %0d", read_data); end
        end
        // Reset for next test
        apply_reset();

        // =============================================
        // Test 2: start_with_zero
        // Description: Writing zero should NOT start the timer.
        // =============================================
        $display("Running: start_with_zero");
        // Write value 0
        wb_write(32'd0);
        // Check that timer is not running: read back value should remain 0
        wait_clks(3);
        wb_read(read_data);
        if (read_data != 32'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_zero: Timer started running after zero write. Read value: %0d", read_data); end
        end
        // Also check o_int is not asserted
        if (o_int !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] start_with_zero: o_int asserted after zero write."); end
        end
        // Reset for next test
        apply_reset();

        // =============================================
        // Test 3: stop_on_zero_no_reload
        // Description: Timer stops when reaching zero and auto-reload is disabled.
        // =============================================
        $display("Running: stop_on_zero_no_reload");
        // Disable auto-reload by writing a value with MSB=0 (RELOADABLE=1, so MSB controls reload)
        // Write value 3 with MSB=0 (auto-reload disabled)
        wb_write(32'd3);
        // Wait enough clocks for timer to reach zero (3 clocks + some margin)
        wait_clks(10);
        // Check that timer stopped at 0
        wb_read(read_data);
        if (read_data != 32'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: Timer did not stop at zero. Read value: %0d", read_data); end
        end
        // Check that o_int is asserted (or was asserted) - it should be high when timer is zero
        // According to spec, o_int is generated when timer reaches zero.
        // It may be cleared by a write or i_ce deassertion, but we haven't done either.
        // However, the RTL may clear it on next clock if i_ce is high? Let's check.
        // The spec says: "It is reset by the reset signal, a new write operation, or automatically if i_ce is deasserted."
        // Since i_ce is high, o_int should remain asserted until a write or reset.
        if (o_int !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: o_int not asserted when timer reached zero."); end
        end
        // Verify timer is not running: wait more clocks and check value stays 0
        wait_clks(5);
        wb_read(read_data);
        if (read_data != 32'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] stop_on_zero_no_reload: Timer restarted after reaching zero. Read value: %0d", read_data); end
        end
        // Reset for next test
        apply_reset();

        // =============================================
        // Test 4: reset_asserted
        // Description: Timer stops running when reset is asserted.
        // =============================================
        $display("Running: reset_asserted");
        // Start timer with non-zero value
        wb_write(32'd100);
        // Let it run for a few clocks
        wait_clks(5);
        // Assert reset
        i_rst = 1'b1;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
        // After reset, timer should be stopped and value should be 0
        wb_read(read_data);
        if (read_data != 32'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: Timer value not zero after reset. Read value: %0d", read_data); end
        end
        // Check o_int is deasserted after reset
        if (o_int !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: o_int not deasserted after reset."); end
        end
        // Verify timer is not running: wait and check value stays 0
        wait_clks(5);
        wb_read(read_data);
        if (read_data != 32'd0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RUNNING_CONTROL] reset_asserted: Timer restarted after reset. Read value: %0d", read_data); end
        end

        // All tests passed
        $display("PASS: [REQ_RUNNING_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_TIMER_VALUE_LOAD =====
module tb_REQ_TIMER_VALUE_LOAD;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write operation
    task automatic wb_write(input logic [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            while (o_wb_ack !== 1'b1) begin
                @(negedge i_clk);
            end
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read(output logic [BW-1:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            while (o_wb_ack !== 1'b1) begin
                @(negedge i_clk);
            end
            data = o_wb_data;
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        begin
            i_rst = 1'b1;
            @(negedge i_clk);
            i_rst = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Check timer value via readback
    task automatic check_timer_value(input logic [BW-1:0] expected);
        logic [BW-1:0] read_data;
        begin
            wb_read(read_data);
            if (read_data !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Timer value mismatch. Expected: %0d, Got: %0d", expected, read_data); end
            end
        end
    endtask

    // Task: Wait for specified number of clock cycles with CE enabled
    task automatic wait_cycles(input int cycles);
        begin
            repeat (cycles) begin
                @(negedge i_clk);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // Enable clock enable for timer operation
        i_ce = 1'b1;

        // ------------------------------------------------------------
        // Test 1: load_timer_value
        // Description: Load a non-zero timer value via Wishbone write.
        // Verify that the timer value is set to the lower bits of the
        // written data, regardless of the auto-reload flag.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] test_value;
            test_value = 32'hDEADBEEF;

            // Write the test value (MSB=1, which would set auto_reload if RELOADABLE=1)
            wb_write(test_value);

            // Read back and verify the timer value
            check_timer_value(test_value);

            // Verify that the timer is running and counting down
            // Wait a few cycles and check that value has decremented
            wait_cycles(3);
            check_timer_value(test_value - 3);
        end

        // ------------------------------------------------------------
        // Test 2: load_zero_value
        // Description: Load zero as the timer value via Wishbone write.
        // Verify that the timer value becomes zero and interrupt is
        // generated appropriately.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] zero_value;
            zero_value = 32'h00000000;

            // Write zero value
            wb_write(zero_value);

            // Read back and verify the timer value is zero
            check_timer_value(zero_value);

            // Check that interrupt is asserted when timer is zero
            // According to spec, o_int is generated when timer reaches zero
            // After writing zero, the timer should be at zero and o_int should be high
            @(negedge i_clk);
            if (o_int !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Interrupt not asserted after loading zero value"); end
            end

            // Verify that timer stays at zero (doesn't wrap around) when CE is enabled
            wait_cycles(2);
            check_timer_value(zero_value);
        end

        // ------------------------------------------------------------
        // Test 3: load_timer_value with different MSB values
        // Description: Verify that loading a value with MSB=0 also works
        // correctly, and the timer value is set regardless of auto-reload
        // flag interpretation.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] test_value_msb0;
            test_value_msb0 = 32'h7ABCDEF0; // MSB = 0

            // Write the test value
            wb_write(test_value_msb0);

            // Read back and verify
            check_timer_value(test_value_msb0);

            // Wait and verify counting
            wait_cycles(2);
            check_timer_value(test_value_msb0 - 2);
        end

        // ------------------------------------------------------------
        // Test 4: Multiple consecutive writes
        // Description: Verify that multiple writes correctly update
        // the timer value each time.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] val1, val2, val3;
            val1 = 32'h00000010;
            val2 = 32'h0000F000;
            val3 = 32'h55555555;

            wb_write(val1);
            check_timer_value(val1);

            wb_write(val2);
            check_timer_value(val2);

            wb_write(val3);
            check_timer_value(val3);

            // Verify counting from last written value
            wait_cycles(1);
            check_timer_value(val3 - 1);
        end

        // ------------------------------------------------------------
        // Test 5: Write with CE deasserted
        // Description: Verify that timer value can be loaded even when
        // CE is deasserted, and it doesn't count down.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] test_val_ce_off;
            test_val_ce_off = 32'h00000042;

            i_ce = 1'b0;
            wb_write(test_val_ce_off);
            check_timer_value(test_val_ce_off);

            // Wait and verify value doesn't change
            wait_cycles(3);
            check_timer_value(test_val_ce_off);

            i_ce = 1'b1; // Re-enable for subsequent tests
        end

        // All tests passed
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_TIMER_COUNTDOWN =====
module tb_REQ_TIMER_COUNTDOWN;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // DUT signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write operation
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_cycles(input int unsigned cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Task: Check that o_int is asserted and timer value is zero
    task automatic check_interrupt();
        logic [BW-1:0] read_val;
        if (!o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not asserted when expected"); end
        end
        wb_read(read_val);
        if (read_val != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value not zero at interrupt. Expected 0, got %0d", read_val); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: countdown_active
        // Description: Decrements the timer value by one each clock cycle when
        // the timer is running, clock enable is asserted, and no interrupt is pending.
        // ============================================
        $display("Starting countdown_active test");

        // Configure timer: set value to 5, auto-reload disabled (MSB=0)
        wb_write(32'h0000_0005);
        i_ce = 1'b1;

        // Wait 5 cycles for countdown to reach 0
        wait_cycles(5);

        // Check interrupt and value
        check_interrupt();

        // Clear interrupt by writing new value
        wb_write(32'h0000_0003);
        i_ce = 1'b1;

        // Wait 3 cycles
        wait_cycles(3);
        check_interrupt();

        $display("countdown_active test passed");

        // ============================================
        // Test 2: countdown_paused
        // Description: Timer does not decrement when clock enable is deasserted.
        // ============================================
        $display("Starting countdown_paused test");

        // Set timer to 10, start with ce=0
        wb_write(32'h0000_000A);
        i_ce = 1'b0;

        // Wait several cycles, timer should not change
        wait_cycles(5);
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 10) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer decremented while paused. Expected 10, got %0d", read_val); end
            end
        end

        // Now enable ce and verify it counts down
        i_ce = 1'b1;
        wait_cycles(10);
        check_interrupt();

        // Pause again mid-count
        wb_write(32'h0000_0008);
        i_ce = 1'b1;
        wait_cycles(3); // should be at 5
        i_ce = 1'b0;
        wait_cycles(3); // should still be at 5
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value changed while paused. Expected 5, got %0d", read_val); end
            end
        end

        // Resume and finish
        i_ce = 1'b1;
        wait_cycles(5);
        check_interrupt();

        $display("countdown_paused test passed");

        // ============================================
        // Test 3: countdown_suspended_on_int
        // Description: Timer does not decrement further once interrupt is asserted
        // (value stays at zero) until cleared by a write or ce deassertion.
        // ============================================
        $display("Starting countdown_suspended_on_int test");

        // Set timer to 3, enable ce
        wb_write(32'h0000_0003);
        i_ce = 1'b1;
        wait_cycles(3);
        check_interrupt();

        // Now wait additional cycles, value should remain 0 and interrupt stays high
        wait_cycles(5);
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value not suspended at 0. Got %0d", read_val); end
            end
            if (!o_int) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt deasserted while timer suspended at 0"); end
            end
        end

        // Clear interrupt by writing a new value
        wb_write(32'h0000_0004);
        if (o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not cleared after write"); end
        end
        wait_cycles(4);
        check_interrupt();

        // Test suspension again, then clear by deasserting ce
        wb_write(32'h0000_0002);
        i_ce = 1'b1;
        wait_cycles(2);
        check_interrupt();
        i_ce = 1'b0;
        @(negedge i_clk);
        if (o_int) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not cleared after ce deassertion"); end
        end

        $display("countdown_suspended_on_int test passed");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_TIMER_RELOAD =====
module tb_REQ_TIMER_RELOAD;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Wishbone write task
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Wait for a specific number of clock cycles with i_ce asserted
    task automatic wait_cycles(input int count);
        for (int i = 0; i < count; i++) begin
            @(negedge i_clk);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        wait_cycles(5);
        @(negedge i_clk);
        i_rst = 1'b0;
        wait_cycles(2);

        // Enable clock enable
        i_ce = 1'b1;

        // ------------------------------------------------------------
        // Test 1: reload_on_zero
        // Description: Verify that when the timer is running, auto-reload
        // is enabled, and the timer reaches zero, it reloads from the
        // stored reload value and continues counting down.
        // ------------------------------------------------------------
        $display("Starting Test 1: reload_on_zero");

        // Set reload value and enable auto-reload
        // MSB of i_wb_data controls auto_reload when RELOADABLE=1
        // reload_value is the lower bits (BW-1:0) but the spec says
        // "most significant bit of the last written data" controls auto_reload.
        // We'll write 0x80000005: auto_reload=1, reload_value=5
        wb_write(32'h8000_0005);

        // Verify that the timer is running after write
        // Read back the timer value
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            // After write, r_value should be set to the written data
            // The spec says: "It can be set directly via write operations"
            // So r_value should be 0x80000005 initially
            if (read_val != 32'h8000_0005) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: After write, expected r_value=0x80000005, got %h", read_val); end
            end
        end

        // Wait for the timer to count down to zero
        // The timer counts down when running and i_ce is asserted
        // Starting from 5, it will take 5 cycles to reach 0
        // At cycle 5, it should reach 0, generate interrupt, and reload
        // We need to wait enough cycles for the reload to happen
        // Let's wait 10 cycles to be safe
        wait_cycles(10);

        // After reload, the timer should have reloaded to 5 (the reload_value)
        // and auto_reload should still be set
        // Check that o_int was asserted at some point (we can't check past,
        // but we can check current state)
        // Read the current timer value
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            // The value should be somewhere between 5 and 0, depending on
            // how many cycles have passed since reload
            // Since we waited 10 cycles total from initial value 5:
            // - 5 cycles to reach 0
            // - reload to 5
            // - 5 more cycles counting down
            // So current value should be 0 or 1 (depending on exact timing)
            // Actually, let's be more precise: after 10 cycles from 5,
            // we should have reached 0 at cycle 5, reloaded to 5,
            // then counted down for 5 more cycles, reaching 0 again.
            // So o_int should be asserted now.
            if (o_int != 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: Expected o_int to be asserted after reload and countdown to zero again"); end
            end
            // The value should be 0 (since we reached zero again)
            if (read_val != 32'h8000_0000 && read_val != 32'h0000_0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 1: Expected r_value to be 0 after second countdown, got %h", read_val); end
            end
        end

        // Clear the interrupt by writing again (as per spec: "It is reset by
        // the reset signal, a new write operation, or automatically if i_ce is deasserted")
        wb_write(32'h0000_0005); // auto_reload=0, value=5

        $display("Test 1 PASSED");

        // ------------------------------------------------------------
        // Test 2: no_reload_without_auto
        // Description: Verify that when auto-reload is disabled, the timer
        // does NOT reload upon reaching zero. It should stop and assert
        // interrupt, but not reload.
        // ------------------------------------------------------------
        $display("Starting Test 2: no_reload_without_auto");

        // Set timer value without auto-reload
        // Write 0x00000003: auto_reload=0, value=3
        wb_write(32'h0000_0003);

        // Verify initial value
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 32'h0000_0003) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: After write, expected r_value=0x00000003, got %h", read_val); end
            end
        end

        // Wait for timer to count down to zero (3 cycles)
        wait_cycles(5); // extra cycles to ensure we see the stop

        // After reaching zero, the timer should stop (r_running=0)
        // and o_int should be asserted
        if (o_int != 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected o_int to be asserted after countdown to zero"); end
        end

        // Read the timer value - it should be 0 and not reloaded
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            // The value should be 0 (since it stopped at zero)
            // Note: the MSB might still reflect auto_reload setting (0)
            if (read_val != 32'h0000_0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected r_value=0x00000000 after countdown without reload, got %h", read_val); end
            end
        end

        // Wait a few more cycles and verify the value doesn't change
        // (no reload, timer stopped)
        wait_cycles(3);
        begin
            logic [BW-1:0] read_val;
            wb_read(read_val);
            if (read_val != 32'h0000_0000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 2: Expected r_value to remain 0 (no reload), got %h", read_val); end
            end
        end

        $display("Test 2 PASSED");

        // ------------------------------------------------------------
        // Additional corner case: reload with i_ce deasserted
        // The spec says: "It is reset by ... automatically if i_ce is deasserted"
        // This is about o_int, not about reload. But we should verify
        // that reload still works correctly when i_ce is toggled.
        // ------------------------------------------------------------
        $display("Starting Test 3: reload behavior with i_ce toggling");

        // Set auto-reload with value 4
        wb_write(32'h8000_0004);

        // Let it count for 2 cycles (value should become 2)
        wait_cycles(2);

        // Deassert i_ce, wait, reassert
        @(negedge i_clk);
        i_ce = 1'b0;
        wait_cycles(2);
        @(negedge i_clk);
        i_ce = 1'b1;

        // Continue counting: should reach 0, reload to 4, continue
        wait_cycles(6); // 2 remaining + 4 after reload = 6 to reach 0 again

        if (o_int != 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Test 3: Expected o_int to be asserted after reload with i_ce toggling"); end
        end

        $display("Test 3 PASSED");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("PASS: [REQ_TIMER_RELOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_INTERRUPT_GENERATION =====
module tb_REQ_INTERRUPT_GENERATION;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write operation
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_clks(input int num);
        repeat (num) @(negedge i_clk);
    endtask

    // Task: Initialize the DUT
    task automatic init_dut();
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
        wait_clks(5);
        i_rst = 1'b0;
        wait_clks(2);
    endtask

    // Main test sequence
    initial begin
        logic [BW-1:0] read_data;
        logic [BW-1:0] timer_value;
        int i;

        init_dut();

        // ------------------------------------------------------------
        // Test 1: interrupt_asserted
        // Description: Generates an interrupt when the running timer
        // reaches its terminal count with clock enable asserted.
        // ------------------------------------------------------------
        $display("Test 1: interrupt_asserted");

        // Configure timer: set value to 5, auto-reload disabled
        // MSB of data controls auto_reload when RELOADABLE=1
        // data = {1'b0, 31'd5} = 32'h0000_0005
        wb_write(32'h0000_0005);

        // Enable clock enable and let timer run
        i_ce = 1'b1;
        // Timer should count down: 5,4,3,2,1,0 -> interrupt at 0
        // Wait enough cycles for the timer to reach 0
        wait_clks(10);

        // Check interrupt is asserted
        if (o_int !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_asserted: o_int not asserted after timer reached zero"); end
        end

        // Verify timer value is 0
        wb_read(read_data);
        if (read_data !== 32'h0000_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_asserted: timer value not zero after countdown"); end
        end

        $display("PASS: interrupt_asserted");

        // ------------------------------------------------------------
        // Test 2: interrupt_cleared_reset
        // Description: Reset clears the interrupt.
        // ------------------------------------------------------------
        $display("Test 2: interrupt_cleared_reset");

        // Assert reset
        i_rst = 1'b1;
        wait_clks(2);
        i_rst = 1'b0;
        wait_clks(2);

        // Check interrupt is cleared
        if (o_int !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_cleared_reset: o_int not cleared after reset"); end
        end

        $display("PASS: interrupt_cleared_reset");

        // ------------------------------------------------------------
        // Test 3: interrupt_cleared_no_ce
        // Description: Disabled clock enable clears the interrupt.
        // ------------------------------------------------------------
        $display("Test 3: interrupt_cleared_no_ce");

        // Re-configure timer and generate interrupt again
        // First, ensure timer is stopped and reset
        i_rst = 1'b1;
        wait_clks(2);
        i_rst = 1'b0;
        wait_clks(2);

        // Set timer value to 3
        wb_write(32'h0000_0003);

        // Enable CE and let timer count down to 0
        i_ce = 1'b1;
        wait_clks(10);

        // Verify interrupt is asserted
        if (o_int !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce: o_int not asserted before CE deassertion"); end
        end

        // Now deassert clock enable
        i_ce = 1'b0;
        wait_clks(2);

        // Check interrupt is cleared
        if (o_int !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_cleared_no_ce: o_int not cleared after CE deassertion"); end
        end

        $display("PASS: interrupt_cleared_no_ce");

        // ------------------------------------------------------------
        // Additional corner case: Interrupt stays asserted if CE remains high
        // and no reset or write occurs (spec says reset and disabled CE clear it)
        // ------------------------------------------------------------
        $display("Test 4: interrupt_persists_with_ce_high");

        // Reset
        i_rst = 1'b1;
        wait_clks(2);
        i_rst = 1'b0;
        wait_clks(2);

        // Set timer to 2
        wb_write(32'h0000_0002);
        i_ce = 1'b1;
        wait_clks(10);

        // Interrupt should be asserted
        if (o_int !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_persists_with_ce_high: o_int not asserted"); end
        end

        // Wait a few more cycles with CE still high
        wait_clks(5);

        // Interrupt should still be asserted (spec does not say it auto-clears)
        if (o_int !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_INTERRUPT_GENERATION] interrupt_persists_with_ce_high: o_int cleared unexpectedly while CE high"); end
        end

        $display("PASS: interrupt_persists_with_ce_high");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_INTERRUPT_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_ACKNOWLEDGE =====
module tb_REQ_WB_ACKNOWLEDGE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task to apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;
        @(posedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(posedge i_clk);
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone write cycle
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
    endtask

    // Task to perform a Wishbone read cycle
    task automatic wb_read();
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
    endtask

    // Task to check ack is asserted on the cycle after strobe
    task automatic check_ack_after_strobe();
        logic ack_detected;
        ack_detected = 1'b0;
        // Wait for the clock edge where ack should appear
        @(posedge i_clk);
        // Sample ack after posedge
        #1;
        if (o_wb_ack !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not asserted on cycle following valid bus cycle with strobe"); end
        end
        ack_detected = 1'b1;
        // Wait for ack to deassert
        @(negedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not deasserted after one cycle"); end
        end
    endtask

    // Task to check no ack when no strobe
    task automatic check_no_ack_without_strobe();
        // Ensure bus is idle
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when no bus cycle with strobe is active"); end
        end
        // Also check with cyc asserted but no stb
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when cyc is high but stb is low"); end
        end
        // Clean up
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // Test 1: ack_cycle_strobe - Write operation
        $display("Test: ack_cycle_strobe for write");
        wb_write(32'h0000_0001);
        check_ack_after_strobe();

        // Test 2: ack_cycle_strobe - Read operation
        $display("Test: ack_cycle_strobe for read");
        wb_read();
        check_ack_after_strobe();

        // Test 3: no_ack_no_strobe - Idle bus
        $display("Test: no_ack_no_strobe");
        check_no_ack_without_strobe();

        // Test 4: ack_cycle_strobe - Back-to-back operations
        $display("Test: ack_cycle_strobe back-to-back");
        wb_write(32'h0000_0002);
        check_ack_after_strobe();
        // Immediately do another write
        wb_write(32'h0000_0003);
        check_ack_after_strobe();

        // Test 5: no_ack_no_strobe - After reset
        $display("Test: no_ack_no_strobe after reset");
        apply_reset();
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted after reset without bus activity"); end
        end

        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_STALL =====
module tb_REQ_WB_STALL;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task to perform a Wishbone write
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone read
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to check o_wb_stall is deasserted
    task automatic check_stall_deasserted();
        if (o_wb_stall !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_STALL] o_wb_stall is asserted (expected 0)"); end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b1;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply reset
        repeat(5) @(negedge i_clk);
        i_rst = 1'b0;
        repeat(2) @(negedge i_clk);

        // Check o_wb_stall is deasserted after reset
        check_stall_deasserted();

        // Enable clock enable for timer operation
        i_ce = 1'b1;

        // Test 1: Check o_wb_stall during idle (no bus cycle)
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        repeat(5) @(negedge i_clk);
        check_stall_deasserted();

        // Test 2: Check o_wb_stall during a write cycle
        // Start write cycle
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = 32'h0000_0010; // Set timer value, no auto-reload
        @(negedge i_clk);
        // Check stall during the cycle before ack
        check_stall_deasserted();
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
            check_stall_deasserted();
        end
        // End cycle
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();

        // Test 3: Check o_wb_stall during a read cycle
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        // Check stall during the cycle before ack
        check_stall_deasserted();
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
            check_stall_deasserted();
        end
        // End cycle
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();

        // Test 4: Check o_wb_stall during timer countdown (no bus activity)
        // Write a value to start timer
        wb_write(32'h0000_0005);
        // Let timer count down for several cycles
        repeat(10) @(negedge i_clk);
        check_stall_deasserted();

        // Test 5: Check o_wb_stall when timer reaches zero and interrupt fires
        // Wait for interrupt
        while (!o_int) begin
            @(negedge i_clk);
            check_stall_deasserted();
        end
        // After interrupt, still check
        repeat(5) @(negedge i_clk);
        check_stall_deasserted();

        // Test 6: Check o_wb_stall during back-to-back bus cycles
        // Write cycle
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = 32'h0000_000A;
        @(negedge i_clk);
        check_stall_deasserted();
        while (!o_wb_ack) begin
            @(negedge i_clk);
            check_stall_deasserted();
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();

        // Read cycle immediately after
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();
        while (!o_wb_ack) begin
            @(negedge i_clk);
            check_stall_deasserted();
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();

        // Test 7: Check o_wb_stall with auto-reload enabled
        // Write with auto-reload bit set (MSB = 1)
        wb_write({1'b1, 31'h0000_0003});
        // Let timer run and reload
        repeat(20) @(negedge i_clk);
        check_stall_deasserted();

        // Test 8: Check o_wb_stall during reset
        i_rst = 1'b1;
        repeat(3) @(negedge i_clk);
        check_stall_deasserted();
        i_rst = 1'b0;
        repeat(2) @(negedge i_clk);
        check_stall_deasserted();

        // Test 9: Check o_wb_stall with clock enable deasserted
        i_ce = 1'b0;
        wb_write(32'h0000_000F);
        repeat(10) @(negedge i_clk);
        check_stall_deasserted();

        // Test 10: Check o_wb_stall during partial bus cycle (cyc without stb)
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        repeat(5) @(negedge i_clk);
        check_stall_deasserted();
        i_wb_cyc = 1'b0;
        @(negedge i_clk);
        check_stall_deasserted();

        // All checks passed
        $display("PASS: [REQ_WB_STALL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WB_READ_DATA =====
module tb_REQ_WB_READ_DATA;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .VW(VW),
        .RELOADABLE(RELOADABLE)
    ) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write operation
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Perform a Wishbone read operation and return data
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task: Wait for a specified number of clock cycles
    task automatic wait_clks(input int n);
        repeat (n) @(negedge i_clk);
    endtask

    // Task: Reset the DUT
    task automatic do_reset();
        i_rst = 1'b1;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
        wait_clks(5);
        @(negedge i_clk);
        i_rst = 1'b0;
        wait_clks(2);
    endtask

    // Variables for read data and expected values
    logic [BW-1:0] read_data;
    logic [BW-1:0] expected_data;
    logic [BW-2:0] timer_value;
    logic auto_reload_bit;

    // Main test sequence
    initial begin
        i_clk = 1'b0;
        do_reset();

        // Enable clock enable for timer operation
        i_ce = 1'b1;

        // ------------------------------------------------------------
        // Test 1: read_zero_timer
        // After reset, timer value should be zero. Auto-reload disabled.
        // ------------------------------------------------------------
        $display("Test 1: read_zero_timer");
        wb_read(read_data);
        // Expected: auto_reload bit = 0, timer value = 0
        // With BW=32, auto_reload is bit [BW-1] = bit 31
        // Lower bits [BW-2:0] = timer value = 0
        expected_data = {1'b0, {(BW-1){1'b0}}};
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_zero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // ------------------------------------------------------------
        // Test 2: read_nonzero_timer
        // Write a non-zero value to the timer, then read back.
        // ------------------------------------------------------------
        $display("Test 2: read_nonzero_timer");
        // Write value: auto_reload disabled (bit 31 = 0), timer value = 0x12345678
        timer_value = 32'h12345678;
        auto_reload_bit = 1'b0;
        wb_write({auto_reload_bit, timer_value[BW-2:0]});
        // Read back
        wb_read(read_data);
        expected_data = {auto_reload_bit, timer_value[BW-2:0]};
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // ------------------------------------------------------------
        // Test 3: read_auto_reload_enabled
        // Write with auto_reload bit set, then read back.
        // ------------------------------------------------------------
        $display("Test 3: read_auto_reload_enabled");
        timer_value = 32'h0A5A5A5A;
        auto_reload_bit = 1'b1;
        wb_write({auto_reload_bit, timer_value[BW-2:0]});
        wb_read(read_data);
        expected_data = {auto_reload_bit, timer_value[BW-2:0]};
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // ------------------------------------------------------------
        // Test 4: read_auto_reload_disabled
        // Write with auto_reload bit cleared, then read back.
        // ------------------------------------------------------------
        $display("Test 4: read_auto_reload_disabled");
        timer_value = 32'h0F0F0F0F;
        auto_reload_bit = 1'b0;
        wb_write({auto_reload_bit, timer_value[BW-2:0]});
        wb_read(read_data);
        expected_data = {auto_reload_bit, timer_value[BW-2:0]};
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // ------------------------------------------------------------
        // Additional corner case: Verify zero-padding between auto_reload bit and timer value
        // when timer value width is less than full bus width.
        // The specification states: "When the bit width is less than the full bus width,
        // zero padding is inserted between the auto-reload bit and the timer value."
        // Since BW=32, the timer value occupies bits [BW-2:0] = [30:0].
        // The auto_reload bit is at [BW-1] = [31].
        // There is no gap in this configuration, but we verify the structure.
        // Write a small timer value to ensure no bits outside the timer value field are set.
        // ------------------------------------------------------------
        $display("Test 5: Zero-padding verification (small timer value)");
        timer_value = 32'h00000005;
        auto_reload_bit = 1'b1;
        wb_write({auto_reload_bit, timer_value[BW-2:0]});
        wb_read(read_data);
        expected_data = {auto_reload_bit, timer_value[BW-2:0]};
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // Verify that bits between auto_reload and timer value are zero
        // In this BW=32 case, there are no such bits, but we check the structure.
        // For a smaller BW, the test would check padding. Here we ensure no stray bits.
        if (read_data[BW-2:0] !== timer_value[BW-2:0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding: Timer value bits mismatch"); end
        end

        // All tests passed
        $display("PASS: [REQ_WB_READ_DATA]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_WB_WRITE_DETECTION u_REQ_WB_WRITE_DETECTION();
    tb_REQ_RUNNING_CONTROL u_REQ_RUNNING_CONTROL();
    tb_REQ_TIMER_VALUE_LOAD u_REQ_TIMER_VALUE_LOAD();
    tb_REQ_TIMER_COUNTDOWN u_REQ_TIMER_COUNTDOWN();
    tb_REQ_TIMER_RELOAD u_REQ_TIMER_RELOAD();
    tb_REQ_INTERRUPT_GENERATION u_REQ_INTERRUPT_GENERATION();
    tb_REQ_WB_ACKNOWLEDGE u_REQ_WB_ACKNOWLEDGE();
    tb_REQ_WB_STALL u_REQ_WB_STALL();
    tb_REQ_WB_READ_DATA u_REQ_WB_READ_DATA();

    initial begin
        wait (u_REQ_WB_WRITE_DETECTION.__req_done && u_REQ_RUNNING_CONTROL.__req_done && u_REQ_TIMER_VALUE_LOAD.__req_done && u_REQ_TIMER_COUNTDOWN.__req_done && u_REQ_TIMER_RELOAD.__req_done && u_REQ_INTERRUPT_GENERATION.__req_done && u_REQ_WB_ACKNOWLEDGE.__req_done && u_REQ_WB_STALL.__req_done && u_REQ_WB_READ_DATA.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
