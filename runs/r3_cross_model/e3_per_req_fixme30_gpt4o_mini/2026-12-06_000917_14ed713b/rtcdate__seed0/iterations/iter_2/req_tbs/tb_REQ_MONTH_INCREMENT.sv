module tb_REQ_MONTH_INCREMENT;

    // Parameters for the testbench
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

        // Reset the DUT by writing initial date (e.g., Jan 31, 2023)
        write_date(31, 1, 2023);
        
        // Test month increment
        test_month_increment();
        
        // End of tests
        $display("PASS: [REQ_MONTH_INCREMENT]");
        $finish;
    end

    // Task to write date to the DUT
    task write_date(input int day, input int month, input int year);
        begin
            // Prepare the data in the format expected by the DUT
            i_wb_data = {year, month, day}; // Assuming the DUT expects year, month, day in this order
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;

            // Wait for acknowledgment
            @(posedge i_clk);
            while (!o_wb_ack) begin
                @(posedge i_clk);
            end

            // Clear signals after acknowledgment
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            @(posedge i_clk); // Wait for next clock edge
        end
    endtask

    // Task to test month increment behavior
    task test_month_increment();
        integer expected_month;
        
        // Test for January (31 days)
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(1); // Expect month to remain January
        i_ppd = 0; #CLK_PERIOD;

        // Test for February (28 days)
        write_date(28, 2, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(2); // Expect month to remain February
        i_ppd = 0; #CLK_PERIOD;

        // Test for February (29 days, leap year)
        write_date(29, 2, 2024); // Leap year
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(2); // Expect month to remain February
        i_ppd = 0; #CLK_PERIOD;

        // Test for March (31 days)
        write_date(31, 3, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(3); // Expect month to remain March
        i_ppd = 0; #CLK_PERIOD;

        // Test for April (30 days)
        write_date(30, 4, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(4); // Expect month to remain April
        i_ppd = 0; #CLK_PERIOD;

        // Test for May (31 days)
        write_date(31, 5, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppD
        check_month(5); // Expect month to remain May
        i_ppd = 0; #CLK_PERIOD;

        // Test for June (30 days)
        write_date(30, 6, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(6); // Expect month to remain June
        i_ppd = 0; #CLK_PERIOD;

        // Test for July (31 days)
        write_date(31, 7, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(7); // Expect month to remain July
        i_ppD = 0; #CLK_PERIOD;

        // Test for August (31 days)
        write_date(31, 8, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(8); // Expect month to remain August
        i_ppd = 0; #CLK_PERIOD;

        // Test for September (30 days)
        write_date(30, 9, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(9); // Expect month to remain September
        i_ppd = 0; #CLK_PERIOD;

        // Test for October (31 days)
        write_date(31, 10, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(10); // Expect month to remain October
        i_ppd = 0; #CLK_PERIOD;

        // Test for November (30 days)
        write_date(30, 11, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(11); // Expect month to remain November
        i_ppd = 0; #CLK_PERIOD;

        // Test for December (31 days)
        write_date(31, 12, 2023);
        i_ppd = 1; #CLK_PERIOD; // Pulse i_ppd
        check_month(1); // Expect month to reset to January
        i_ppd = 0; #CLK_PERIOD;
    endtask

    // Task to check the current month
    task check_month(input int expected);
        integer current_month;
        current_month = o_wb_data[15:8]; // Assuming month is in the upper 8 bits of o_wb_data
        if (current_month != expected) begin
            $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Expected month %0d, got %0d", expected, current_month);
        end
    endtask

endmodule
