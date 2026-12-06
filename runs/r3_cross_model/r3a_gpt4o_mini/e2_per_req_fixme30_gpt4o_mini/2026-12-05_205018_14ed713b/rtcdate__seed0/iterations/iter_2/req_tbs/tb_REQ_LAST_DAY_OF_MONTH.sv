module tb_REQ_LAST_DAY_OF_MONTH;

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

        // Test scenarios
        test_last_day_of_month();
        $display("PASS: [REQ_LAST_DAY_OF_MONTH]");
        $finish;
    end

    // Task to test last day of month scenarios
    task test_last_day_of_month();
        // January last day
        set_date(31, 1, 2023);
        check_last_day(1);

        // February leap year last day
        set_date(29, 2, 2024);
        check_last_day(1);

        // February non-leap year last day
        set_date(28, 2, 2023);
        check_last_day(1);

        // April last day
        set_date(30, 4, 2023);
        check_last_day(1);

        // December last day
        set_date(31, 12, 2023);
        check_last_day(1);

        // Invalid month
        set_date(31, 13, 2023);
        check_last_day(0);

        // February leap year not last day
        set_date(27, 2, 2024);
        check_last_day(0);

        // Ordinary non-last day
        set_date(15, 3, 2023);
        check_last_day(0);
    endtask

    // Task to set the date via Wishbone interface
    task set_date(input int day, input int month, input int year);
        begin
            i_wb_data = {year, month, day}; // Assuming format: {year, month, day}
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            @(posedge i_clk);
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            @(posedge o_wb_ack); // Wait for acknowledgment
            #(CLK_PERIOD); // Allow time for DUT to process
        end
    endtask

    // Task to check last day of month flag
    task check_last_day(input bit expected);
        begin
            @(posedge i_clk); // Wait for clock edge
            #(CLK_PERIOD); // Additional delay to ensure output is stable
            if (expected !== (o_wb_data[0])) begin // Assuming last_day_of_month is bit 0 of o_wb_data
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_MONTH] Expected last_day_of_month = %0d, got %0d", expected, o_wb_data[0]);
            end
        end
    endtask

endmodule
