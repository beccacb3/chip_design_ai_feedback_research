module tb_REQ_WB_ACKNOWLEDGE;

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

        // Release reset
        #10;
        i_rst = 0;

        // Test case 1: Acknowledge cycle with strobe
        test_ack_cycle_strobe();

        // Test case 2: No acknowledge with no strobe
        test_no_ack_no_strobe();

        // End simulation
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        $finish;
    end

    // Task to test acknowledge cycle with strobe
    task test_ack_cycle_strobe();
        // Prepare for write operation
        i_wb_cyc = 1;
        i_wb_stb = 1;
        i_wb_we = 1;
        i_wb_data = 32'hA5A5A5A5; // Example data

        // Wait for one clock cycle
        @(posedge i_clk);
        
        // Wait for another clock cycle to check for acknowledge signal
        @(posedge i_clk);
        
        // Check for acknowledge signal
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not asserted after valid write with strobe.");
        end

        // Wait for another clock cycle to ensure ack is held
        @(posedge i_clk);
        
        // Check that acknowledge is still asserted
        if (!o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not held on the next clock cycle.");
        end

        // End write operation
        i_wb_cyc = 0;
        i_wb_stb = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait for one clock cycle
        @(posedge i_clk);
        
        // Check that acknowledge is deasserted after the operation
        if (o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge not deasserted after write operation.");
        end
    endtask

    // Task to test no acknowledge with no strobe
    task test_no_ack_no_strobe();
        // Prepare for write operation without strobe
        i_wb_cyc = 1;
        i_wb_we = 1;
        i_wb_data = 32'h5A5A5A5A; // Example data

        // Wait for one clock cycle
        @(posedge i_clk);
        
        // Check for acknowledge signal
        if (o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted without strobe.");
        end

        // End write operation
        i_wb_cyc = 0;
        i_wb_we = 0;
        i_wb_data = 0;

        // Wait for one clock cycle
        @(posedge i_clk);
        
        // Check that acknowledge is still deasserted
        if (o_wb_ack) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] Acknowledge asserted after operation without strobe.");
        end
    endtask

endmodule
