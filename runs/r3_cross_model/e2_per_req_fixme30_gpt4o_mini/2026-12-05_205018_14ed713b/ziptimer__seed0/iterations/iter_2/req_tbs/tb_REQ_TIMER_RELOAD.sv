module tb_REQ_TIMER_RELOAD;

    // Parameters
    localparam BW = 32;
    localparam VW = BW - 1;

    // DUT Signals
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

    // DUT Instance
    ziptimer #(.BW(BW), .RELOADABLE(1)) dut (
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

    // Clock Generation
    initial begin
        i_clk = 0;
        forever #5 i_clk = ~i_clk; // 10 time units clock period
    end

    // Test Procedure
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

        // Test Case 1: Reload on zero
        // Set initial countdown value with auto-reload enabled
        write_wb(32'h80000003); // Set countdown to 3 and enable auto-reload
        i_ce = 1; // Enable counting
        #10;

        // Wait for the timer to reach zero
        wait(o_int); // Wait for interrupt
        #1; // Allow time for internal state update
        if (o_wb_data !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Expected timer value to be 0 before reload.");
        end

        // Check if the timer reloads
        #10; // Wait for one clock cycle
        if (o_wb_data !== 32'h00000003) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Expected timer value to reload to 3.");
        end

        // Wait for the timer to reach zero again
        wait(o_int);
        #1; // Allow time for internal state update
        if (o_wb_data !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Expected timer value to be 0 before reload.");
        end

        // Check if the timer reloads again
        #10; // Wait for one clock cycle
        if (o_wb_data !== 32'h00000003) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Expected timer value to reload to 3.");
        end

        // Test Case 2: No reload without auto
        // Disable auto-reload
        write_wb(32'h00000000); // Set countdown to 0 and disable auto-reload
        i_ce = 1; // Enable counting
        #10;

        // Wait for the timer to reach zero
        wait(o_int);
        #1; // Allow time for internal state update
        if (o_wb_data !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Expected timer value to be 0 before reload.");
        end

        // Check that the timer does not reload
        #10; // Wait for one clock cycle
        if (o_wb_data !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_TIMER_RELOAD] Expected timer value to remain 0 without reload.");
        end

        // End of tests
        $display("PASS: [REQ_TIMER_RELOAD]");
        $finish;
    end

    // Write to Wishbone bus
    task write_wb(input [BW-1:0] data);
        begin
            i_wb_data = data;
            i_wb_cyc = 1;
            i_wb_stb = 1;
            i_wb_we = 1;
            #10; // Wait for a clock cycle
            i_wb_stb = 0;
            i_wb_cyc = 0;
            #10; // Wait for a clock cycle
        end
    endtask

endmodule
