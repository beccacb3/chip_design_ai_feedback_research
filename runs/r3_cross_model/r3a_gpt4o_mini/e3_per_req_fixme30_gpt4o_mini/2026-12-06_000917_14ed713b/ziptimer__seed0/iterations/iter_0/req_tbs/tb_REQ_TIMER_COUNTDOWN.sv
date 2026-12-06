module tb_REQ_TIMER_COUNTDOWN;

    // Parameters
    localparam BW = 32;
    localparam MAX_COUNT = 10;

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

        // Test countdown active
        start_timer(MAX_COUNT);
        i_ce = 1; // Enable counting

        // Wait for countdown to complete
        wait_for_countdown(MAX_COUNT);

        // Check interrupt signal
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not asserted after countdown.");
        end

        // Check final timer value
        if (o_wb_data != 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value not zero after countdown.");
        end

        // Test countdown paused
        start_timer(MAX_COUNT);
        i_ce = 1; // Enable counting
        wait_for_countdown(MAX_COUNT - 1);
        i_ce = 0; // Pause counting

        // Wait for a clock cycle
        #10;

        // Check timer value remains the same
        if (o_wb_data != 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value changed while paused.");
        end

        // Test countdown suspended on interrupt
        start_timer(MAX_COUNT);
        i_ce = 1; // Enable counting
        wait_for_countdown(MAX_COUNT - 1);
        if (o_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt asserted prematurely.");
        end

        // Allow one more clock cycle to reach zero
        #10;

        // Check interrupt signal
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not asserted after countdown.");
        end

        // Check final timer value
        if (o_wb_data != 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value not zero after countdown.");
        end

        // All tests passed
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        $finish;
    end

    // Task to start the timer with a specific value
    task start_timer(input [BW-1:0] value);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = value;
            #10; // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
            #10; // Wait for acknowledgment
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer configuration not acknowledged.");
            end
        end
    endtask

    // Task to wait for the countdown to complete
    task wait_for_countdown(input [BW-1:0] expected_final_value);
        begin
            while (o_wb_data != expected_final_value) begin
                #10; // Wait for a clock cycle
            end
        end
    endtask

endmodule
