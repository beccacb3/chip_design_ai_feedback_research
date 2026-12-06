module tb_REQ_YEAR_INCREMENT;

    // DUT signals
    reg         i_clk;
    reg         i_ppd;
    reg         i_wb_cyc;
    reg         i_wb_stb;
    reg         i_wb_we;
    reg  [31:0] i_wb_data;
    wire        o_wb_ack;
    wire        o_wb_stall;
    wire [31:0] o_wb_data;

    // Instantiate DUT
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

    // Expected year value (BCD format)
    reg [15:0] expected_year;

    // Task: Perform a Wishbone write to set the date registers
    task wb_write(input [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = data;
            @(negedge i_clk);
            // Wait for ack
            while (!o_wb_ack) @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Generate a single i_ppd pulse
    task pulse_ppd();
        begin
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(negedge i_clk);
            i_ppd = 1'b0;
            @(negedge i_clk);
        end
    endtask

    // Task: Set the date to a specific day, month, year via Wishbone
    // The DUT expects data[31:16] = year, data[15:8] = month, data[7:0] = day
    task set_date(input [7:0] day, input [7:0] month, input [15:0] year);
        reg [31:0] wb_val;
        begin
            wb_val = {year, month, day};
            wb_write(wb_val);
            expected_year = year;
        end
    endtask

    // Task: Check the current year via Wishbone read
    task check_year(input [15:0] exp_year);
        reg [31:0] read_data;
        begin
            @(negedge i_clk);
            i_wb_cyc = 1'b1;
            i_wb_stb = 1'b1;
            i_wb_we  = 1'b0;
            @(negedge i_clk);
            while (!o_wb_ack) @(negedge i_clk);
            read_data = o_wb_data;
            i_wb_cyc = 1'b0;
            i_wb_stb = 1'b0;
            @(negedge i_clk);

            if (read_data[31:16] !== exp_year) begin
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Year mismatch. Expected 0x%04h, got 0x%04h",
                       exp_year, read_data[31:16]);
            end
        end
    endtask

    // Task: Advance to December 31 of a given year and verify year increment
    task test_year_increment(input [15:0] year_before, input [15:0] year_after);
        begin
            // Set date to December 31 of year_before
            set_date(8'h31, 8'h12, year_before);
            // Verify initial year
            check_year(year_before);
            // Pulse i_ppd to move to next year
            pulse_ppd();
            // Update expected year
            expected_year = year_after;
            // Verify year after increment
            check_year(expected_year);
        end
    endtask

    // ============================================================
    // Initialization and Test Sequence
    // ============================================================
    initial begin
        // Initialize signals
        i_clk    = 1'b0;
        i_ppd    = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = 32'h0;
        expected_year = 16'h0;

        // Wait for a few clock cycles to ensure DUT is ready
        repeat(5) @(negedge i_clk);

        // ----------------------------------------------------------
        // Scenario 1: year_ones_increment
        // Year changes from 2019 to 2020 (BCD: 0x2019 -> 0x2020)
        // ----------------------------------------------------------
        $display("Test: year_ones_increment (2019 -> 2020)");
        test_year_increment(16'h2019, 16'h2020);

        // ----------------------------------------------------------
        // Scenario 2: year_tens_increment
        // Year changes from 2099 to 2100 (BCD: 0x2099 -> 0x2100)
        // ----------------------------------------------------------
        $display("Test: year_tens_increment (2099 -> 2100)");
        test_year_increment(16'h2099, 16'h2100);

        // ----------------------------------------------------------
        // Scenario 3: year_hundreds_increment
        // Year changes from 2999 to 3000 (BCD: 0x2999 -> 0x3000)
        // ----------------------------------------------------------
        $display("Test: year_hundreds_increment (2999 -> 3000)");
        test_year_increment(16'h2999, 16'h3000);

        // ----------------------------------------------------------
        // Scenario 4: year_thousands_increment
        // Year changes from 9999 to 0000 (BCD: 0x9999 -> 0x0000)
        // ----------------------------------------------------------
        $display("Test: year_thousands_increment (9999 -> 0000)");
        test_year_increment(16'h9999, 16'h0000);

        // ----------------------------------------------------------
        // Additional corner: year with carry across multiple digits
        // e.g., 1999 -> 2000
        // ----------------------------------------------------------
        $display("Test: year multi-carry (1999 -> 2000)");
        test_year_increment(16'h1999, 16'h2000);

        // All tests passed
        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end

endmodule
