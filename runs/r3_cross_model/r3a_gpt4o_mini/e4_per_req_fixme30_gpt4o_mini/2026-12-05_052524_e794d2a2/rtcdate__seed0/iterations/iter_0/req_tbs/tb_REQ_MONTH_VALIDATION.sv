module tb_REQ_MONTH_VALIDATION;

    // Parameters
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

        // Test month_zero
        check_month(0, 1); // Expect month to reset to 1

        // Test month_overflow
        check_month(13, 1); // Expect month to reset to 1

        // Test month_bcd_invalid
        check_month(10, 1); // Expect month to reset to 1 (BCD invalid)

        // If all checks pass
        $display("PASS: [REQ_MONTH_VALIDATION]");
        $finish;
    end

    // Task to check month validation
    task check_month(input int month_value, input int expected_month);
        begin
            // Write the month value to the DUT
            i_wb_data = {24'b0, month_value}; // Assuming month is in the lower 8 bits
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1; // Write operation
            #(CLK_PERIOD); // Wait for a clock cycle
            i_wb_stb = 0; // Clear strobe
            #(CLK_PERIOD); // Wait for another clock cycle for the DUT to process

            // Check the output month value
            if (o_wb_data[7:0] !== expected_month) begin
                $fatal(1, "FAIL: [REQ_MONTH_VALIDATION] Expected month %0d, got %0d", expected_month, o_wb_data[7:0]);
            end

            // Reset for next test
            i_wb_cyc = 0;
            i_wb_we = 0;
            #(CLK_PERIOD); // Wait for a clock cycle
        end
    endtask

endmodule
