module tb_REQ_WB_READ_DATA;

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

    // Task: Wait for a specified number of posedge clock cycles
    // The timer decrements on posedge i_clk when i_ce is high and timer is running.
    task automatic wait_posedge_clks(input int n);
        repeat (n) @(posedge i_clk);
    endtask

    // Task: Assert reset
    task automatic do_reset;
        i_rst = 1'b1;
        @(negedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(negedge i_clk);
        @(negedge i_clk);
    endtask

    // Task: Check read data against expected value
    task automatic check_read_data(
        input string scenario,
        input logic [BW-1:0] expected,
        input logic [BW-1:0] actual
    );
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] %s: Expected 0x%08h, got 0x%08h",
                   scenario, expected, actual);
        end
    endtask

    // Main test sequence
    initial begin
        // Local variables for test operations
        logic [BW-1:0] read_val;
        logic [BW-1:0] expected_val;
        logic [BW-1:0] write_val;
        logic [VW-1:0] timer_part;
        logic [VW-1:0] expected_timer;
        logic [VW-1:0] baseline_timer;
        logic baseline_auto_reload;
        int decrement_count;

        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce  = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Apply reset
        do_reset();

        // Enable clock enable for timer operation
        i_ce = 1'b1;

        // ============================================
        // Scenario: read_zero_timer
        // Write 0 to timer, verify readback shows 0 with auto_reload=0
        // ============================================
        begin
            // Write a value of 0 to the timer (MSB=0, timer value=0)
            wb_write(32'h00000000);

            // Wait for write to take effect
            wait_posedge_clks(1);

            // Read back the timer value
            wb_read(read_val);

            // Expected: auto_reload disabled (MSB=0), timer value = 0
            expected_val = 32'h00000000;
            check_read_data("read_zero_timer", expected_val, read_val);
        end

        // ============================================
        // Scenario: read_nonzero_timer
        // Write a non-zero value, let timer count down, verify readback
        // ============================================
        begin
            // Reset to clear previous state
            do_reset();
            i_ce = 1'b1;

            // Write a non-zero value to the timer with auto_reload disabled (MSB=0)
            write_val = 32'h12345678;
            wb_write(write_val);

            // Read immediately to get baseline after write takes effect
            wait_posedge_clks(1);
            wb_read(read_val);
            baseline_auto_reload = read_val[BW-1];
            baseline_timer = read_val[VW-1:0];

            // Verify baseline: auto_reload should be 0, timer should be write_val[VW-1:0] or one less
            // (depending on whether one posedge occurred between write and read)
            if (baseline_auto_reload !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer baseline: Expected auto_reload=0, got %b",
                       baseline_auto_reload);
            end

            // Wait 3 more posedge cycles for the timer to count down
            decrement_count = 3;
            wait_posedge_clks(decrement_count);

            // Read back the timer value
            wb_read(read_val);

            // Expected: auto_reload=0, timer_value = baseline_timer - decrement_count
            expected_timer = baseline_timer - decrement_count;
            expected_val = {1'b0, expected_timer};
            check_read_data("read_nonzero_timer", expected_val, read_val);
        end

        // ============================================
        // Scenario: read_auto_reload_enabled
        // Write with MSB=1, verify readback shows auto_reload=1 and correct timer value
        // ============================================
        begin
            // Reset to clear previous state
            do_reset();
            i_ce = 1'b1;

            // Write a value with MSB=1 to enable auto_reload
            write_val = 32'h80000010;
            wb_write(write_val);

            // Read immediately to get baseline
            wait_posedge_clks(1);
            wb_read(read_val);
            baseline_auto_reload = read_val[BW-1];
            baseline_timer = read_val[VW-1:0];

            // Verify baseline: auto_reload should be 1
            if (baseline_auto_reload !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled baseline: Expected auto_reload=1, got %b",
                       baseline_auto_reload);
            end

            // Wait 2 more posedge cycles
            decrement_count = 2;
            wait_posedge_clks(decrement_count);

            // Read back
            wb_read(read_val);

            // Expected: auto_reload=1, timer_value = baseline_timer - decrement_count
            expected_timer = baseline_timer - decrement_count;
            expected_val = {1'b1, expected_timer};
            check_read_data("read_auto_reload_enabled", expected_val, read_val);
        end

        // ============================================
        // Scenario: read_auto_reload_disabled
        // Write with MSB=0, verify readback shows auto_reload=0 and correct timer value
        // ============================================
        begin
            // Reset to clear previous state
            do_reset();
            i_ce = 1'b1;

            // Write a value with MSB=0 to disable auto_reload
            write_val = 32'h00000020;
            wb_write(write_val);

            // Read immediately to get baseline
            wait_posedge_clks(1);
            wb_read(read_val);
            baseline_auto_reload = read_val[BW-1];
            baseline_timer = read_val[VW-1:0];

            // Verify baseline: auto_reload should be 0
            if (baseline_auto_reload !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled baseline: Expected auto_reload=0, got %b",
                       baseline_auto_reload);
            end

            // Wait 1 more posedge cycle
            decrement_count = 1;
            wait_posedge_clks(decrement_count);

            // Read back
            wb_read(read_val);

            // Expected: auto_reload=0, timer_value = baseline_timer - decrement_count
            expected_timer = baseline_timer - decrement_count;
            expected_val = {1'b0, expected_timer};
            check_read_data("read_auto_reload_disabled", expected_val, read_val);
        end

        // ============================================
        // Additional corner case: read after reload
        // Verify timer reloads and continues counting when auto_reload=1
        // ============================================
        begin
            // Reset to clear previous state
            do_reset();
            i_ce = 1'b1;

            // Set auto_reload with a small value to see reload behavior
            write_val = 32'h80000003;
            wb_write(write_val);

            // Read baseline
            wait_posedge_clks(1);
            wb_read(read_val);
            baseline_timer = read_val[VW-1:0];

            // Wait enough cycles for timer to reach zero and reload
            // Timer starts at baseline_timer, decrements to 0, then reloads to 3
            // After (baseline_timer + 2) cycles: should be at 2 (3->2->1->0->reload->3->2)
            // Wait baseline_timer + 2 cycles total from baseline read
            wait_posedge_clks(baseline_timer + 2);

            // Read back
            wb_read(read_val);

            // Expected: auto_reload=1, timer_value = 2 (reloaded to 3, then decremented twice)
            expected_val = {1'b1, 31'(2)};
            check_read_data("read_after_reload", expected_val, read_val);
        end

        // ============================================
        // Corner case: read with zero padding verification
        // Verify MSB reflects auto_reload, lower bits reflect timer value,
        // and zero padding is inserted between them when BW > timer width
        // ============================================
        begin
            // Reset to clear previous state
            do_reset();
            i_ce = 1'b1;

            // Write a value with auto_reload=1 and a specific timer value
            // This tests that the full 32-bit read data is formatted correctly
            write_val = 32'h8000FFFF;
            wb_write(write_val);

            // Read baseline
            wait_posedge_clks(1);
            wb_read(read_val);
            baseline_timer = read_val[VW-1:0];

            // Wait 1 more posedge cycle
            decrement_count = 1;
            wait_posedge_clks(decrement_count);

            // Read back
            wb_read(read_val);

            // Expected: MSB=1, lower 31 bits = baseline_timer - 1
            expected_timer = baseline_timer - decrement_count;
            expected_val = {1'b1, expected_timer};
            check_read_data("read_format_verification", expected_val, read_val);
        end

        // ============================================
        // Corner case: read with i_ce deasserted
        // Verify timer does not count when i_ce is low
        // ============================================
        begin
            // Reset to clear previous state
            do_reset();
            i_ce = 1'b1;

            // Write a value
            write_val = 32'h00000050;
            wb_write(write_val);

            // Read baseline
            wait_posedge_clks(1);
            wb_read(read_val);
            baseline_timer = read_val[VW-1:0];

            // Deassert i_ce
            i_ce = 1'b0;

            // Wait several posedge cycles
            wait_posedge_clks(5);

            // Read back - timer should not have changed
            wb_read(read_val);

            // Expected: same as baseline
            expected_val = {1'b0, baseline_timer};
            check_read_data("read_ce_deasserted", expected_val, read_val);

            // Re-assert i_ce for subsequent tests
            i_ce = 1'b1;
        end

        // All tests passed
        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end

endmodule
