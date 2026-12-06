module tb_REQ_TIMER_VALUE_LOAD;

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
    task automatic wb_write;
        input [BW-1:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            // Wait for acknowledge
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end
            // Hold signals for one more cycle after ack
            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Perform a Wishbone read operation
    task automatic wb_read;
        output [BW-1:0] data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            // Wait for acknowledge
            while (!o_wb_ack) begin
                @(negedge i_clk);
            end
            data = o_wb_data;
            // Hold signals for one more cycle after ack
            @(negedge i_clk);
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Apply reset
    task automatic apply_reset;
        begin
            i_rst = 1'b1;
            @(negedge i_clk);
            @(negedge i_clk);
            i_rst = 1'b0;
            @(negedge i_clk);
            @(negedge i_clk);
        end
    endtask

    // Task: Check timer value via readback
    task automatic check_timer_value;
        input [BW-1:0] expected;
        input [1023:0] context;
        logic [BW-1:0] readback;
        begin
            wb_read(readback);
            if (readback !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] %0s: Expected timer value 0x%08h, got 0x%08h",
                       context, expected, readback);
            end
        end
    endtask

    // Task: Wait for specified number of clock cycles with CE enabled
    task automatic wait_cycles;
        input int count;
        begin
            repeat (count) begin
                @(negedge i_clk);
            end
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

        // Enable clock enable for timer operation
        i_ce = 1'b1;

        // =============================================
        // Test 1: load_timer_value
        // Description: Load the timer value from Wishbone write data.
        // On any write operation, the timer value is set to the lower bits
        // of the written data, regardless of the auto-reload flag.
        // =============================================
        begin
            logic [BW-1:0] test_value;

            // Test with a non-zero value
            test_value = 32'hDEADBEEF;
            wb_write(test_value);
            check_timer_value(test_value, "load_timer_value: After writing 0xDEADBEEF");

            // Test with another value to ensure it updates correctly
            test_value = 32'h12345678;
            wb_write(test_value);
            check_timer_value(test_value, "load_timer_value: After writing 0x12345678");

            // Test with maximum value
            test_value = 32'hFFFFFFFF;
            wb_write(test_value);
            check_timer_value(test_value, "load_timer_value: After writing 0xFFFFFFFF");

            // Verify that the timer value is set regardless of auto-reload flag
            // Write with MSB set (auto-reload enabled) and verify value is still loaded
            test_value = 32'h8000ABCD;
            wb_write(test_value);
            check_timer_value(test_value, "load_timer_value: After writing 0x8000ABCD (auto-reload enabled)");

            // Write with MSB clear (auto-reload disabled) and verify value is still loaded
            test_value = 32'h0000FEDC;
            wb_write(test_value);
            check_timer_value(test_value, "load_timer_value: After writing 0x0000FEDC (auto-reload disabled)");
        end

        // =============================================
        // Test 2: load_zero_value
        // Description: Load zero into the timer value.
        // =============================================
        begin
            logic [BW-1:0] test_value;

            // First write a non-zero value to ensure timer is not already zero
            test_value = 32'hA5A5A5A5;
            wb_write(test_value);
            check_timer_value(test_value, "load_zero_value: After writing 0xA5A5A5A5 (pre-zero check)");

            // Write zero value
            test_value = 32'h00000000;
            wb_write(test_value);
            check_timer_value(test_value, "load_zero_value: After writing 0x00000000");

            // Verify that zero is correctly loaded and readable
            // Write another value and then zero again to ensure zero load works repeatedly
            test_value = 32'h55555555;
            wb_write(test_value);
            check_timer_value(test_value, "load_zero_value: After writing 0x55555555");

            test_value = 32'h00000000;
            wb_write(test_value);
            check_timer_value(test_value, "load_zero_value: After writing 0x00000000 again");

            // Verify zero with auto-reload flag set (MSB=1)
            test_value = 32'h80000000;
            wb_write(test_value);
            check_timer_value(test_value, "load_zero_value: After writing 0x80000000 (zero with auto-reload)");

            // Verify zero with auto-reload flag clear (MSB=0)
            test_value = 32'h00000000;
            wb_write(test_value);
            check_timer_value(test_value, "load_zero_value: After writing 0x00000000 (zero without auto-reload)");
        end

        // =============================================
        // Additional corner case: Verify timer value is updated on every write
        // regardless of previous state
        // =============================================
        begin
            logic [BW-1:0] test_value;

            // Rapid successive writes
            test_value = 32'h11111111;
            wb_write(test_value);
            check_timer_value(test_value, "corner: After writing 0x11111111");

            test_value = 32'h22222222;
            wb_write(test_value);
            check_timer_value(test_value, "corner: After writing 0x22222222");

            test_value = 32'h33333333;
            wb_write(test_value);
            check_timer_value(test_value, "corner: After writing 0x33333333");

            test_value = 32'h44444444;
            wb_write(test_value);
            check_timer_value(test_value, "corner: After writing 0x44444444");
        end

        // All tests passed
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        $finish;
    end

endmodule
