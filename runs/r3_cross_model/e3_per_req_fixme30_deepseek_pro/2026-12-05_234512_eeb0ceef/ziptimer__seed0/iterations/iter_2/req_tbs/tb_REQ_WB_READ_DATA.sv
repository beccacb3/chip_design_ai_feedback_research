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
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_zero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data);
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
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_nonzero_timer: Expected 0x%0h, got 0x%0h", expected_data, read_data);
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
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_enabled: Expected 0x%0h, got 0x%0h", expected_data, read_data);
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
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] read_auto_reload_disabled: Expected 0x%0h, got 0x%0h", expected_data, read_data);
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
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding: Expected 0x%0h, got 0x%0h", expected_data, read_data);
        end

        // Verify that bits between auto_reload and timer value are zero.
        // In this BW=32 case, there are no such bits, but we check the structure.
        if (read_data[BW-2:0] !== timer_value[BW-2:0]) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding: Timer value bits mismatch. Expected 0x%0h, got 0x%0h",
                   timer_value[BW-2:0], read_data[BW-2:0]);
        end

        // Verify auto_reload bit is at the correct position
        if (read_data[BW-1] !== auto_reload_bit) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Zero-padding: Auto-reload bit mismatch. Expected %b, got %b",
                   auto_reload_bit, read_data[BW-1]);
        end

        // All tests passed
        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end

endmodule
