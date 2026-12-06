module tb_REQ_MONTH_INCREMENT;

    // Parameters for the testbench
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam INITIAL_YEAR = 2023; // Starting year for the RTC
    localparam INITIAL_MONTH = 12; // Starting month for the RTC
    localparam INITIAL_DAY = 31; // Starting day for the RTC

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

        // Set initial date using Wishbone interface
        set_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // Test month increment
        test_month_increment();
        
        // End of tests
        $display("PASS: [REQ_MONTH_INCREMENT]");
        $finish;
    end

    // Task to set the date via Wishbone interface
    task set_date(input int year, input int month, input int day);
        begin
            // Write year
            write_wishbone(year);
            // Write month
            write_wishbone(month);
            // Write day
            write_wishbone(day);
        end
    endtask

    // Task to write data to Wishbone interface
    task write_wishbone(input int data);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = data;
            @(posedge i_clk);
            i_wb_stb = 0;
            @(posedge i_clk);
            i_wb_cyc = 0;
            wait(o_wb_ack); // Wait for acknowledgment
        end
    endtask

    // Test month increment scenarios
    task test_month_increment();
        begin
            // Test case: Increment from January 31 to February 1
            set_date(INITIAL_YEAR, 1, 31);
            i_ppd = 1; // Pulse the day increment
            @(posedge i_clk);
            i_ppd = 0;
            @(posedge i_clk); // Wait for the next clock cycle
            wait(o_wb_ack); // Ensure DUT has processed the increment
            check_month(2); // Expect February

            // Test case: Increment from February 28 to March 1 (non-leap year)
            set_date(INITIAL_YEAR, 2, 28);
            i_ppd = 1;
            @(posedge i_clk);
            i_ppd = 0;
            @(posedge i_clk);
            wait(o_wb_ack);
            check_month(3); // Expect March

            // Test case: Increment from February 29 to March 1 (leap year)
            set_date(INITIAL_YEAR + 1, 2, 29); // 2024 is a leap year
            i_ppd = 1;
            @(posedge i_clk);
            i_ppd = 0;
            @(posedge i_clk);
            wait(o_wb_ack);
            check_month(3); // Expect March

            // Test case: Increment from March 31 to April 1
            set_date(INITIAL_YEAR, 3, 31);
            i_ppd = 1;
            @(posedge i_clk);
            i_ppd = 0;
            @(posedge i_clk);
            wait(o_wb_ack);
            check_month(4); // Expect April

            // Test case: Increment from December 31 to January 1
            set_date(INITIAL_YEAR, 12, 31);
            i_ppd = 1;
            @(posedge i_clk);
            i_ppd = 0;
            @(posedge i_clk);
            wait(o_wb_ack);
            check_month(1); // Expect January
        end
    endtask

    // Check expected month
    task check_month(input int expected_month);
        begin
            @(posedge i_clk); // Wait for the next clock cycle
            if (o_wb_data[3:0] != (expected_month % 10) || o_wb_data[4] != (expected_month / 10)) begin
                $fatal(1, "FAIL: [REQ_MONTH_INCREMENT] Expected month %0d, got %0d", expected_month, {o_wb_data[4], o_wb_data[3:0]});
            end
        end
    endtask

endmodule
