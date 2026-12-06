module tb_REQ_DAY_VALIDATION;

    // DUT signals
    logic        i_clk;
    logic        i_ppd;
    logic        i_wb_cyc;
    logic        i_wb_stb;
    logic        i_wb_we;
    logic [31:0] i_wb_data;
    logic        o_wb_ack;
    wire         o_wb_stall;
    wire  [31:0] o_wb_data;

    // DUT instantiation
    rtcdate dut (
        .i_clk      (i_clk),
        .i_ppd      (i_ppd),
        .i_wb_cyc   (i_wb_cyc),
        .i_wb_stb   (i_wb_stb),
        .i_wb_we    (i_wb_we),
        .i_wb_data  (i_wb_data),
        .o_wb_ack   (o_wb_ack),
        .o_wb_stall (o_wb_stall),
        .o_wb_data  (o_wb_data)
    );

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Wishbone write task
    task automatic wb_write(input [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b1;
        i_wb_data <= data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) @(negedge i_clk);
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
    endtask

    // Wishbone read task
    task automatic wb_read(output logic [31:0] data);
        @(negedge i_clk);
        i_wb_cyc  <= 1'b1;
        i_wb_stb  <= 1'b1;
        i_wb_we   <= 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        data = o_wb_data;
        i_wb_cyc  <= 1'b0;
        i_wb_stb  <= 1'b0;
        @(negedge i_clk);
    endtask

    // Check day value via Wishbone read
    task automatic check_day(input int expected_day);
        logic [31:0] rd_data;
        wb_read(rd_data);
        // o_wb_data format: {year[15:0], month[7:0], day[7:0]} (assumed from typical RTC layout)
        // The specification says: "presents the current date (year, month, day) in a specific format"
        // We assume day is in bits [7:0]
        if (rd_data[7:0] != expected_day) begin
            $fatal(1, "FAIL: [REQ_DAY_VALIDATION] Day mismatch: expected %0d, got %0d", expected_day, rd_data[7:0]);
        end
    endtask

    // Initialize DUT to a known state
    task automatic init_dut();
        // Write a valid date: day=15, month=6, year=2024
        // Format: year[15:0], month[7:0], day[7:0]
        wb_write({16'd2024, 8'd6, 8'd15});
        // Verify write
        check_day(15);
    endtask

    // Test scenario: day_zero
    task automatic test_day_zero();
        $display("Running test_day_zero...");
        // Write day=0 via Wishbone
        wb_write({16'd2024, 8'd6, 8'd0});
        // After one clock cycle, day should be corrected to 1
        @(negedge i_clk);
        check_day(1);
        $display("test_day_zero PASSED");
    endtask

    // Test scenario: day_overflow (>31)
    task automatic test_day_overflow();
        $display("Running test_day_overflow...");
        // Write day=32 via Wishbone
        wb_write({16'd2024, 8'd6, 8'd32});
        @(negedge i_clk);
        check_day(1);
        // Also test day=255 (max 8-bit)
        wb_write({16'd2024, 8'd6, 8'd255});
        @(negedge i_clk);
        check_day(1);
        $display("test_day_overflow PASSED");
    endtask

    // Test scenario: day_bcd_invalid (BCD ones digit > 9)
    // BCD ones digit > 9 means the lower nibble (bits [3:0]) > 4'b1001
    task automatic test_day_bcd_invalid();
        logic [7:0] day_val;
        $display("Running test_day_bcd_invalid...");
        // Test several values with lower nibble > 9
        // 0x1A (26 decimal, lower nibble 0xA > 9)
        day_val = 8'h1A;
        wb_write({16'd2024, 8'd6, day_val});
        @(negedge i_clk);
        check_day(1);

        // 0x0F (15 decimal, lower nibble 0xF > 9)
        day_val = 8'h0F;
        wb_write({16'd2024, 8'd6, day_val});
        @(negedge i_clk);
        check_day(1);

        // 0x2D (45 decimal, lower nibble 0xD > 9)
        day_val = 8'h2D;
        wb_write({16'd2024, 8'd6, day_val});
        @(negedge i_clk);
        check_day(1);

        // 0x3E (62 decimal, lower nibble 0xE > 9)
        day_val = 8'h3E;
        wb_write({16'd2024, 8'd6, day_val});
        @(negedge i_clk);
        check_day(1);

        // Also verify that valid BCD values (lower nibble <= 9) are NOT reset
        // Write a valid BCD day: 0x19 (25 decimal, lower nibble 9)
        day_val = 8'h19;
        wb_write({16'd2024, 8'd6, day_val});
        @(negedge i_clk);
        check_day(8'h19);

        // Write a valid BCD day: 0x31 (49 decimal, lower nibble 1)
        day_val = 8'h31;
        wb_write({16'd2024, 8'd6, day_val});
        @(negedge i_clk);
        check_day(8'h31);

        $display("test_day_bcd_invalid PASSED");
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'd0;

        // Wait for reset-like stabilization
        repeat(5) @(negedge i_clk);

        // Initialize DUT with valid date
        init_dut();

        // Run all test scenarios
        test_day_zero();
        test_day_overflow();
        test_day_bcd_invalid();

        // All tests passed
        $display("PASS: [REQ_DAY_VALIDATION]");
        $finish;
    end

endmodule
