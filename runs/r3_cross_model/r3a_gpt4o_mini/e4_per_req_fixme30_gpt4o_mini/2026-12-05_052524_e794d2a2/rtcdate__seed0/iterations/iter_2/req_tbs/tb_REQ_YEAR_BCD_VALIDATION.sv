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

        // Test case 1: Year ones invalid (set to 10)
        write_year(4'b1010, 4'b0000, 4'b0000);
        check_year(4'b0000, 4'b0000, 4'b0000); // Expect reset to 0

        // Test case 2: Year tens invalid (set to 20)
        write_year(4'b0000, 4'b1010, 4'b0000);
        check_year(4'b0000, 4'b0000, 4'b0000); // Expect reset to 0

        // Test case 3: Year hundreds invalid (set to 100)
        write_year(4'b0000, 4'b0000, 4'b1010);
        check_year(4'b0000, 4'b0000, 4'b0000); // Expect reset to 0

        // Test case 4: Valid year (set to 2023)
        write_year(4'b0011, 4'b0010, 4'b0000);
        check_year(4'b0011, 4'b0010, 4'b0000); // Expect 2023 to remain valid

        // End of tests
        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end

    // Task to write year to the DUT
    task write_year(input logic [3:0] ones, input logic [3:0] tens, input logic [3:0] hundreds);
        begin
            // Prepare the year data in BCD format
            i_wb_data = {hundreds, tens, ones, 28'b0}; // Only lower 8 bits are used
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            #(CLK_PERIOD); // Wait for a clock cycle to stabilize
        end
    endtask

    // Task to check the year values
    task check_year(input logic [3:0] expected_ones, input logic [3:0] expected_tens, input logic [3:0] expected_hundreds);
        logic [31:0] year_data;
        begin
            year_data = o_wb_data; // Read the output data
            if (year_data[3:0] != expected_ones) 
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Year ones invalid check failed");
            if (year_data[7:4] != expected_tens) 
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Year tens invalid check failed");
            if (year_data[11:8] != expected_hundreds) 
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Year hundreds invalid check failed");
        end
    endtask

endmodule
