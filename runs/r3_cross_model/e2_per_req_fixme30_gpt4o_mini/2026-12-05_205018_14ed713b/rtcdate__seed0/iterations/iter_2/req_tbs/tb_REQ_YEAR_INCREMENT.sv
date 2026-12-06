module tb_REQ_YEAR_INCREMENT;

    // Parameters for the DUT
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT signals
    reg i_clk;
    reg i_ppd;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [31:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [31:0] o_wb_data;

    // Instantiate the DUT
    rtcdate dut (
        .i_clk(i_clk),
        .i_ppd(i_ppd),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data)
    );

    // Clock generation
    initial begin
        i_clk = 0;
        forever #(CLK_PERIOD / 2) i_clk = ~i_clk;
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_ppd = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait for DUT to stabilize
        #(CLK_PERIOD * 2);

        // Test year increment scenarios
        test_year_increment();

        // End simulation
        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end

    // Task to test year incrementing
    task test_year_increment();
        // Test case for year ones increment
        set_date(2023, 12, 31); // Set to December 31, 2023
        trigger_ppd(); // Trigger pulse to increment
        check_year(2024); // Check if year incremented to 2024

        // Test case for year tens increment
        set_date(2099, 12, 31); // Set to December 31, 2099
        trigger_ppd(); // Trigger pulse to increment
        check_year(2100); // Check if year incremented to 2100

        // Test case for year hundreds increment
        set_date(2999, 12, 31); // Set to December 31, 2999
        trigger_ppd(); // Trigger pulse to increment
        check_year(3000); // Check if year incremented to 3000

        // Test case for year thousands increment
        set_date(3999, 12, 31); // Set to December 31, 3999
        trigger_ppd(); // Trigger pulse to increment
        check_year(4000); // Check if year incremented to 4000
    endtask

    // Task to set the date via Wishbone interface
    task set_date(input int year, input int month, input int day);
        reg [13:0] year_bcd; // BCD representation of the year
        begin
            // Convert year to BCD format
            year_bcd = ((year / 1000) << 12) | (((year / 100) % 10) << 8) | (((year / 10) % 10) << 4) | (year % 10);
            // Prepare the data to write
            i_wb_data = {year_bcd, month[3:0], day[3:0]}; // Assuming month and day are 4 bits
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0; // Reset control signals
            #(CLK_PERIOD); // Wait for a clock cycle
        end
    endtask

    // Task to trigger the pulse-per-day signal
    task trigger_ppd();
        begin
            i_ppd = 1; // Assert pulse
            #(CLK_PERIOD); // Wait for a clock cycle
            i_ppd = 0; // Deassert pulse
            #(CLK_PERIOD); // Wait for a clock cycle
        end
    endtask

    // Task to check the year value
    task check_year(input int expected_year);
        reg [13:0] actual_year_bcd; // BCD representation of the actual year
        int actual_year;
        begin
            // Wait for the output to settle
            #(CLK_PERIOD);
            // Check the output year
            actual_year_bcd = o_wb_data[31:0][13:0]; // Extract BCD year
            actual_year = (actual_year_bcd[13:12] * 1000) + (actual_year_bcd[11:8] * 100) + (actual_year_bcd[7:4] * 10) + actual_year_bcd[3:0];

            if (actual_year !== expected_year) begin
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Expected year %0d, got %0d", expected_year, actual_year);
            end
        end
    endtask

endmodule
