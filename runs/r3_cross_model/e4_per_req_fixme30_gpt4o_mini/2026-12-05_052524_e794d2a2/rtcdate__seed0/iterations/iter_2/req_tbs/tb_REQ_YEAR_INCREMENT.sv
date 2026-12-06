module tb_REQ_YEAR_INCREMENT;

    // Parameters
    localparam CLK_PERIOD = 10; // Clock period in time units

    // DUT Signals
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

        // Reset the DUT by writing to the year register
        write_date(1, 1, 2023); // Set to January 1, 2023

        // Test year increment scenarios
        test_year_increment();

        // End simulation
        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end

    // Task to write date to the DUT
    task write_date(input int day, input int month, input int year);
        begin
            // Write year in BCD format
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = year_to_bcd(year); // Convert year to BCD
            @(posedge i_clk);
            i_wb_stb = 0;
            @(posedge i_clk);
            i_wb_cyc = 0;

            // Write month and day
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {8'b0, month, day}; // Assuming day and month are in lower bits
            @(posedge i_clk);
            i_wb_stb = 0;
            @(posedge i_clk);
            i_wb_cyc = 0;
        end
    endtask

    // Function to convert year to BCD format
    function [31:0] year_to_bcd(input int year);
        int thousands, hundreds, tens, ones;
        begin
            thousands = year / 1000;
            hundreds = (year % 1000) / 100;
            tens = (year % 100) / 10;
            ones = year % 10;
            year_to_bcd = {thousands[3:0], hundreds[3:0], tens[3:0], ones[3:0]};
        end
    endfunction

    // Task to test year increment scenarios
    task test_year_increment();
        // Test case: Increment year from December 31, 2023 to January 1, 2024
        write_date(31, 12, 2023);
        i_ppd = 1; // Pulse the day increment
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge i_clk); // Wait for the next clock edge
        check_year(2024);

        // Test case: Increment year from December 31, 2024 to January 1, 2025
        write_date(31, 12, 2024);
        i_ppd = 1; // Pulse the day increment
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge i_clk); // Wait for the next clock edge
        check_year(2025);

        // Test case: Increment year from December 31, 2099 to January 1, 2100
        write_date(31, 12, 2099);
        i_ppd = 1; // Pulse the day increment
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge i_clk); // Wait for the next clock edge
        check_year(2100);

        // Test case: Increment year from December 31, 9999 to January 1, 10000
        write_date(31, 12, 9999);
        i_ppd = 1; // Pulse the day increment
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge i_clk); // Wait for the next clock edge
        check_year(10000);
    endtask

    // Task to check the year value
    task check_year(input int expected_year);
        int actual_year;
        // Convert BCD output to decimal year
        actual_year = (o_wb_data[3:0] + (o_wb_data[7:4] * 10) + 
                       (o_wb_data[11:8] * 100) + (o_wb_data[13:12] * 1000));

        // Check if the year matches the expected value
        if (actual_year !== expected_year) begin
            $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Expected year %0d, got %0d", expected_year, actual_year);
        end
    endtask

endmodule
