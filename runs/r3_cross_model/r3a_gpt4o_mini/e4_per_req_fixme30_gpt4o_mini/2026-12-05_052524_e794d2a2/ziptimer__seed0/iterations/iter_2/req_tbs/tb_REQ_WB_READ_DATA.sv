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

        // Test scenarios
        read_zero_timer();
        read_nonzero_timer();
        read_auto_reload_enabled();
        read_auto_reload_disabled();

        // End simulation
        $display("PASS: [REQ_WB_READ_DATA]");
        $finish;
    end

    // Task to reset the DUT
    task reset_dut();
        begin
            i_rst = 1;
            #10;
            i_rst = 0;
            #10;
        end
    endtask

    // Task to read the timer when it is zero
    task read_zero_timer();
        reset_dut(); // Reset before test
        // Setup timer to zero
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 0; // Set timer to zero
        #10;
        i_wb_stb = 0;
        i_wb_we = 0;
        #10;

        // Read back the timer value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        #10;
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Acknowledgment not received for zero timer read.");
        end
        if (o_wb_data != 0) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value 0, got %0d", o_wb_data);
        end
        i_wb_stb = 0;
        #10;
    endtask

    // Task to read the timer when it is non-zero
    task read_nonzero_timer();
        reset_dut(); // Reset before test
        // Setup timer to a non-zero value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 10; // Set timer to 10
        #10;
        i_wb_stb = 0;
        i_wb_we = 0;
        #10;

        // Enable counting
        i_ce = 1;
        #30; // Wait for 3 clock cycles (30 time units)

        // Read back the timer value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        #10;
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Acknowledgment not received for non-zero timer read.");
        end
        if (o_wb_data != 7) begin // Expecting 7 after 3 clock cycles
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value 7, got %0d", o_wb_data);
        end
        i_wb_stb = 0;
        #10;
    endtask

    // Task to read the timer with auto-reload enabled
    task read_auto_reload_enabled();
        reset_dut(); // Reset before test
        // Setup timer with auto-reload
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {1'b1, 10'b0}; // Enable auto-reload with value 0
        #10;
        i_wb_stb = 0;
        i_wb_we = 0;
        #10;

        // Set timer value to 10
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 10; // Set timer to 10
        #10;
        i_wb_stb = 0;
        i_wb_we = 0;
        #10;

        // Enable counting
        i_ce = 1;
        #30; // Wait for timer to reach zero and reload

        // Read back the timer value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        #10;
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Acknowledgment not received for auto-reload enabled read.");
        end
        if (o_wb_data != {1'b1, 10'b0000000000}) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value with auto-reload enabled, got %0d", o_wb_data);
        end
        i_wb_stb = 0;
        #10;
    endtask

    // Task to read the timer with auto-reload disabled
    task read_auto_reload_disabled();
        reset_dut(); // Reset before test
        // Setup timer with auto-reload disabled
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = {1'b0, 10'b0}; // Disable auto-reload with value 0
        #10;
        i_wb_stb = 0;
        i_wb_we = 0;
        #10;

        // Set timer value to 10
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 10; // Set timer to 10
        #10;
        i_wb_stb = 0;
        i_wb_we = 0;
        #10;

        // Enable counting
        i_ce = 1;
        #30; // Wait for timer to reach zero

        // Read back the timer value
        i_wb_cyc = 1;
        i_wb_stb = 1;
        #10;
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Acknowledgment not received for auto-reload disabled read.");
        end
        if (o_wb_data != {1'b0, 10'b0000000000}) begin
            $fatal(1, "FAIL: [REQ_WB_READ_DATA] Expected timer value with auto-reload disabled, got %0d", o_wb_data);
        end
        i_wb_stb = 0;
        #10;
    endtask

endmodule
