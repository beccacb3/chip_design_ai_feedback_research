module tb_REQ_WB_ACKNOWLEDGE;

    // DUT parameters
    localparam BW = 32;
    localparam VW = BW - 1;
    localparam RELOADABLE = 1;

    // Testbench signals
    logic i_clk;
    logic i_rst;
    logic i_ce;
    logic i_wb_cyc;
    logic i_wb_stb;
    logic i_wb_we;
    logic [BW-1:0] i_wb_data;
    logic o_wb_ack;
    logic o_wb_stall;
    logic [BW-1:0] o_wb_data;
    logic o_int;

    // DUT instantiation
    ziptimer #(
        .BW(BW),
        .RELOADABLE(RELOADABLE)
    ) dut (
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
    always #5 i_clk = ~i_clk;

    // Task to apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;
        @(posedge i_clk);
        @(negedge i_clk);
        i_rst = 1'b0;
        @(posedge i_clk);
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone write cycle and check ack
    task automatic wb_write_and_check(input logic [BW-1:0] data);
        // Drive bus signals at negedge to avoid races
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        // Wait for posedge where DUT samples the valid cycle
        @(posedge i_clk);
        // Deassert strobe and we after posedge, keep cyc for now
        @(negedge i_clk);
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
        // On the next posedge, ack should be asserted
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not asserted on cycle following valid bus cycle with strobe (write)");
        end
        // Deassert cyc after ack is sampled
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        // Next posedge: ack should deassert
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not deasserted after bus cycle ends (write)");
        end
    endtask

    // Task to perform a Wishbone read cycle and check ack
    task automatic wb_read_and_check();
        // Drive bus signals at negedge to avoid races
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        // Wait for posedge where DUT samples the valid cycle
        @(posedge i_clk);
        // Deassert strobe after posedge, keep cyc for now
        @(negedge i_clk);
        i_wb_stb = 1'b0;
        // On the next posedge, ack should be asserted
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not asserted on cycle following valid bus cycle with strobe (read)");
        end
        // Deassert cyc after ack is sampled
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        // Next posedge: ack should deassert
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not deasserted after bus cycle ends (read)");
        end
    endtask

    // Task to check no ack when no strobe
    task automatic check_no_ack_without_strobe();
        logic [1:0] test_case;
        // Test case 0: completely idle bus
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when bus is completely idle");
        end
        // Test case 1: cyc asserted but stb low
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when cyc is high but stb is low");
        end
        // Clean up
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted after cyc deassertion with no prior strobe");
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        i_clk = 1'b0;
        i_rst = 1'b0;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;

        // Apply reset
        apply_reset();

        // Test 1: ack_cycle_strobe - Write operation
        $display("Test: ack_cycle_strobe for write");
        wb_write_and_check(32'h0000_0001);

        // Test 2: ack_cycle_strobe - Read operation
        $display("Test: ack_cycle_strobe for read");
        wb_read_and_check();

        // Test 3: no_ack_no_strobe - Idle bus and cyc without stb
        $display("Test: no_ack_no_strobe");
        check_no_ack_without_strobe();

        // Test 4: ack_cycle_strobe - Back-to-back operations
        $display("Test: ack_cycle_strobe back-to-back");
        wb_write_and_check(32'h0000_0002);
        wb_write_and_check(32'h0000_0003);

        // Test 5: no_ack_no_strobe - After reset
        $display("Test: no_ack_no_strobe after reset");
        apply_reset();
        @(posedge i_clk);
        #1;
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted after reset without bus activity");
        end

        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        $finish;
    end

endmodule
