module tb_REQ_TIMER_VALUE_LOAD;

    // Parameters
    localparam BW = 32;

    // DUT signals
    reg i_clk;
    reg i_rst;
    reg i_ce;
    reg i_wb_cyc;
    reg i_wb_stb;
    reg i_wb_we;
    reg [BW-1:0] i_wb_data;
    wire o_wb_ack;
    wire o_wb_stall;
    wire [BW-1:0] o_wb_data;
    wire o_int;

    // Instantiate the DUT
    ziptimer #(.BW(BW)) dut (
        .i_clk(i_clk),
        .i_rst(i_rst),
        .i_ce(i_ce),
        .i_wb_cyc(i_wb_cyc),
        .i_wb_stb(i_wb_stb),
        .i_wb_we(i_wb_we),
        .i_wb_data(i_wb_data),
        .o_wb_ack(o_wb_ack),
        .o_wb_stall(o_wb_stall),
        .o_wb_data(o_wb_data),
        .o_int(o_int)
    );

    // Clock generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        i_rst = 1;
        i_ce = 0;
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Reset DUT
        #10;
        i_rst = 0;
        #10;

        // Test loading a non-zero timer value
        load_timer_value(32'h0000000A); // Load value 10
        check_timer_value(32'h0000000A);

        // Test loading zero timer value
        load_timer_value(32'h00000000); // Load value 0
        check_timer_value(32'h00000000);

        // End of tests
        $display("PASS: [REQ_TIMER_VALUE_LOAD]");
        $finish;
    end

    // Task to load timer value
    task load_timer_value(input [BW-1:0] value);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = value;
            #10; // Wait for a clock cycle
            i_wb_stb = 0; // Deassert strobe after one clock cycle
            #10; // Wait for acknowledgment
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Acknowledgment not received after loading timer value.");
            end
            i_wb_cyc = 0; // Deassert cycle
            i_wb_we = 0; // Reset write enable
            i_wb_data = 0; // Clear data
        end
    endtask

    // Task to check the timer value
    task check_timer_value(input [BW-1:0] expected_value);
        begin
            // Wait for the timer to settle
            #10;
            if (o_wb_data !== expected_value) begin
                $fatal(1, "FAIL: [REQ_TIMER_VALUE_LOAD] Expected timer value %0h, got %0h.", expected_value, o_wb_data);
            end
        end
    endtask

endmodule
