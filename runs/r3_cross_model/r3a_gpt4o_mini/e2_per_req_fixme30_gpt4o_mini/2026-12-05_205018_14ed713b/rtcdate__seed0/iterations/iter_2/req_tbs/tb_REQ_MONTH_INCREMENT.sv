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

        // Reset the DUT by setting initial date to December 31, 2023
        set_date(31, 12, 2023);
        
        // Test month increment on last day of month
        check_month_increment(31, 12, 2023, 1, 1, 2024); // December to January
        check_month_increment(30, 4, 2023, 1, 5, 2023); // April to May
        check_month_increment(31, 1, 2023, 1, 2, 2023); // January to February
        check_month_increment(28, 2, 2024, 1, 3, 2024); // Leap year February to March
        check_month_increment(29, 2, 2024, 1, 3, 2024); // Leap year February to March

        // End of tests
        $display("PASS: [REQ_MONTH_INCREMENT]");
        $finish;
    end

    // Task to set the date via Wishbone interface
    task set_date(input int day, input int month, input int year);
        begin
            // Prepare the data to write
            i_wb_data = {year, month, day}; // Assuming the format is {year, month, day}
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
        end
    endtask

    // Task to check month increment behavior
    task check_month_increment(input int day, input int month, input int year, 
                                input int expected_month, input int expected_day, input int expected_year);
        begin
            // Set the date
            set_date(day, month, year);
            // Wait for acknowledgment before pulsing i_ppd
            @(posedge o_wb_ack);
            // Pulse the i_ppd signal to increment the date
            i_ppd = 1;
            @(posedge i_clk);
            i_ppd = 0;
            @(posedge i_clk); // Wait for the next clock edge

            // Check the output date
            if (o_wb_data[31:16] !== expected_year) 
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Expected year %0d, got %0d", expected_year, o_wb_data[31:16]);
            if (o_wb_data[15:8] !== expected_month) 
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Expected month %0d, got %0d", expected_month, o_wb_data[15:8]);
            if (o_wb_data[7:0] !== expected_day) 
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Expected day %0d, got %0d", expected_day, o_wb_data[7:0]);
        end
    endtask

endmodule
