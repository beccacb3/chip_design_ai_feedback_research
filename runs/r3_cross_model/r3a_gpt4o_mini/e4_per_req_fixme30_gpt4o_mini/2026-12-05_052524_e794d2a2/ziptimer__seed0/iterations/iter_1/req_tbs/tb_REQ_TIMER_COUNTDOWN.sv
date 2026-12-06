module tb_REQ_TIMER_COUNTDOWN;

    // Parameters
    localparam BW = 32;
    localparam MAX_COUNT = 10; // Arbitrary max count for testing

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

        // Test countdown paused
        i_ce = 0; // Disable counting
        #10;

        // Check current value should be 0
        if (o_wb_data != 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value should be 0 when paused.");
        end

        // Test countdown suspended on interrupt
        start_timer(MAX_COUNT);
        i_ce = 1; // Enable counting
        wait_for_countdown(MAX_COUNT);

        // Check interrupt signal
        if (!o_int) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt not asserted after countdown.");
        end

        // Check if timer is suspended
        i_ce = 0; // Disable counting
        #10;

        // Check current value should be 0
        if (o_wb_data != 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Timer value should be 0 after interrupt.");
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
            i_wb_stb = 0;
            #10; // Wait for acknowledgment
            i_wb_cyc = 0;
            #10; // Additional wait for DUT to process
            if (!o_wb_ack) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Acknowledgment not received after starting timer.");
            end
        end
    endtask

    // Task to wait for the countdown to complete
    task wait_for_countdown(input [BW-1:0] initial_value);
        begin
            wait(o_wb_data == 0);
            #10; // Allow some time for the interrupt to be asserted
        end
    endtask

endmodule
