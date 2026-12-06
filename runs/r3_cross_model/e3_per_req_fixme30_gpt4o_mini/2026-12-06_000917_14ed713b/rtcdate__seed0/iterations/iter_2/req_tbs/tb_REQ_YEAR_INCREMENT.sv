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

        // Reset the DUT by setting the date to December 31, 9999
        set_date(31, 12, 9999);
        check_date(31, 12, 9999);

        // Test year increment scenarios
        test_year_increment();

        // End of tests
        $display("PASS: [REQ_YEAR_INCREMENT]");
        $finish;
    end

    // Task to set the date via Wishbone interface
    task set_date(input int day, input int month, input int year);
        begin
            // Prepare the data in BCD format
            i_wb_data = {year[15:0], month[3:0], day[3:0]};
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
        end
    endtask

    // Task to check the date
    task check_date(input int expected_day, input int expected_month, input int expected_year);
        begin
            @(posedge i_clk); // Wait for a clock edge
            if (o_wb_data[3:0] !== expected_day) 
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Expected day %0d, got %0d", expected_day, o_wb_data[3:0]);
            if (o_wb_data[7:4] !== expected_month) 
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Expected month %0d, got %0d", expected_month, o_wb_data[7:4]);
            if (o_wb_data[15:8] !== expected_year[7:0]) 
                $fatal(1, "FAIL: [REQ_YEAR_INCREMENT] Expected year %0d, got %0d", expected_year, o_wb_data[15:8]);
        end
    endtask

    // Test year increment scenarios
    task test_year_increment();
        // Test year ones increment
        set_date(31, 12, 9999); // Set to December 31, 9999
        i_ppd = 1; // Pulse the day signal
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge o_wb_ack); // Wait for acknowledgment after increment
        check_date(1, 1, 0); // Expect year to increment to 0 (from 9999)

        // Test year tens increment
        set_date(31, 12, 9); // Set to December 31, 0009
        i_ppd = 1;
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge o_wb_ack); // Wait for acknowledgment after increment
        check_date(1, 1, 10); // Expect year to increment to 10

        // Test year hundreds increment
        set_date(31, 12, 99); // Set to December 31, 0099
        i_ppd = 1;
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge o_wb_ack); // Wait for acknowledgment after increment
        check_date(1, 1, 100); // Expect year to increment to 100

        // Test year thousands increment
        set_date(31, 12, 999); // Set to December 31, 0999
        i_ppd = 1;
        @(posedge i_clk);
        i_ppd = 0;
        @(posedge o_wb_ack); // Wait for acknowledgment after increment
        check_date(1, 1, 1000); // Expect year to increment to 1000
    endtask

endmodule
