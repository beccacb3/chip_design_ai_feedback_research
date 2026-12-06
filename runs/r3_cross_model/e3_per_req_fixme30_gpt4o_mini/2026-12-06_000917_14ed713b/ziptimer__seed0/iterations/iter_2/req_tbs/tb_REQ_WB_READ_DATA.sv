module tb_REQ_WB_READ_DATA;

    // Parameters
    localparam BW = 32;
    localparam VW = BW - 1;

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

    // DUT instantiation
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

        // Test scenarios
        test_read_zero_timer();
        test_read_nonzero_timer();
        test_read_auto_reload_enabled();
        test_read_auto_reload_disabled();

        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end

    // Task to read timer value when it is zero
    task test_read_zero_timer();
        begin
            // Write initial value to timer
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h00000000; // Set timer to zero
            #10; // Wait for acknowledgment
            i_wb_stb = 0;
            i_wb_we = 0;
            #10; // Wait for a clock cycle

            // Read timer value
            i_wb_cyc = 1;
            i_wb_stb = 1;
            #10; // Wait for acknowledgment
            i_wb_stb = 0;
            i_wb_cyc = 0;
            #10; // Wait for a clock cycle

            // Check the output
            if (o_wb_data !== 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value 0, got %h", o_wb_data);
            end
        end
    endtask

    // Task to read timer value when it is non-zero
    task test_read_nonzero_timer();
        begin
            // Write initial value to timer
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = 32'h0000000A; // Set timer to 10
            #10; // Wait for acknowledgment
            i_wb_stb = 0;
            i_wb_we = 0;
            #10; // Wait for a clock cycle

            // Start the timer
            i_ce = 1;
            #30; // Allow time for countdown to occur

            // Read timer value
            i_wb_cyc = 1;
            i_wb_stb = 1;
            #10; // Wait for acknowledgment
            i_wb_stb = 0;
            i_wb_cyc = 0;
            #10; // Wait for a clock cycle

            // Check the output
            if (o_wb_data !== 32'h00000007) begin // Expecting 7 after 3 counts
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value 7, got %h", o_wb_data);
            end
        end
    endtask

    // Task to read timer value with auto-reload enabled
    task test_read_auto_reload_enabled();
        begin
            // Write initial value and enable auto-reload
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {1'b1, 31'h0000000A}; // Set timer to 10 and enable auto-reload
            #10; // Wait for acknowledgment
            i_wb_stb = 0;
            i_wb_we = 0;
            #10; // Wait for a clock cycle

            // Start the timer
            i_ce = 1;
            #40; // Allow time for countdown to zero and reload

            // Read timer value
            i_wb_cyc = 1;
            i_wb_stb = 1;
            #10; // Wait for acknowledgment
            i_wb_stb = 0;
            i_wb_cyc = 0;
            #10; // Wait for a clock cycle

            // Check the output
            if (o_wb_data !== 32'h0000000A) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value 10 with auto-reload, got %h", o_wb_data);
            end
        end
    endtask

    // Task to read timer value with auto-reload disabled
    task test_read_auto_reload_disabled();
        begin
            // Write initial value and disable auto-reload
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = {1'b0, 31'h0000000A}; // Set timer to 10 and disable auto-reload
            #10; // Wait for acknowledgment
            i_wb_stb = 0;
            i_wb_we = 0;
            #10; // Wait for a clock cycle

            // Start the timer
            i_ce = 1;
            #30; // Allow time for countdown to zero

            // Read timer value
            i_wb_cyc = 1;
            i_wb_stb = 1;
            #10; // Wait for acknowledgment
            i_wb_stb = 0;
            i_wb_cyc = 0;
            #10; // Wait for a clock cycle

            // Check the output
            if (o_wb_data !== 32'h00000000) begin
                $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value 0 with auto-reload disabled, got %h", o_wb_data);
            end
        end
    endtask

endmodule
