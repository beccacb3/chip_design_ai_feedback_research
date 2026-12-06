module tb_REQ_WB_READ_DATA;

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
    task automatic wait_cycles(input int cycles);
        repeat (cycles) @(negedge i_clk);
    endtask

    // Task: Apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        wait_cycles(2);
        i_rst = 1'b0;
        wait_cycles(2);
    endtask

    // Variables for test
    logic [BW-1:0] read_data;
    logic [BW-1:0] expected_data;
    logic [BW-1:0] write_val;
    logic [VW-1:0] timer_val;
    logic auto_reload_bit;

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

        // Keep clock enable low for static read-back tests
        // to prevent timer from counting down between write and read
        i_ce = 1'b0;

        // ============================================
        // Test 1: read_zero_timer
        // After reset, timer value should be zero.
        // ============================================
        wb_read(read_data);
        // Expected: auto_reload bit (MSB) = 0, timer value = 0
        // Zero padding between MSB and timer value: all bits [BW-2:0] should be 0
        expected_data = '0;
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_zero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // ============================================
        // Test 2: read_nonzero_timer
        // Write a value to set the timer, then read back.
        // i_ce is low so timer does not count down.
        // ============================================
        write_val = 32'h0000_1234; // Non-zero value, auto_reload disabled (MSB=0)
        wb_write(write_val);
        // After write, timer should hold the written value (i_ce=0 prevents counting)
        wb_read(read_data);
        // Expected: MSB = 0, timer value = write_val[VW-1:0]
        // Since VW = BW-1 = 31, timer occupies bits [30:0], MSB bit 31 is auto_reload
        expected_data = write_val;
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // ============================================
        // Test 3: read_auto_reload_enabled
        // Write with MSB=1 to enable auto_reload, then read.
        // ============================================
        write_val = 32'h8000_5678; // MSB=1 enables auto_reload, timer value = 31'h000_5678
        wb_write(write_val);
        wb_read(read_data);
        expected_data = write_val; // {1'b1, 31'h000_5678}
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // ============================================
        // Test 4: read_auto_reload_disabled
        // Write with MSB=0 to disable auto_reload, then read.
        // ============================================
        write_val = 32'h0000_9ABC; // MSB=0 disables auto_reload, timer value = 31'h000_9ABC
        wb_write(write_val);
        wb_read(read_data);
        expected_data = write_val;
        if (read_data !== expected_data) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // ============================================
        // Test 5: Verify timer value updates when counting down
        // Enable i_ce, write a value, let it count, then read.
        // ============================================
        i_ce = 1'b1;
        write_val = 32'h0000_000A; // Timer = 10, auto_reload disabled
        wb_write(write_val);
        // Wait a few cycles with i_ce=1 so timer counts down
        wait_cycles(3);
        // Disable i_ce to freeze timer for stable read
        i_ce = 1'b0;
        wait_cycles(1);
        wb_read(read_data);
        // Expected: auto_reload bit = 0, timer value < 10 and > 0
        if (read_data[BW-1] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Auto-reload bit should be 0 after counting down");
        end
        // Extract timer value from lower bits
        timer_val = read_data[VW-1:0];
        if (timer_val >= 31'd10) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value should have decreased from 10, got 0x%0h", read_data);
        end
        if (timer_val == 31'd0) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value should not be zero yet after only 3 cycles from 10");
        end

        // ============================================
        // Test 6: Verify auto_reload bit preserved during countdown
        // Write with auto_reload enabled, let it count, verify MSB remains 1
        // ============================================
        i_ce = 1'b1;
        write_val = 32'h8000_0005; // auto_reload=1, timer=5
        wb_write(write_val);
        wait_cycles(2);
        i_ce = 1'b0;
        wait_cycles(1);
        wb_read(read_data);
        if (read_data[BW-1] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Auto-reload bit should remain 1 during countdown, got 0x%0h", read_data);
        end
        timer_val = read_data[VW-1:0];
        if (timer_val >= 31'd5) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Timer value should have decreased from 5, got 0x%0h", read_data);
        end

        // ============================================
        // Test 7: Verify zero padding between auto_reload bit and timer value
        // When VW < BW-1 there would be padding. With BW=32, VW=31, VW = BW-1,
        // so no padding bits exist. We verify that bits [BW-2:VW] are zero
        // (which is an empty range here, so trivially satisfied).
        // We also verify that the timer value occupies exactly bits [VW-1:0].
        // ============================================
        i_ce = 1'b0;
        write_val = 32'h4000_0000; // auto_reload=0 (bit31=0), bit30=1, rest=0
        wb_write(write_val);
        wb_read(read_data);
        // MSB should be 0 (auto_reload disabled)
        if (read_data[BW-1] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding test: MSB should be 0");
        end
        // Bit [VW-1] (bit 30) should reflect timer value bit 30
        if (read_data[VW-1] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding test: timer MSB should be 1, got 0x%0h", read_data);
        end
        // Lower bits should be 0
        if (read_data[VW-2:0] !== '0) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding test: lower timer bits should be 0, got 0x%0h", read_data);
        end

        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end

endmodule
