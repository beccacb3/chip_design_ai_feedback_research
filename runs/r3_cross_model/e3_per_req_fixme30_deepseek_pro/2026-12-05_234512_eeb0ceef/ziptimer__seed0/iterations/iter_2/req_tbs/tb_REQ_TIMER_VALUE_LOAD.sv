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
    // Deasserts CE before reading to prevent counting during the read operation,
    // then restores CE to its previous state.
    task automatic check_timer_value(input logic [BW-1:0] expected);
        logic [BW-1:0] read_data;
        logic saved_ce;
        begin
            // Save current CE state and deassert to freeze timer during read
            saved_ce = i_ce;
            i_ce = 1'b0;
            @(negedge i_clk);  // Allow CE deassertion to take effect

            wb_read(read_data);

            // Restore CE state
            i_ce = saved_ce;
            @(negedge i_clk);  // Allow CE assertion to take effect if needed

            if (read_data !== expected) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Timer value mismatch. Expected: %0d, Got: %0d", expected, read_data);
            end
        end
    endtask

    // Task: Wait for specified number of clock cycles with CE asserted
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

        // ------------------------------------------------------------
        // Test 1: load_timer_value
        // Description: Load a non-zero timer value via Wishbone write.
        // Verify that the timer value is set to the lower bits of the
        // written data, regardless of the auto-reload flag.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] test_value;
            logic [BW-1:0] expected_after_count;
            test_value = 32'hDEADBEEF;

            // Deassert CE to prevent counting during load verification
            i_ce = 1'b0;

            // Write the test value (MSB=1, which would set auto_reload if RELOADABLE=1)
            wb_write(test_value);

            // Read back and verify the timer value is exactly what was written
            // check_timer_value deasserts CE internally, so no extra counting occurs
            check_timer_value(test_value);

            // Now enable CE and verify counting behavior
            i_ce = 1'b1;

            // Wait a few cycles and check that value has decremented
            wait_cycles(3);
            expected_after_count = test_value - 3;
            check_timer_value(expected_after_count);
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

            // Deassert CE to prevent any counting during load
            i_ce = 1'b0;

            // Write zero value
            wb_write(zero_value);

            // Read back and verify the timer value is zero
            check_timer_value(zero_value);

            // Enable CE and check interrupt behavior
            i_ce = 1'b1;

            // After writing zero, the timer should be at zero and o_int should be high
            @(negedge i_clk);
            if (o_int !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Interrupt not asserted after loading zero value");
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
            logic [BW-1:0] expected_after_count;
            test_value_msb0 = 32'h7ABCDEF0; // MSB = 0

            // Deassert CE to prevent counting during load verification
            i_ce = 1'b0;

            // Write the test value
            wb_write(test_value_msb0);

            // Read back and verify
            check_timer_value(test_value_msb0);

            // Enable CE and verify counting
            i_ce = 1'b1;
            wait_cycles(2);
            expected_after_count = test_value_msb0 - 2;
            check_timer_value(expected_after_count);
        end

        // ------------------------------------------------------------
        // Test 4: Multiple consecutive writes
        // Description: Verify that multiple writes correctly update
        // the timer value each time.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] val1, val2, val3;
            logic [BW-1:0] expected_after_count;
            val1 = 32'h00000010;
            val2 = 32'h0000F000;
            val3 = 32'h55555555;

            // Deassert CE to prevent counting during load verification
            i_ce = 1'b0;

            wb_write(val1);
            check_timer_value(val1);

            wb_write(val2);
            check_timer_value(val2);

            wb_write(val3);
            check_timer_value(val3);

            // Enable CE and verify counting from last written value
            i_ce = 1'b1;
            wait_cycles(1);
            expected_after_count = val3 - 1;
            check_timer_value(expected_after_count);
        end

        // ------------------------------------------------------------
        // Test 5: Write with CE deasserted
        // Description: Verify that timer value can be loaded even when
        // CE is deasserted, and it doesn't count down.
        // ------------------------------------------------------------
        begin
            logic [BW-1:0] test_val_ce_off;
            test_val_ce_off = 32'h00000042;

            // CE already deasserted from previous test or explicitly set
            i_ce = 1'b0;
            wb_write(test_val_ce_off);
            check_timer_value(test_val_ce_off);

            // Wait and verify value doesn't change while CE is deasserted
            wait_cycles(3);
            check_timer_value(test_val_ce_off);

            // Re-enable CE for subsequent tests
            i_ce = 1'b1;
        end

        // All tests passed
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        $finish;
    end

endmodule
