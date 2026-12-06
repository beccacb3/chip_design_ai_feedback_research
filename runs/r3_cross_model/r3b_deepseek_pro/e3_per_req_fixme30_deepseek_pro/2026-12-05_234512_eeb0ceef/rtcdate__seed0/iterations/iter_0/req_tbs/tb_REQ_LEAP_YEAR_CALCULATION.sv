module tb_REQ_LEAP_YEAR_CALCULATION;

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

    // Clock generation: 10 time units period
    always #5 i_clk = ~i_clk;

    // Task: Perform a Wishbone write to set the year register
    // The DUT expects data in a specific format. Based on typical RTC implementations,
    // we assume the year is stored in bits [31:16], month in [15:8], day in [7:0].
    // We write only the year field, keeping month and day at valid values (e.g., 1).
    task automatic wb_write_year(input [15:0] year);
        begin
            // Wait for a falling edge to avoid races, then set up the bus
            @(negedge i_clk);
            i_wb_cyc   = 1'b1;
            i_wb_stb   = 1'b1;
            i_wb_we    = 1'b1;
            // Pack: year in upper 16 bits, month=1, day=1
            i_wb_data  = {year, 8'd1, 8'd1};
            // Wait for ack
            @(posedge i_clk);
            // Wait for ack to be asserted (should be immediate in this design)
            // The spec says o_wb_ack is set in response to valid cycle and strobe.
            // We'll wait one more posedge to be safe.
            @(negedge i_clk);
            i_wb_cyc   = 1'b0;
            i_wb_stb   = 1'b0;
            i_wb_we    = 1'b0;
            i_wb_data  = 32'h0;
            // Allow a cycle for the write to take effect
            @(posedge i_clk);
        end
    endtask

    // Task: Read back the date via Wishbone
    task automatic wb_read(output [31:0] data);
        begin
            @(negedge i_clk);
            i_wb_cyc   = 1'b1;
            i_wb_stb   = 1'b1;
            i_wb_we    = 1'b0;
            i_wb_data  = 32'h0;
            @(posedge i_clk);
            // Sample data after ack
            data = o_wb_data;
            @(negedge i_clk);
            i_wb_cyc   = 1'b0;
            i_wb_stb   = 1'b0;
            @(posedge i_clk);
        end
    endtask

    // Function to compute expected leap year flag
    function automatic logic is_leap_year_func(input [15:0] year);
        logic year_divisible_by_four;
        logic century_year;
        logic four_century_year;
        begin
            year_divisible_by_four = (year % 4 == 0);
            century_year           = (year % 100 == 0);
            four_century_year      = (year % 400 == 0);
            is_leap_year_func = year_divisible_by_four && (!century_year || four_century_year);
        end
    endfunction

    // Test procedure
    initial begin
        // Initialize signals
        i_clk     = 1'b0;
        i_ppd     = 1'b0;
        i_wb_cyc  = 1'b0;
        i_wb_stb  = 1'b0;
        i_wb_we   = 1'b0;
        i_wb_data = 32'h0;

        // Wait for a few clocks to ensure DUT is out of any initial state
        repeat(5) @(posedge i_clk);

        // Test cases for leap year calculation
        // We write a year, then read back and check the year field.
        // The DUT does not expose is_leap_year directly, but we can verify
        // the date increment behavior on Feb 28 to infer leap year logic.
        // However, the requirement is to verify the is_leap_year flag computation.
        // Since the flag is internal, we must test it indirectly by setting the date
        // to Feb 28 of a given year, pulsing i_ppd, and checking if the date becomes
        // Feb 29 (leap year) or Mar 1 (non-leap year).

        // Helper task: set date to Feb 28 of a given year, pulse ppd, check result
        // Expected next day: Feb 29 if leap, Mar 1 if not.
        // We'll use a task to avoid repetition.

        // Test 1: Non-leap year (e.g., 2023)
        test_leap_year_scenario(16'd2023, 1'b0, "nonleap_year 2023");

        // Test 2: Leap year divisible by 4 but not century (e.g., 2024)
        test_leap_year_scenario(16'd2024, 1'b1, "leap_year 2024");

        // Test 3: Century non-leap year (e.g., 1900)
        test_leap_year_scenario(16'd1900, 1'b0, "century_nonleap_year 1900");

        // Test 4: Century leap year (e.g., 2000)
        test_leap_year_scenario(16'd2000, 1'b1, "century_leap_year 2000");

        // Additional corner: year 2100 (century non-leap)
        test_leap_year_scenario(16'd2100, 1'b0, "century_nonleap_year 2100");

        // Additional corner: year 2400 (century leap)
        test_leap_year_scenario(16'd2400, 1'b1, "century_leap_year 2400");

        $display("PASS: [REQ_LEAP_YEAR_CALCULATION]");
        $finish;
    end

    // Task to set date to Feb 28 of a given year, pulse ppd, and verify next day
    task automatic test_leap_year_scenario(
        input [15:0] year,
        input logic  expect_leap,
        input string scenario_name
    );
        reg [31:0] read_data;
        reg [15:0] read_year;
        reg [7:0]  read_mon;
        reg [7:0]  read_day;
        reg [7:0]  expected_day;
        reg [7:0]  expected_mon;
        begin
            // Set date to Feb 28 of the given year via Wishbone
            // Pack: year, month=2, day=28
            @(negedge i_clk);
            i_wb_cyc  = 1'b1;
            i_wb_stb  = 1'b1;
            i_wb_we   = 1'b1;
            i_wb_data = {year, 8'd2, 8'd28};
            @(posedge i_clk);
            @(negedge i_clk);
            i_wb_cyc  = 1'b0;
            i_wb_stb  = 1'b0;
            i_wb_we   = 1'b0;
            i_wb_data = 32'h0;
            @(posedge i_clk);

            // Verify write was successful by reading back
            wb_read(read_data);
            read_year = read_data[31:16];
            read_mon  = read_data[15:8];
            read_day  = read_data[7:0];
            if (read_year !== year || read_mon !== 8'd2 || read_day !== 8'd28) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Write verification failed for %s. Expected year=%0d mon=2 day=28, got year=%0d mon=%0d day=%0d",
                       scenario_name, year, read_year, read_mon, read_day);
            end

            // Pulse i_ppd for one clock cycle
            @(negedge i_clk);
            i_ppd = 1'b1;
            @(posedge i_clk);
            @(negedge i_clk);
            i_ppd = 1'b0;
            @(posedge i_clk);

            // Read back the date
            wb_read(read_data);
            read_year = read_data[31:16];
            read_mon  = read_data[15:8];
            read_day  = read_data[7:0];

            // Determine expected values
            if (expect_leap) begin
                expected_day = 8'd29;
                expected_mon = 8'd2;
            end else begin
                expected_day = 8'd1;
                expected_mon = 8'd3;
            end

            // Check results
            if (read_year !== year) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year changed unexpectedly for %s. Expected %0d, got %0d",
                       scenario_name, year, read_year);
            end
            if (read_mon !== expected_mon) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Month mismatch for %s. Expected %0d, got %0d",
                       scenario_name, expected_mon, read_mon);
            end
            if (read_day !== expected_day) begin
                $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Day mismatch for %s. Expected %0d, got %0d",
                       scenario_name, expected_day, read_day);
            end

            // Additional check: if leap year, ensure we can go from Feb 29 to Mar 1
            if (expect_leap) begin
                // Now date is Feb 29. Pulse ppd again and expect Mar 1.
                @(negedge i_clk);
                i_ppd = 1'b1;
                @(posedge i_clk);
                @(negedge i_clk);
                i_ppd = 1'b0;
                @(posedge i_clk);

                wb_read(read_data);
                read_year = read_data[31:16];
                read_mon  = read_data[15:8];
                read_day  = read_data[7:0];

                if (read_year !== year) begin
                    $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Year changed unexpectedly on Feb29->Mar1 for %s. Expected %0d, got %0d",
                           scenario_name, year, read_year);
                end
                if (read_mon !== 8'd3) begin
                    $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Month should be March after Feb29 for %s. Got %0d",
                           scenario_name, read_mon);
                end
                if (read_day !== 8'd1) begin
                    $fatal(1, "FAIL: [REQ_LEAP_YEAR_CALCULATION] Day should be 1 after Feb29 for %s. Got %0d",
                           scenario_name, read_day);
                end
            end
        end
    endtask

endmodule
