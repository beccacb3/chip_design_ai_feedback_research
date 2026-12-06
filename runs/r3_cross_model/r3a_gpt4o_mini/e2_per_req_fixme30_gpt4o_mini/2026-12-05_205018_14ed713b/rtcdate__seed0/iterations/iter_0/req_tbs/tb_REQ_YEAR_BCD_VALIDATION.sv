module tb_REQ_YEAR_BCD_VALIDATION;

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

        // Test case 1: year_ones_invalid
        write_year(10, 0, 0); // Set year to 1000 (invalid ones)
        check_year(0, 0, 0); // Expect year to reset to 0000

        // Test case 2: year_tens_invalid
        write_year(0, 10, 0); // Set year to 0100 (invalid tens)
        check_year(0, 0, 0); // Expect year to reset to 0000

        // Test case 3: year_hundreds_invalid
        write_year(0, 0, 10); // Set year to 0010 (invalid hundreds)
        check_year(0, 0, 0); // Expect year to reset to 0000

        // If all checks pass
        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end

    // Task to write year to DUT
    task write_year(input int ones, input int tens, input int hundreds);
        begin
            // Prepare the year data in BCD format
            i_wb_data = {hundreds, tens, ones, 0}; // Assuming year is in the upper 24 bits
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            #(CLK_PERIOD); // Wait for a clock cycle for the DUT to process
        end
    endtask

    // Task to check the year output
    task check_year(input int expected_ones, input int expected_tens, input int expected_hundreds);
        begin
            // Wait for the DUT to acknowledge
            wait(o_wb_ack);
            // Check the output year
            if (o_wb_data[3:0] != expected_ones) 
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year ones invalid, expected %0d, got %0d", expected_ones, o_wb_data[3:0]);
            if (o_wb_data[7:4] != expected_tens) 
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year tens invalid, expected %0d, got %0d", expected_tens, o_wb_data[7:4]);
            if (o_wb_data[11:8] != expected_hundreds) 
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] year hundreds invalid, expected %0d, got %0d", expected_hundreds, o_wb_data[11:8]);
        end
    endtask

endmodule
