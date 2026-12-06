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

        // Wait for the DUT to stabilize
        #(CLK_PERIOD * 2);

        // Test case 1: Year ones invalid (set to 10)
        write_year(10, 0, 0);
        #(CLK_PERIOD); // Wait for DUT to process
        check_year(0, 0, 0); // Expect reset to 0

        // Test case 2: Year tens invalid (set to 20)
        write_year(0, 20, 0);
        #(CLK_PERIOD); // Wait for DUT to process
        check_year(0, 0, 0); // Expect reset to 0

        // Test case 3: Year hundreds invalid (set to 100)
        write_year(0, 0, 100);
        #(CLK_PERIOD); // Wait for DUT to process
        check_year(0, 0, 0); // Expect reset to 0

        // Test case 4: Valid year (set to 2023)
        write_year(3, 2, 0);
        #(CLK_PERIOD); // Wait for DUT to process
        check_year(3, 2, 0); // Expect 2023 to remain valid

        // End of tests
        $display("PASS: [REQ_YEAR_BCD_VALIDATION]");
        $finish;
    end

    // Task to write year to the DUT
    task write_year(input logic ones, input logic tens, input logic hundreds);
        begin
            // Prepare the data in BCD format
            i_wb_data = {4'b0, hundreds[3:0], tens[3:0], ones[3:0], 24'b0}; // Only lower 8 bits are used
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0; // Reset control signals
        end
    endtask

    // Task to check the year values
    task check_year(input logic expected_ones, input logic expected_tens, input logic expected_hundreds);
        logic [31:0] year_data;
        logic [3:0] ones, tens, hundreds;
        begin
            year_data = o_wb_data; // Read the current year data from DUT
            ones = year_data[3:0];
            tens = year_data[7:4];
            hundreds = year_data[11:8];

            if (ones != expected_ones) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Year ones invalid, expected %0d, got %0d", expected_ones, ones);
            end
            if (tens != expected_tens) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Year tens invalid, expected %0d, got %0d", expected_tens, tens);
            end
            if (hundreds != expected_hundreds) begin
                $fatal(1, "FAIL: [REQ_YEAR_BCD_VALIDATION] Year hundreds invalid, expected %0d, got %0d", expected_hundreds, hundreds);
            end
        end
    endtask

endmodule
