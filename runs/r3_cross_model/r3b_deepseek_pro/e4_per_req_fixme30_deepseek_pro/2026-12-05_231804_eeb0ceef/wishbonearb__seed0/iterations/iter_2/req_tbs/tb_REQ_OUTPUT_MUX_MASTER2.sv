module tb_REQ_OUTPUT_MUX_MASTER2;

    // DUT signals
    logic        clk;
    logic        rst;
    logic [7:0]  addr0_i, addr1_i, addr2_i;
    logic [7:0]  data0_i, data1_i, data2_i;
    logic        stb0_i, stb1_i, stb2_i;
    logic        we0_i,  we1_i,  we2_i;
    logic        req0,   req1,   req2;
    logic        gnt0,   gnt1,   gnt2;
    logic [7:0]  addr_o;
    logic [7:0]  data_o;
    logic        stb_o;
    logic        we_o;

    // DUT instantiation
    wishboneArb dut (
        .clk     (clk),
        .rst     (rst),
        .addr0_i (addr0_i),
        .data0_i (data0_i),
        .stb0_i  (stb0_i),
        .we0_i   (we0_i),
        .req0    (req0),
        .gnt0    (gnt0),
        .addr1_i (addr1_i),
        .data1_i (data1_i),
        .stb1_i  (stb1_i),
        .we1_i   (we1_i),
        .req1    (req1),
        .gnt1    (gnt1),
        .addr2_i (addr2_i),
        .data2_i (data2_i),
        .stb2_i  (stb2_i),
        .we2_i   (we2_i),
        .req2    (req2),
        .gnt2    (gnt2),
        .addr_o  (addr_o),
        .data_o  (data_o),
        .stb_o   (stb_o),
        .we_o    (we_o)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to initialize all master inputs to idle
    task automatic init_masters();
        addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
        addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
        addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
    endtask

    // Task to cycle the arbiter through higher-priority states until it
    // reaches REQ_2, so that master 2 can be granted immediately.
    task automatic advance_to_req2();
        integer cycle_count;
        // The arbiter starts in REQ_0 after reset.  We must let it see
        // req0=0, then req1=0 before it reaches REQ_2.  Each state
        // transition takes one clock cycle.
        // Cycle 1: REQ_0 -> REQ_1 (req0 is already 0)
        @(posedge clk);
        // Cycle 2: REQ_1 -> REQ_2 (req1 is already 0)
        @(posedge clk);
        // Now the arbiter should be in REQ_2
    endtask

    // Task to wait until master 2 is granted (with timeout)
    task automatic wait_for_gnt2();
        integer timeout;
        timeout = 0;
        while (gnt2 !== 1'b1 && timeout < 20) begin
            @(posedge clk);
            timeout = timeout + 1;
        end
        if (gnt2 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] Timeout waiting for gnt2 assertion");
        end
    endtask

    // Task to release master 2 request and wait for gnt2 deassertion
    task automatic release_master2();
        req2 <= 1'b0;
        // Wait for DUT to deassert grant.  The arbiter deasserts gnt2
        // in the cycle after req2 goes low, then transitions to REQ_0.
        @(posedge clk);
        if (gnt2 !== 1'b0) begin
            @(posedge clk);
            if (gnt2 !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] gnt2 did not deassert after req2 deassertion");
            end
        end
    endtask

    // Task to drive master 2 signals, wait for grant, and check outputs
    task automatic drive_master2_and_check(
        input [7:0] addr_val,
        input [7:0] data_val,
        input       stb_val,
        input       we_val
    );
        // Drive master 2 inputs
        addr2_i <= addr_val;
        data2_i <= data_val;
        stb2_i  <= stb_val;
        we2_i   <= we_val;
        req2    <= 1'b1;

        // Wait for the arbiter to grant master 2
        wait_for_gnt2();

        // Now check that master 2's signals are forwarded to the bus outputs
        if (addr_o !== addr_val) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] addr_o expected 0x%h, got 0x%h", addr_val, addr_o);
        end
        if (data_o !== data_val) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] data_o expected 0x%h, got 0x%h", data_val, data_o);
        end
        if (stb_o !== stb_val) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] stb_o expected %b, got %b", stb_val, stb_o);
        end
        if (we_o !== we_val) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] we_o expected %b, got %b", we_val, we_o);
        end
    endtask

    // ============================================================
    // Test scenarios
    // ============================================================
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        init_masters();

        // Apply reset
        apply_reset();

        // Advance the arbiter to REQ_2 so that master 2 can be granted
        // without waiting for higher-priority masters to be skipped.
        advance_to_req2();

        // --------------------------------------------------------
        // Scenario: mux_selects_master2
        // Description: When muxSel selects master 2 (value 2'b10), the arbiter
        // forwards master 2's address, data, strobe, and write-enable signals
        // to the bus outputs.
        // --------------------------------------------------------
        $display("Running: mux_selects_master2");
        drive_master2_and_check(8'hA5, 8'h5A, 1'b1, 1'b0);
        release_master2();

        // --------------------------------------------------------
        // Scenario: mux_selects_master2_with_strobe
        // Description: Verify that strobe signal from master 2 is correctly
        // forwarded when master 2 is selected.
        // --------------------------------------------------------
        $display("Running: mux_selects_master2_with_strobe");
        // Test with strobe high
        drive_master2_and_check(8'h3C, 8'hC3, 1'b1, 1'b0);
        release_master2();
        // Test with strobe low
        drive_master2_and_check(8'h3C, 8'hC3, 1'b0, 1'b0);
        release_master2();

        // --------------------------------------------------------
        // Scenario: mux_selects_master2_write
        // Description: Verify that write-enable signal from master 2 is
        // correctly forwarded when master 2 is selected.
        // --------------------------------------------------------
        $display("Running: mux_selects_master2_write");
        // Test with write enable high
        drive_master2_and_check(8'hFF, 8'hAA, 1'b1, 1'b1);
        release_master2();
        // Test with write enable low
        drive_master2_and_check(8'hFF, 8'hAA, 1'b1, 1'b0);
        release_master2();

        // --------------------------------------------------------
        // Scenario: distinct_master_data
        // Description: Verify that when master 2 is selected, the outputs
        // reflect master 2's data and not data from other masters.
        // --------------------------------------------------------
        $display("Running: distinct_master_data");
        // Drive all masters with distinct values, but only master 2 requests
        addr0_i <= 8'h11; data0_i <= 8'h22; stb0_i <= 1'b1; we0_i <= 1'b1; req0 <= 1'b0;
        addr1_i <= 8'h33; data1_i <= 8'h44; stb1_i <= 1'b1; we1_i <= 1'b1; req1 <= 1'b0;
        addr2_i <= 8'h55; data2_i <= 8'h66; stb2_i <= 1'b1; we2_i <= 1'b1; req2 <= 1'b1;

        // Wait for master 2 grant
        wait_for_gnt2();

        // Check that outputs match master 2, not master 0 or 1
        if (addr_o !== 8'h55) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: addr_o expected 0x55, got 0x%h", addr_o);
        end
        if (data_o !== 8'h66) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: data_o expected 0x66, got 0x%h", data_o);
        end
        if (stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: stb_o expected 1, got %b", stb_o);
        end
        if (we_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER2] distinct_master_data: we_o expected 1, got %b", we_o);
        end

        // Release master 2
        release_master2();

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_MASTER2]");
        $finish;
    end

endmodule
