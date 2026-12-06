module tb_REQ_OUTPUT_MUX_MASTER0;

    // DUT signals
    logic        clk;
    logic        rst;
    logic [7:0]  addr0_i, addr1_i, addr2_i;
    logic [7:0]  data0_i, data1_i, data2_i;
    logic        stb0_i, stb1_i, stb2_i;
    logic        we0_i, we1_i, we2_i;
    logic        req0, req1, req2;
    logic        gnt0, gnt1, gnt2;
    logic [7:0]  addr_o;
    logic [7:0]  data_o;
    logic        stb_o;
    logic        we_o;

    // DUT instantiation
    wishboneArb u_dut (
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

    // Timeout counter for grant wait loops
    integer grant_timeout;

    // Task to apply reset and initialize all inputs
    task automatic apply_reset();
        rst <= 1'b1;
        addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0; req0 <= 1'b0;
        addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b0;
        addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b0;
        repeat (2) @(posedge clk);
        rst <= 1'b0;
        repeat (2) @(posedge clk);
    endtask

    // Task to check master 0 outputs against expected values
    task automatic check_master0_outputs(
        input [7:0] exp_addr,
        input [7:0] exp_data,
        input       exp_stb,
        input       exp_we,
        input       exp_gnt,
        input string scenario
    );
        // Sample at negedge to allow posedge updates to settle
        @(negedge clk);
        if (gnt0 !== exp_gnt) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt0 expected %b, got %b", scenario, exp_gnt, gnt0);
        end
        if (addr_o !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: addr_o expected 0x%h, got 0x%h", scenario, exp_addr, addr_o);
        end
        if (data_o !== exp_data) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: data_o expected 0x%h, got 0x%h", scenario, exp_data, data_o);
        end
        if (stb_o !== exp_stb) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: stb_o expected %b, got %b", scenario, exp_stb, stb_o);
        end
        if (we_o !== exp_we) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: we_o expected %b, got %b", scenario, exp_we, we_o);
        end
    endtask

    // Task to drive master 0 request and wait for grant with timeout
    task automatic request_master0(
        input [7:0] addr,
        input [7:0] data,
        input       stb,
        input       we
    );
        // Drive inputs on negedge to avoid races with posedge sampling
        @(negedge clk);
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= 1'b1;

        // Wait for grant with timeout (max 100 cycles)
        grant_timeout = 0;
        while (gnt0 !== 1'b1 && grant_timeout < 100) begin
            @(posedge clk);
            grant_timeout = grant_timeout + 1;
        end
        if (grant_timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Timeout waiting for gnt0 assertion");
        end
    endtask

    // Task to release master 0 request
    task automatic release_master0();
        @(negedge clk);
        req0    <= 1'b0;
        addr0_i <= 8'h00;
        data0_i <= 8'h00;
        stb0_i  <= 1'b0;
        we0_i   <= 1'b0;
        // Wait for grant to deassert
        grant_timeout = 0;
        while (gnt0 !== 1'b0 && grant_timeout < 100) begin
            @(posedge clk);
            grant_timeout = grant_timeout + 1;
        end
        if (grant_timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] Timeout waiting for gnt0 deassertion");
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        apply_reset();

        // ------------------------------------------------------------
        // Scenario: mux_selects_master0
        // Description: When muxSel selects master 0 (value 2'b00), the arbiter
        // forwards master 0's address, data, strobe, and write-enable signals
        // to the bus outputs.
        // ------------------------------------------------------------
        begin
            string scenario = "mux_selects_master0";
            request_master0(8'hA5, 8'h5A, 1'b0, 1'b0);
            check_master0_outputs(8'hA5, 8'h5A, 1'b0, 1'b0, 1'b1, scenario);
            release_master0();
        end

        // ------------------------------------------------------------
        // Scenario: mux_selects_master0_with_strobe
        // Description: Verify that when master 0 is selected and asserts
        // strobe, the strobe output is correctly forwarded.
        // ------------------------------------------------------------
        begin
            string scenario = "mux_selects_master0_with_strobe";
            request_master0(8'h3C, 8'hC3, 1'b1, 1'b0);
            check_master0_outputs(8'h3C, 8'hC3, 1'b1, 1'b0, 1'b1, scenario);
            release_master0();
        end

        // ------------------------------------------------------------
        // Scenario: mux_selects_master0_write
        // Description: Verify that when master 0 is selected and asserts
        // write enable, the we_o output is correctly forwarded.
        // ------------------------------------------------------------
        begin
            string scenario = "mux_selects_master0_write";
            request_master0(8'hFF, 8'hAA, 1'b1, 1'b1);
            check_master0_outputs(8'hFF, 8'hAA, 1'b1, 1'b1, 1'b1, scenario);
            release_master0();
        end

        // ------------------------------------------------------------
        // Scenario: distinct_master_data
        // Description: Verify that when master 0 is selected, the outputs
        // reflect master 0's signals and not those of other masters.
        // Drive all masters with different values, but only master 0
        // should be forwarded.
        //
        // NOTE: Apply reset before this scenario to ensure the arbiter
        // state machine is in REQ_0. After the previous scenarios, the
        // arbiter may have advanced to REQ_1 or REQ_2. A reset guarantees
        // that master 0 (highest priority) is checked first when all
        // three requests are asserted simultaneously.
        // ------------------------------------------------------------
        begin
            string scenario = "distinct_master_data";

            // Reset to return state machine to REQ_0
            apply_reset();

            // Drive all masters on negedge to avoid races
            @(negedge clk);
            addr0_i <= 8'h11; data0_i <= 8'h22; stb0_i <= 1'b1; we0_i <= 1'b1; req0 <= 1'b1;
            addr1_i <= 8'h33; data1_i <= 8'h44; stb1_i <= 1'b0; we1_i <= 1'b0; req1 <= 1'b1;
            addr2_i <= 8'h55; data2_i <= 8'h66; stb2_i <= 1'b0; we2_i <= 1'b0; req2 <= 1'b1;

            // Wait for grant to master 0 (highest priority) with timeout
            grant_timeout = 0;
            while (gnt0 !== 1'b1 && grant_timeout < 100) begin
                @(posedge clk);
                grant_timeout = grant_timeout + 1;
            end
            if (grant_timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: Timeout waiting for gnt0", scenario);
            end

            // Check that outputs match master 0 only
            check_master0_outputs(8'h11, 8'h22, 1'b1, 1'b1, 1'b1, scenario);

            // Verify other grants are not asserted
            if (gnt1 !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt1 should be 0 when master 0 is granted, got %b", scenario, gnt1);
            end
            if (gnt2 !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt2 should be 0 when master 0 is granted, got %b", scenario, gnt2);
            end

            // Release all requests
            @(negedge clk);
            req0 <= 1'b0; req1 <= 1'b0; req2 <= 1'b0;
            addr0_i <= 8'h00; data0_i <= 8'h00; stb0_i <= 1'b0; we0_i <= 1'b0;
            addr1_i <= 8'h00; data1_i <= 8'h00; stb1_i <= 1'b0; we1_i <= 1'b0;
            addr2_i <= 8'h00; data2_i <= 8'h00; stb2_i <= 1'b0; we2_i <= 1'b0;
            repeat (2) @(posedge clk);
        end

        // All checks passed
        $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
        $finish;
    end

endmodule
