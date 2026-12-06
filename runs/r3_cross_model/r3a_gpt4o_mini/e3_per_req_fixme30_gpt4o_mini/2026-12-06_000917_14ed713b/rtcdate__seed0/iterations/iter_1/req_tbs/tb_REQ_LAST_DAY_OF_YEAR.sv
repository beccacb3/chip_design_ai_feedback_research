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

        // Wait for the DUT to stabilize
        #(CLK_PERIOD);

        // Set initial date to December 31, 2023
        write_date(INITIAL_YEAR, INITIAL_MONTH, INITIAL_DAY);

        // Wait for the DUT to process the write
        #(CLK_PERIOD);

        // Check if the last day of the year flag is asserted
        check_last_day_of_year(1); // Expecting last_day_of_year to be 1

        // Increment the date to January 1, 2024
        i_ppd = 1; // Assert pulse-per-day
        #(CLK_PERIOD); // Wait for clock edge
        i_ppd = 0; // Deassert pulse-per-day

        // Wait for the DUT to process the increment
        #(CLK_PERIOD);

        // Check if the last day of the year flag is deasserted
        check_last_day_of_year(0); // Expecting last_day_of_year to be 0

        // Finish the simulation
        $display("PASS: [REQ_LAST_DAY_OF_YEAR]");
        $finish;
    end

    // Task to write date to the DUT
    task write_date(input int year, input int month, input int day);
        begin
            // Prepare the data to write (assuming format: [year, month, day])
            i_wb_data = {year, month, day}; // Pack year, month, day into 32 bits
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            #(CLK_PERIOD); // Wait for the clock edge
            i_wb_stb = 0; // Deassert strobe
            #(CLK_PERIOD); // Wait for acknowledgment
            i_wb_cyc = 0; // Deassert cycle
            wait(o_wb_ack); // Wait for acknowledgment
        end
    endtask

    // Task to check the last day of year flag
    task check_last_day_of_year(input bit expected);
        begin
            // Read the output data to check the last_day_of_year flag
            // Assuming the last_day_of_year is part of the output data
            // Here we assume the last_day_of_year is the MSB of o_wb_data
            if (o_wb_data[31] !== expected) begin
                $fatal(1, "FAIL: [REQ_LAST_DAY_OF_YEAR] last_day_of_year flag mismatch. Expected: %0d, Got: %0d", expected, o_wb_data[31]);
            end
        end
    endtask

endmodule
