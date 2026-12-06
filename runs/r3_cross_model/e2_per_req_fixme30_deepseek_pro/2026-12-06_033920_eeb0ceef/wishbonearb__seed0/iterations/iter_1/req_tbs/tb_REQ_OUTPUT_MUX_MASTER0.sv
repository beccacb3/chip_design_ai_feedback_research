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

    // Clock generation: 10 time units period
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset;
        rst <= 1'b1;
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to initialize all master inputs to idle
    task automatic init_masters;
        addr0_i <= 8'h00;
        data0_i <= 8'h00;
        stb0_i  <= 1'b0;
        we0_i   <= 1'b0;
        req0    <= 1'b0;

        addr1_i <= 8'h00;
        data1_i <= 8'h00;
        stb1_i  <= 1'b0;
        we1_i   <= 1'b0;
        req1    <= 1'b0;

        addr2_i <= 8'h00;
        data2_i <= 8'h00;
        stb2_i  <= 1'b0;
        we2_i   <= 1'b0;
        req2    <= 1'b0;
    endtask

    // Task to drive master 0 signals and request
    task automatic drive_master0(
        input [7:0] addr,
        input [7:0] data,
        input        stb,
        input        we
    );
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= 1'b1;
    endtask

    // Task to release master 0 request
    task automatic release_master0;
        req0    <= 1'b0;
        addr0_i <= 8'h00;
        data0_i <= 8'h00;
        stb0_i  <= 1'b0;
        we0_i   <= 1'b0;
    endtask

    // Task to check outputs against expected values
    task automatic check_outputs(
        input [7:0] exp_addr,
        input [7:0] exp_data,
        input        exp_stb,
        input        exp_we,
        input        exp_gnt0,
        input        exp_gnt1,
        input        exp_gnt2,
        input string scenario
    );
        if (addr_o !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: addr_o mismatch. Expected 0x%02h, got 0x%02h",
                   scenario, exp_addr, addr_o);
        end
        if (data_o !== exp_data) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: data_o mismatch. Expected 0x%02h, got 0x%02h",
                   scenario, exp_data, data_o);
        end
        if (stb_o !== exp_stb) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: stb_o mismatch. Expected %b, got %b",
                   scenario, exp_stb, stb_o);
        end
        if (we_o !== exp_we) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: we_o mismatch. Expected %b, got %b",
                   scenario, exp_we, we_o);
        end
        if (gnt0 !== exp_gnt0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt0 mismatch. Expected %b, got %b",
                   scenario, exp_gnt0, gnt0);
        end
        if (gnt1 !== exp_gnt1) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt1 mismatch. Expected %b, got %b",
                   scenario, exp_gnt1, gnt1);
        end
        if (gnt2 !== exp_gnt2) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt2 mismatch. Expected %b, got %b",
                   scenario, exp_gnt2, gnt2);
        end
    endtask

    // Task to wait for grant and check outputs
    task automatic wait_grant_and_check(
        input [7:0] exp_addr,
        input [7:0] exp_data,
        input        exp_stb,
        input        exp_we,
        input string scenario
    );
        integer timeout;
        logic    granted;
        granted = 1'b0;
        for (timeout = 0; timeout < 20; timeout = timeout + 1) begin
            @(posedge clk);
            if (gnt0 === 1'b1) begin
                granted = 1'b1;
                timeout = 20;  // exit loop
            end
        end
        if (!granted) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: gnt0 not asserted within timeout", scenario);
        end
        // Check outputs one cycle after grant
        @(posedge clk);
        check_outputs(exp_addr, exp_data, exp_stb, exp_we, 1'b1, 1'b0, 1'b0, scenario);
    endtask

    // ============================================================
    // Main test sequence
    // ============================================================
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();

        // Apply reset
        apply_reset();

        // After reset, check that no grants are asserted
        @(posedge clk);
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] After reset, grants not all zero");
        end

        // --------------------------------------------------------
        // Scenario: mux_selects_master0
        // Description: When muxSel selects master 0 (value 2'b00),
        // the arbiter forwards master 0's address, data, strobe,
        // and write-enable signals to the bus outputs.
        // --------------------------------------------------------
        begin
            // Drive master 0 with known values, read operation
            drive_master0(8'hA5, 8'h5A, 1'b1, 1'b0);
            wait_grant_and_check(8'hA5, 8'h5A, 1'b1, 1'b0, "mux_selects_master0");
            release_master0();
            // Wait for grant to deassert
            repeat (5) @(posedge clk);
        end

        // --------------------------------------------------------
        // Scenario: mux_selects_master0_with_strobe
        // Description: Verify that strobe signal is correctly
        // forwarded when master 0 is selected.
        // --------------------------------------------------------
        begin
            // Drive with strobe high
            drive_master0(8'h3C, 8'hC3, 1'b1, 1'b0);
            wait_grant_and_check(8'h3C, 8'hC3, 1'b1, 1'b0, "mux_selects_master0_with_strobe");
            release_master0();
            repeat (5) @(posedge clk);

            // Drive with strobe low
            drive_master0(8'h3C, 8'hC3, 1'b0, 1'b0);
            wait_grant_and_check(8'h3C, 8'hC3, 1'b0, 1'b0, "mux_selects_master0_with_strobe");
            release_master0();
            repeat (5) @(posedge clk);
        end

        // --------------------------------------------------------
        // Scenario: mux_selects_master0_write
        // Description: Verify that write-enable signal is correctly
        // forwarded when master 0 is selected for a write operation.
        // --------------------------------------------------------
        begin
            // Write operation
            drive_master0(8'hFF, 8'hAA, 1'b1, 1'b1);
            wait_grant_and_check(8'hFF, 8'hAA, 1'b1, 1'b1, "mux_selects_master0_write");
            release_master0();
            repeat (5) @(posedge clk);

            // Read operation (we=0) to contrast
            drive_master0(8'hFF, 8'hAA, 1'b1, 1'b0);
            wait_grant_and_check(8'hFF, 8'hAA, 1'b1, 1'b0, "mux_selects_master0_write");
            release_master0();
            repeat (5) @(posedge clk);
        end

        // --------------------------------------------------------
        // Scenario: distinct_master_data
        // Description: Verify that different data/address values
        // from master 0 are correctly forwarded, and that other
        // masters' signals do not interfere.
        // --------------------------------------------------------
        begin
            // Set other masters to different values to ensure no interference
            addr1_i <= 8'h11;
            data1_i <= 8'h22;
            stb1_i  <= 1'b1;
            we1_i   <= 1'b1;
            req1    <= 1'b0;  // Not requesting

            addr2_i <= 8'h33;
            data2_i <= 8'h44;
            stb2_i  <= 1'b1;
            we2_i   <= 1'b1;
            req2    <= 1'b0;  // Not requesting

            // Test with first set of values
            drive_master0(8'hAB, 8'hCD, 1'b1, 1'b0);
            wait_grant_and_check(8'hAB, 8'hCD, 1'b1, 1'b0, "distinct_master_data");
            release_master0();
            repeat (5) @(posedge clk);

            // Test with second set of values
            drive_master0(8'h12, 8'h34, 1'b0, 1'b1);
            wait_grant_and_check(8'h12, 8'h34, 1'b0, 1'b1, "distinct_master_data");
            release_master0();
            repeat (5) @(posedge clk);

            // Test with third set of values
            drive_master0(8'h55, 8'hAA, 1'b1, 1'b1);
            wait_grant_and_check(8'h55, 8'hAA, 1'b1, 1'b1, "distinct_master_data");
            release_master0();
            repeat (5) @(posedge clk);

            // Clean up other masters
            addr1_i <= 8'h00;
            data1_i <= 8'h00;
            stb1_i  <= 1'b0;
            we1_i   <= 1'b0;
            addr2_i <= 8'h00;
            data2_i <= 8'h00;
            stb2_i  <= 1'b0;
            we2_i   <= 1'b0;
        end

        // All checks passed
        $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
        $finish;
    end

endmodule
