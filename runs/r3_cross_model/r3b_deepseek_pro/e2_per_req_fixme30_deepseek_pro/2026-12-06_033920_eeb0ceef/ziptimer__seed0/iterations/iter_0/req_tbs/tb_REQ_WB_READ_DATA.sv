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

    // Task: Assert reset
    task automatic do_reset();
        i_rst = 1'b1;
        @(negedge i_clk);
        i_rst = 1'b0;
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
        // ============================================
        begin
            logic [BW-1:0] read_val;
            logic [BW-1:0] expected_val;

            // Write a value of 0 to the timer (starts timer with value 0)
            // The timer should immediately reach zero and generate interrupt
            // But we want to read the timer value when it's zero
            // Write 0 to set timer value to 0 and start it
            wb_write(32'h00000000);

            // Wait for the timer to process
            wait_clks(2);

            // Read back the timer value
            wb_read(read_val);

            // Expected: auto_reload disabled (MSB=0), timer value = 0
            // With BW=32, the read data is {auto_reload, timer_value[VW-1:0]}
            // VW = BW-1 = 31, so timer_value is 31 bits
            // auto_reload is bit [BW-1] = bit 31
            // timer_value is bits [VW-1:0] = bits [30:0]
            // For value 0: auto_reload=0, timer_value=0 => 32'h00000000
            expected_val = 32'h00000000;
            check_read_data("read_zero_timer", expected_val, read_val);
        end

        // ============================================
        // Scenario: read_nonzero_timer
        // ============================================
        begin
            logic [BW-1:0] read_val;
            logic [BW-1:0] expected_val;
            logic [BW-1:0] write_val;

            // Write a non-zero value to the timer
            // The MSB of write data sets auto_reload when RELOADABLE=1
            // We want auto_reload disabled, so MSB=0
            // Write value 0x12345678 (MSB=0, so auto_reload=0)
            write_val = 32'h12345678;
            wb_write(write_val);

            // Wait a few cycles for the timer to count down a bit
            wait_clks(3);

            // Read back the timer value
            wb_read(read_val);

            // Expected: auto_reload=0, timer_value = write_val - 3 (since 3 cycles passed with i_ce=1)
            // But careful: the write itself takes cycles, and the timer starts counting
            // after the write completes. Let's compute expected value.
            // After write, timer is loaded with write_val[VW-1:0] = 0x12345678 & 0x7FFFFFFF = 0x12345678
            // Then we wait 3 more negedge cycles. Timer decrements on each posedge? 
            // The spec says "decrements with each clock cycle if the timer is running and i_ce is asserted"
            // We'll assume it decrements on each clock edge where i_ce=1.
            // After 3 wait_clks (3 negedge), the timer should have decremented by 3.
            // But we need to account for the cycle where write completes.
            // Let's just check that the value is less than the initial and non-zero.
            // Actually, to be precise, let's track expected value.
            // After wb_write completes, timer is loaded. Then wait_clks(3) does 3 negedge waits.
            // The timer likely updates on posedge, so after 3 negedge, 3 posedge have occurred.
            // Expected timer value = 0x12345678 - 3 = 0x12345675
            expected_val = {1'b0, (write_val[VW-1:0] - 3)};
            check_read_data("read_nonzero_timer", expected_val, read_val);
        end

        // ============================================
        // Scenario: read_auto_reload_enabled
        // ============================================
        begin
            logic [BW-1:0] read_val;
            logic [BW-1:0] expected_val;
            logic [BW-1:0] write_val;

            // Write a value with MSB=1 to enable auto_reload
            // The reload value is the lower bits
            write_val = 32'h80000010; // auto_reload=1, reload_value=0x10
            wb_write(write_val);

            // Wait a bit
            wait_clks(2);

            // Read back
            wb_read(read_val);

            // Expected: auto_reload=1, timer_value = 0x10 - 2 = 0x0E
            // But careful: the read data format is {auto_reload, timer_value[VW-1:0]}
            // auto_reload is bit [BW-1] = bit 31
            // timer_value is bits [VW-1:0] = bits [30:0]
            // So expected = {1'b1, (0x10 - 2)} = 32'h8000000E
            expected_val = {1'b1, (16'(write_val[VW-1:0]) - 2)};
            check_read_data("read_auto_reload_enabled", expected_val, read_val);
        end

        // ============================================
        // Scenario: read_auto_reload_disabled
        // ============================================
        begin
            logic [BW-1:0] read_val;
            logic [BW-1:0] expected_val;
            logic [BW-1:0] write_val;

            // Write a value with MSB=0 to disable auto_reload
            write_val = 32'h00000020;
            wb_write(write_val);

            // Wait a bit
            wait_clks(1);

            // Read back
            wb_read(read_val);

            // Expected: auto_reload=0, timer_value = 0x20 - 1 = 0x1F
            expected_val = {1'b0, (write_val[VW-1:0] - 1)};
            check_read_data("read_auto_reload_disabled", expected_val, read_val);
        end

        // ============================================
        // Additional corner case: read after reload
        // ============================================
        begin
            logic [BW-1:0] read_val;
            logic [BW-1:0] expected_val;
            logic [BW-1:0] write_val;

            // Set auto_reload with a small value to see reload behavior
            write_val = 32'h80000003; // auto_reload=1, reload_value=3
            wb_write(write_val);

            // Wait enough cycles for timer to reach zero and reload
            // Timer starts at 3, decrements to 0 in 3 cycles, then reloads to 3
            // After 5 cycles: 3->2->1->0->reload->3->2
            wait_clks(5);

            // Read back
            wb_read(read_val);

            // Expected: auto_reload=1, timer_value = 2 (since 5 cycles: 3,2,1,0,3,2)
            expected_val = {1'b1, 31'(2)};
            check_read_data("read_after_reload", expected_val, read_val);
        end

        // ============================================
        // Corner case: read with zero padding
        // The spec says: "When the bit width is less than the full bus width,
        // zero padding is inserted between the auto-reload bit and the timer value."
        // With BW=32, VW=31, there is no padding because timer value uses all remaining bits.
        // But we should verify the format is correct.
        // ============================================
        begin
            logic [BW-1:0] read_val;
            logic [BW-1:0] expected_val;
            logic [BW-1:0] write_val;

            // Write a value with auto_reload=1 and a specific timer value
            write_val = 32'h8000FFFF; // auto_reload=1, timer_value=0x00FFFF
            wb_write(write_val);

            wait_clks(1);

            wb_read(read_val);

            // Expected: MSB=1, lower 31 bits = 0x00FFFF - 1 = 0x00FFFE
            expected_val = {1'b1, (write_val[VW-1:0] - 1)};
            check_read_data("read_format_verification", expected_val, read_val);
        end

        // All tests passed
        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end

endmodule
