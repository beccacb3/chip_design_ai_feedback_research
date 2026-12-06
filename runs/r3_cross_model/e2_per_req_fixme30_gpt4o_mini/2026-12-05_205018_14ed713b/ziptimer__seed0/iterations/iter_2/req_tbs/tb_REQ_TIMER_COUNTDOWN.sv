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

        // Test countdown active
        set_timer(MAX_COUNT);
        i_ce = 1; // Enable counting
        wait_for_ack();

        // Check countdown
        for (int expected_value = MAX_COUNT; expected_value >= 0; expected_value--) begin
            #10; // Wait for one clock cycle
            if (o_int && expected_value != 0) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Interrupt asserted before reaching zero.");
            end
            // Wait for the DUT to settle before checking the output
            #5; 
            if (o_wb_data != expected_value) begin
                $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Expected countdown value %0d, got %0d.", expected_value, o_wb_data);
            end
        end

        // Test countdown paused
        i_ce = 0; // Pause counting
        #10;
        if (o_wb_data != 0) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Expected countdown value to remain at zero when paused, got %0d.", o_wb_data);
        end

        // Test countdown suspended on interrupt
        set_timer(MAX_COUNT);
        i_ce = 1; // Enable counting
        wait_for_ack();
        #10; // Allow one decrement
        if (o_wb_data != MAX_COUNT - 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Expected countdown value %0d after one decrement, got %0d.", MAX_COUNT - 1, o_wb_data);
        end

        // Assert interrupt
        wait_for_interrupt();
        i_ce = 0; // Pause counting
        #10;
        if (o_wb_data != MAX_COUNT - 1) begin
            $fatal(1, "FAIL: [REQ_TIMER_COUNTDOWN] Expected countdown value to remain at %0d after interrupt, got %0d.", MAX_COUNT - 1, o_wb_data);
        end

        // Finish test
        $display("PASS: [REQ_TIMER_COUNTDOWN]");
        $finish;
    end

    // Task to set timer value
    task set_timer(input [BW-1:0] value);
        begin
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            i_wb_data = value;
            #10; // Wait for a clock cycle
            i_wb_cyc = 0;
            i_wb_stb = 0;
            i_wb_we = 0;
        end
    endtask

    // Task to wait for acknowledgment
    task wait_for_ack();
        begin
            while (!o_wb_ack) begin
                #5; // Wait for acknowledgment
            end
        end
    endtask

    // Task to wait for interrupt
    task wait_for_interrupt();
        begin
            while (!o_int) begin
                #5; // Wait for interrupt
            end
        end
    endtask

endmodule
