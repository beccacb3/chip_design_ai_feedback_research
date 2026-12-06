module tb_REQ_OUTPUT_MUX_MASTER1;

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
        .clk    (clk),
        .rst    (rst),
        .addr0_i(addr0_i),
        .data0_i(data0_i),
        .stb0_i (stb0_i),
        .we0_i  (we0_i),
        .req0   (req0),
        .gnt0   (gnt0),
        .addr1_i(addr1_i),
        .data1_i(data1_i),
        .stb1_i (stb1_i),
        .we1_i  (we1_i),
        .req1   (req1),
        .gnt1   (gnt1),
        .addr2_i(addr2_i),
        .data2_i(data2_i),
        .stb2_i (stb2_i),
        .we2_i  (we2_i),
        .req2   (req2),
        .gnt2   (gnt2),
        .addr_o (addr_o),
        .data_o (data_o),
        .stb_o  (stb_o),
        .we_o   (we_o)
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

    // Task to drive master 1 signals and wait for grant
    task automatic drive_master1_and_wait_grant(
        input [7:0] addr,
        input [7:0] data,
        input       stb,
        input       we
    );
        addr1_i <= addr;
        data1_i <= data;
        stb1_i  <= stb;
        we1_i   <= we;
        req1    <= 1'b1;
        // Wait for gnt1 to be asserted
        @(posedge clk);
        while (!gnt1) begin
            @(posedge clk);
        end
    endtask

    // Task to release master 1 request
    task automatic release_master1();
        req1    <= 1'b0;
        addr1_i <= 8'h00;
        data1_i <= 8'h00;
        stb1_i  <= 1'b0;
        we1_i   <= 1'b0;
        @(posedge clk);
    endtask

    // Task to check outputs against expected master 1 values
    task automatic check_outputs(
        input [7:0] exp_addr,
        input [7:0] exp_data,
        input       exp_stb,
        input       exp_we,
        input string scenario
    );
        if (addr_o !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] %s: addr_o mismatch. Expected %h, got %h",
                   scenario, exp_addr, addr_o);
        end
        if (data_o !== exp_data) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] %s: data_o mismatch. Expected %h, got %h",
                   scenario, exp_data, data_o);
        end
        if (stb_o !== exp_stb) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] %s: stb_o mismatch. Expected %b, got %b",
                   scenario, exp_stb, stb_o);
        end
        if (we_o !== exp_we) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] %s: we_o mismatch. Expected %b, got %b",
                   scenario, exp_we, we_o);
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        rst = 1'b0;
        init_masters();

        // Apply reset
        apply_reset();

        // Verify reset state: no grants asserted
        if (gnt0 !== 1'b0 || gnt1 !== 1'b0 || gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] After reset, grant signals not all zero.");
        end

        // ------------------------------------------------------------
        // Scenario: mux_selects_master1
        // Description: When muxSel selects master 1 (value 2'b01), the arbiter
        // forwards master 1's address, data, strobe, and write-enable signals
        // to the bus outputs.
        // ------------------------------------------------------------
        begin
            // Ensure no other master is requesting
            req0 <= 1'b0;
            req2 <= 1'b0;

            // Drive master 1 with specific values
            drive_master1_and_wait_grant(8'hA5, 8'h5A, 1'b1, 1'b0);

            // Check that gnt1 is asserted and others are not
            if (gnt1 !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] mux_selects_master1: gnt1 not asserted.");
            end
            if (gnt0 !== 1'b0 || gnt2 !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER1] mux_selects_master1: other grant signals asserted.");
            end

            // Check outputs match master 1 inputs
            check_outputs(8'hA5, 8'h5A, 1'b1, 1'b0, "mux_selects_master1");

            // Release master 1
            release_master1();
        end

        // ------------------------------------------------------------
        // Scenario: mux_selects_master1_with_strobe
        // Description: Verify that when master 1 is selected, the strobe
        // signal is correctly forwarded to stb_o.
        // ------------------------------------------------------------
        begin
            req0 <= 1'b0;
            req2 <= 1'b0;

            // Test with strobe high
            drive_master1_and_wait_grant(8'h3C, 8'hC3, 1'b1, 1'b0);
            check_outputs(8'h3C, 8'hC3, 1'b1, 1'b0, "mux_selects_master1_with_strobe_high");
            release_master1();

            // Test with strobe low
            drive_master1_and_wait_grant(8'h55, 8'hAA, 1'b0, 1'b0);
            check_outputs(8'h55, 8'hAA, 1'b0, 1'b0, "mux_selects_master1_with_strobe_low");
            release_master1();
        end

        // ------------------------------------------------------------
        // Scenario: mux_selects_master1_write
        // Description: Verify that when master 1 is selected, the write-enable
        // signal is correctly forwarded to we_o.
        // ------------------------------------------------------------
        begin
            req0 <= 1'b0;
            req2 <= 1'b0;

            // Test with write enable high
            drive_master1_and_wait_grant(8'h11, 8'h22, 1'b1, 1'b1);
            check_outputs(8'h11, 8'h22, 1'b1, 1'b1, "mux_selects_master1_write_high");
            release_master1();

            // Test with write enable low
            drive_master1_and_wait_grant(8'h33, 8'h44, 1'b1, 1'b0);
            check_outputs(8'h33, 8'h44, 1'b1, 1'b0, "mux_selects_master1_write_low");
            release_master1();
        end

        // ------------------------------------------------------------
        // Scenario: distinct_master_data
        // Description: Verify that when master 1 is selected, the outputs
        // reflect master 1's data and not data from other masters.
        // ------------------------------------------------------------
        begin
            // Set all masters to different values
            addr0_i <= 8'h01; data0_i <= 8'h02; stb0_i <= 1'b1; we0_i <= 1'b1;
            addr1_i <= 8'h10; data1_i <= 8'h20; stb1_i <= 1'b0; we1_i <= 1'b0;
            addr2_i <= 8'h30; data2_i <= 8'h40; stb2_i <= 1'b1; we2_i <= 1'b1;

            // Only master 1 requests
            req0 <= 1'b0;
            req1 <= 1'b1;
            req2 <= 1'b0;

            // Wait for grant
            @(posedge clk);
            while (!gnt1) begin
                @(posedge clk);
            end

            // Check that outputs match master 1, not master 0 or 2
            check_outputs(8'h10, 8'h20, 1'b0, 1'b0, "distinct_master_data");

            // Release master 1
            release_master1();
            init_masters();
        end

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_MASTER1]");
        $finish;
    end

endmodule
