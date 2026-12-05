module tb_REQ_LAST_DAY_OF_YEAR;

    // Parameters for the testbench
    localparam CLK_PERIOD = 10; // Clock period in time units
    localparam INITIAL_YEAR = 2023;
    localparam INITIAL_MONTH = 12; // December
    localparam INITIAL_DAY = 31; // Last day of December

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

        // Set initial date to December 31, 2023
        set_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // Allow time for the DUT to process the date
        #(2 * CLK_PERIOD); // Increased delay for processing

        // Check if last day of year is asserted
        check_last_day_of_year(1); // Expecting last_day_of_year to be 1

        // Increment the date to January 1, 2024
        i_ppd = 1; // Assert pulse per day
        #(CLK_PERIOD); // Wait for clock edge
        i_ppd = 0; // Deassert pulse
        #(CLK_PERIOD); // Wait for stabilization

        // Check if last day of year is deasserted
        check_last_day_of_year(0); // Expecting last_day_of_year to be 0

        // End simulation
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        $finish;
    end

    // Task to set the date via Wishbone interface
    task set_date(input int year, input int month, input int day);
        begin
            // Prepare Wishbone write operation
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {year, month, day}; // Assuming data format is {year, month, day}

            // Wait for acknowledgment
            #(CLK_PERIOD);
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Wishbone write not acknowledged");
            end

            // Clear signals
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            #(CLK_PERIOD); // Wait for stabilization
        end
    endtask

    // Task to check last day of year flag
    task check_last_day_of_year(input int expected);
        begin
            // Check the last day of year condition
            if (expected && (o_wb_data[31:0] != {1'b1, 12'b0})) begin // Assuming last_day_of_year is bit 31
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Expected last_day_of_year to be asserted");
            end
            if (!expected && (o_wb_data[31:0] == {1'b1, 12'b0})) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] Expected last_day_of_year to be deasserted");
            end
        end
    endtask

endmodule
