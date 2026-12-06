module tb_REQ_WB_WRITE_DETECTION;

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

    // Task to perform a Wishbone write
    task automatic wb_write(input logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b1;
        i_wb_data = data;
        @(negedge i_clk);
        // Wait for ack
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to perform a Wishbone read
    task automatic wb_read(output logic [BW-1:0] data);
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) begin
            @(negedge i_clk);
        end
        data = o_wb_data;
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
    endtask

    // Task to check that a write is NOT detected (wb_write deasserted)
    // by verifying that the timer value does NOT change from expected_val
    // when we attempt a non-write bus cycle.
    task automatic check_no_write_effect(
        input logic cyc_val, stb_val, we_val,
        input logic [BW-1:0] data_val,
        input logic [BW-1:0] expected_val
    );
        logic [BW-1:0] readback;
        @(negedge i_clk);
        i_wb_cyc = cyc_val;
        i_wb_stb = stb_val;
        i_wb_we  = we_val;
        i_wb_data = data_val;
        @(negedge i_clk);
        // If ack is asserted, wait for it to deassert
        if (o_wb_ack) begin
            @(negedge i_clk);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        // Read back timer value
        wb_read(readback);
        if (readback !== expected_val) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write detected when it should not be. cyc=%b stb=%b we=%b. Expected=%0d, Got=%0d",
                   cyc_val, stb_val, we_val, expected_val, readback);
        end
    endtask

    // Main test sequence
    initial begin
        logic [BW-1:0] read_data;
        logic [BW-1:0] test_val1 = 32'hDEADBEEF;
        logic [BW-1:0] test_val2 = 32'h12345678;
        logic [BW-1:0] test_val3 = 32'hA5A5A5A5;

        i_clk = 1'b0;
        apply_reset();

        // Verify initial state: timer should be stopped, value 0
        wb_read(read_data);
        if (read_data !== 32'h00000000) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] After reset, timer value not zero. Got %0h", read_data);
        end

        // ------------------------------------------------------------
        // Scenario: wb_write_asserted
        // Verify that a proper Wishbone write (cyc=1, stb=1, we=1) updates the timer value.
        // ------------------------------------------------------------
        wb_write(test_val1);
        wb_read(read_data);
        if (read_data !== test_val1) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Write did not update timer value. Expected %0h, Got %0h",
                   test_val1, read_data);
        end

        // Write another value to confirm subsequent writes work
        wb_write(test_val2);
        wb_read(read_data);
        if (read_data !== test_val2) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Second write did not update timer value. Expected %0h, Got %0h",
                   test_val2, read_data);
        end

        // ------------------------------------------------------------
        // Scenario: wb_write_deasserted
        // Verify that combinations where cyc, stb, or we are not all 1
        // do NOT result in a write (timer value unchanged).
        // ------------------------------------------------------------
        // Set a known value first
        wb_write(test_val3);
        wb_read(read_data);
        if (read_data !== test_val3) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Setup write failed. Expected %0h, Got %0h",
                   test_val3, read_data);
        end

        // Test all non-write combinations: cyc=0, stb=0, we=0
        check_no_write_effect(1'b0, 1'b0, 1'b0, test_val1, test_val3);
        // cyc=0, stb=0, we=1
        check_no_write_effect(1'b0, 1'b0, 1'b1, test_val1, test_val3);
        // cyc=0, stb=1, we=0
        check_no_write_effect(1'b0, 1'b1, 1'b0, test_val1, test_val3);
        // cyc=0, stb=1, we=1
        check_no_write_effect(1'b0, 1'b1, 1'b1, test_val1, test_val3);
        // cyc=1, stb=0, we=0
        check_no_write_effect(1'b1, 1'b0, 1'b0, test_val1, test_val3);
        // cyc=1, stb=0, we=1
        check_no_write_effect(1'b1, 1'b0, 1'b1, test_val1, test_val3);
        // cyc=1, stb=1, we=0 (read cycle, should not write)
        check_no_write_effect(1'b1, 1'b1, 1'b0, test_val1, test_val3);

        // Additional check: a read cycle (cyc=1, stb=1, we=0) should return current value
        // and not modify it. This is implicitly tested above, but we explicitly confirm
        // the read data matches.
        @(negedge i_clk);
        i_wb_cyc = 1'b1;
        i_wb_stb = 1'b1;
        i_wb_we  = 1'b0;
        @(negedge i_clk);
        while (!o_wb_ack) @(negedge i_clk);
        if (o_wb_data !== test_val3) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read returned wrong data. Expected %0h, Got %0h",
                   test_val3, o_wb_data);
        end
        i_wb_cyc = 1'b0;
        i_wb_stb = 1'b0;
        @(negedge i_clk);
        // Verify value unchanged
        wb_read(read_data);
        if (read_data !== test_val3) begin
            $fatal(1, "FAIL: [REQ_WB_WRITE_DETECTION] Read cycle modified timer value. Expected %0h, Got %0h",
                   test_val3, read_data);
        end

        $display("PASS: [REQ_WB_WRITE_DETECTION]");
        $finish;
    end

endmodule
