module tb_REQ_LAST_DAY_OF_YEAR;

    // Parameters for the testbench
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam INITIAL_YEAR = 2023;
    localparam INITIAL_MONTH = 12;
    localparam INITIAL_DAY = 31;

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
        #(CLK_PERIOD);

        // Test case 1: Set date to December 31st
        set_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);
        check_last_day_of_year(1); // Expect last_day_of_year to be asserted

        // Test case 2: Set date to January 1st
        set_date(INITIAL_YEAR, 1, 1);
        check_last_day_of_year(0); // Expect last_day_of_year to be deasserted

        // Test case 3: Set date to December 30th
        set_date(INITIAL_YEAR, INITIAL_MONTH, 30);
        check_last_day_of_year(0); // Expect last_day_of_year to be deasserted

        // Test case 4: Set date to December 31st again
        set_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);
        check_last_day_of_year(1); // Expect last_day_of_year to be asserted

        // End of tests
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        $finish;
    end

    // Task to set the date via Wishbone interface
    task set_date(input int year, input int month, input int day);
        begin
            // Prepare the data to write (assuming format: [year, month, day])
            i_wb_data = {year, month, day};
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation

            // Wait for the next clock edge to allow DUT to process
            @(posedge i_clk);

            // Check for acknowledgment
            if (o_wb_ack !== 1) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Write operation not acknowledged");
            end

            // Clear signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;

            // Wait for next clock edge
            @(posedge i_clk);
        end
    endtask

    // Task to check the last_day_of_year flag
    task check_last_day_of_year(input bit expected);
        begin
            // Wait for the next clock edge to sample the output
            @(posedge i_clk);
            if (expected !== dut.last_day_of_year) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Expected last_day_of_year = %0d, got %0d", expected, dut.last_day_of_year);
            end
        end
    endtask

endmodule
