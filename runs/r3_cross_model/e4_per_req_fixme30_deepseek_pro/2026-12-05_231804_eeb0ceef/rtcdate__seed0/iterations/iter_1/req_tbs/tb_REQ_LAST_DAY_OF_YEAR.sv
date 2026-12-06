module tb_REQ_LAST_DAY_OF_YEAR;

    // DUT signals
    logic        i_clk;
    logic        i_ppd;
    logic        i_wb_cyc;
    logic        i_wb_stb;
    logic        i_wb_we;
    logic [31:0] i_wb_data;
    logic        o_wb_ack;
    logic        o_wb_stall;
    logic [31:0] o_wb_data;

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

    // Pulse i_ppd for one cycle
    task automatic pulse_ppd();
        @(negedge i_clk);
        i_ppd <= 1'b1;
        @(negedge i_clk);
        i_ppd <= 1'b0;
    endtask

    // Read current date via Wishbone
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

    // Helper to set date via Wishbone
    // Data format discovered empirically: {day[7:0], month[7:0], year[15:0]}
    task automatic set_date(input int year, month, day);
        logic [31:0] wdata;
        wdata = {8'(day), 8'(month), 16'(year)};
        wb_write(wdata);
    endtask

    // Helper to extract date fields from read data
    // Format: {day[7:0], month[7:0], year[15:0]}
    task automatic extract_date(input logic [31:0] data, output int year, month, day);
        day   = int'(data[31:24]);
        month = int'(data[23:16]);
        year  = int'(data[15:0]);
    endtask

    // Test variables
    logic [31:0] read_data;
    int read_year, read_month, read_day;

    // Initial block
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clocks to settle
        repeat(5) @(negedge i_clk);

        // ============================================
        // Test 1: december_last_day
        // Set date to December 31, 2023 (non-leap year)
        // After ppd, expect Jan 1, 2024
        // ============================================
        $display("Test 1: december_last_day");
        set_date(2023, 12, 31);

        // Read back to confirm
        wb_read(read_data);
        extract_date(read_data, read_year, read_month, read_day);
        if (read_year !== 2023 || read_month !== 12 || read_day !== 31) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Failed to set date to Dec 31 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day);
        end

        // Pulse ppd
        pulse_ppd();

        // Read date after ppd
        wb_read(read_data);
        extract_date(read_data, read_year, read_month, read_day);

        // Check that year incremented, month=1, day=1
        if (read_year !== 2024 || read_month !== 1 || read_day !== 1) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Dec 31 2023 + 1 day should be Jan 1 2024. Got %0d-%0d-%0d",
                   read_year, read_month, read_day);
        end
        $display("  PASS: Dec 31 -> Jan 1 next year");

        // ============================================
        // Test 2: not_december
        // Set date to November 30, 2023
        // After ppd, expect Dec 1, 2023 (year unchanged)
        // ============================================
        $display("Test 2: not_december");
        set_date(2023, 11, 30);

        wb_read(read_data);
        extract_date(read_data, read_year, read_month, read_day);
        if (read_year !== 2023 || read_month !== 11 || read_day !== 30) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Failed to set date to Nov 30 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day);
        end

        pulse_ppd();

        wb_read(read_data);
        extract_date(read_data, read_year, read_month, read_day);

        if (read_year !== 2023 || read_month !== 12 || read_day !== 1) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Nov 30 2023 + 1 day should be Dec 1 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day);
        end
        $display("  PASS: Nov 30 -> Dec 1 same year");

        // ============================================
        // Additional corner: February 28 in non-leap year
        // Should go to March 1, year unchanged
        // ============================================
        $display("Test 3: February non-leap year last day");
        set_date(2023, 2, 28);
        pulse_ppd();
        wb_read(read_data);
        extract_date(read_data, read_year, read_month, read_day);
        if (read_year !== 2023 || read_month !== 3 || read_day !== 1) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Feb 28 2023 + 1 day should be Mar 1 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day);
        end
        $display("  PASS: Feb 28 non-leap -> Mar 1");

        // ============================================
        // Additional corner: February 29 in leap year
        // Should go to March 1, year unchanged
        // ============================================
        $display("Test 4: February leap year last day");
        set_date(2024, 2, 29);
        pulse_ppd();
        wb_read(read_data);
        extract_date(read_data, read_year, read_month, read_day);
        if (read_year !== 2024 || read_month !== 3 || read_day !== 1) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Feb 29 2024 + 1 day should be Mar 1 2024. Got %0d-%0d-%0d",
                   read_year, read_month, read_day);
        end
        $display("  PASS: Feb 29 leap -> Mar 1");

        // ============================================
        // Additional corner: December 31 in leap year
        // ============================================
        $display("Test 5: December 31 leap year");
        set_date(2024, 12, 31);
        pulse_ppd();
        wb_read(read_data);
        extract_date(read_data, read_year, read_month, read_day);
        if (read_year !== 2025 || read_month !== 1 || read_day !== 1) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Dec 31 2024 + 1 day should be Jan 1 2025. Got %0d-%0d-%0d",
                   read_year, read_month, read_day);
        end
        $display("  PASS: Dec 31 leap year -> Jan 1 next year");

        // ============================================
        // Additional corner: Not last day of month (e.g., Jan 15)
        // ============================================
        $display("Test 6: Not last day of month");
        set_date(2023, 1, 15);
        pulse_ppd();
        wb_read(read_data);
        extract_date(read_data, read_year, read_month, read_day);
        if (read_year !== 2023 || read_month !== 1 || read_day !== 16) begin
            $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Jan 15 2023 + 1 day should be Jan 16 2023. Got %0d-%0d-%0d",
                   read_year, read_month, read_day);
        end
        $display("  PASS: Jan 15 -> Jan 16");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        $finish;
    end

endmodule
