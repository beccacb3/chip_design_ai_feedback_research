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
        .VW(VW),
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

    // Clock generation: 10ns period
    always #5 i_clk = ~i_clk;

    // Task to apply reset
    task automatic apply_reset();
        i_rst = 1'b1;
        i_ce = 1'b0;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we = 1'b0;
        i_wb_data = '0;
        repeat(3) @(posedge i_clk);
        i_rst = 1'b0;
        repeat(1) @(posedge i_clk);
    endtask

    // Task to perform a Wishbone write cycle
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;
    endtask

    // Task to perform a Wishbone read cycle
    task automatic wb_read();
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
    endtask

    // Task to check ack is asserted on the cycle after valid strobe
    task automatic check_ack_after_strobe();
        logic ack_detected;
        ack_detected = 1'b0;

        // Wait for the posedge where ack should appear
        @(posedge i_clk);
        if (o_wb_ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack not asserted on clock cycle following valid bus cycle with strobe.");
        end else begin
            ack_detected = 1'b1;
        end

        // Ensure ack deasserts after one cycle
        @(posedge i_clk);
        if (o_wb_ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] ack_cycle_strobe: o_wb_ack remained asserted for more than one cycle.");
        end
    endtask

    // Task to check no ack when no strobe
    task automatic check_no_ack_without_strobe();
        // Drive bus idle (no strobe)
        @(negedge i_clk);
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        i_wb_data = '0;

        // Sample ack over several cycles
        repeat(5) begin
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when no valid bus cycle with strobe was present.");
            end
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
        $display("Running test: ack_cycle_strobe (write)");
        wb_write(32'hDEADBEEF);
        check_ack_after_strobe();

        // Test 2: ack_cycle_strobe - Read operation
        $display("Running test: ack_cycle_strobe (read)");
        wb_read();
        check_ack_after_strobe();

        // Test 3: no_ack_no_strobe - Idle bus
        $display("Running test: no_ack_no_strobe");
        check_no_ack_without_strobe();

        // Test 4: no_ack_no_strobe - cyc asserted but no stb
        $display("Running test: no_ack_no_strobe (cyc without stb)");
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        repeat(3) begin
            @(posedge i_clk);
            if (o_wb_ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_WB_ACKNOWLEDGE] no_ack_no_strobe: o_wb_ack asserted when cyc is high but stb is low.");
            end
        end
        @(negedge i_clk);
        i_wb_cyc = 1'b0;

        // Test 5: ack_cycle_strobe - Back-to-back cycles
        $display("Running test: ack_cycle_strobe (back-to-back)");
        // First cycle
        wb_write(32'hAAAAAAAA);
        check_ack_after_strobe();
        // Second cycle immediately after
        wb_read();
        check_ack_after_strobe();

        // All tests passed
        $display("PASS: [REQ_WB_ACKNOWLEDGE]");
        $finish;
    end

endmodule
