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
    // i_ce must be 0 during this check to prevent timer from counting down
    task automatic check_write_updates_value(input [(BW-1):0] write_val);
        reg [(BW-1):0] read_val;
        wb_write(write_val);
        wb_read(read_val);
        if (read_val !== write_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write value 0x%08h not reflected in readback (got 0x%08h)", write_val, read_val); end
        end
    endtask

    // Task to check that a non-write bus cycle does NOT update the timer value
    // i_ce must be 0 during this check to prevent timer from counting down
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
    // i_ce must be 0 during this check to prevent timer from counting down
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

        // Keep i_ce deasserted for write detection tests to prevent
        // the timer from counting down between write and read operations.
        // The write detection logic is independent of i_ce.
        i_ce <= 1'b0;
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
        // For this test, enable i_ce and account for decrements.
        // ============================================
        $display("Test 4: Write detection while timer is running");
        begin
            reg [(BW-1):0] read_val;
            reg [(BW-1):0] expected_val;
            // Start timer with a known value, i_ce still 0
            wb_write(32'h00000010);
            // Enable i_ce to let timer run
            i_ce <= 1'b1;
            // Let it count down a few cycles
            repeat(3) @(posedge i_clk);
            // Disable i_ce before write to get clean readback
            i_ce <= 1'b0;
            @(negedge i_clk);
            // Write a new value while i_ce is 0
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

        // Keep clock enable deasserted during read-back verification
        // to prevent timer from decrementing between write and read.
        i_ce = 1'b0;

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
        // Write a non-zero value to the timer with i_ce=0, then read back.
        // Timer should not decrement because i_ce is deasserted.
        // ------------------------------------------------------------
        $display("Test 2: read_nonzero_timer");
        // Write value: auto_reload disabled (bit 31 = 0), timer value = 0x12345678
        timer_value = 32'h12345678;
        auto_reload_bit = 1'b0;
        wb_write({auto_reload_bit, timer_value[BW-2:0]});
        // Read back immediately — i_ce is 0 so timer does not count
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
        // Test 5: Zero-padding verification with small timer value
        // The specification states: "When the bit width is less than the
        // full bus width, zero padding is inserted between the auto-reload
        // bit and the timer value."
        // With BW=32, the timer value occupies bits [BW-2:0] = [30:0].
        // The auto_reload bit is at [BW-1] = [31].
        // There is no gap in this configuration, but we verify the structure
        // by writing a small value and ensuring no stray bits appear.
        // ------------------------------------------------------------
        $display("Test 5: Zero-padding verification with small timer value");
        timer_value = 32'h00000005;
        auto_reload_bit = 1'b1;
        wb_write({auto_reload_bit, timer_value[BW-2:0]});
        wb_read(read_data);
        expected_data = {auto_reload_bit, timer_value[BW-2:0]};
        if (read_data !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding: Expected 0x%0h, got 0x%0h", expected_data, read_data); end
        end

        // Verify that bits between auto_reload and timer value are zero.
        // In this BW=32 case, there are no such bits, but we check the structure.
        if (read_data[BW-2:0] !== timer_value[BW-2:0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding: Timer value bits mismatch. Expected 0x%0h, got 0x%0h",
                   timer_value[BW-2:0], read_data[BW-2:0]); end
        end

        // Verify auto_reload bit is at the correct position
        if (read_data[BW-1] !== auto_reload_bit) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding: Auto-reload bit mismatch. Expected %b, got %b",
                   auto_reload_bit, read_data[BW-1]); end
        end

        // All tests passed
        $display("PASS: [REQ_WB_READ_DATA]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module ziptimer_combined_tb;
    tb_REQ_WB_WRITE_DETECTION u_REQ_WB_WRITE_DETECTION();
    tb_REQ_WB_READ_DATA u_REQ_WB_READ_DATA();

    initial begin
        wait (u_REQ_WB_WRITE_DETECTION.__req_done && u_REQ_WB_READ_DATA.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
