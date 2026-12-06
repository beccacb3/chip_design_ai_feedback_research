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

    // Testbench-local variables
    string       scenario;
    integer      timeout_counter;
    localparam   TIMEOUT_LIMIT = 1000;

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

    // Task to drive master 0 signals and wait for grant
    // Drives on negedge to avoid races with DUT sampling on posedge
    task automatic drive_master0_and_wait_grant(
        input [7:0] addr,
        input [7:0] data,
        input       stb,
        input       we
    );
        @(negedge clk);
        addr0_i <= addr;
        data0_i <= data;
        stb0_i  <= stb;
        we0_i   <= we;
        req0    <= 1'b1;

        // Wait until gnt0 is asserted with timeout
        timeout_counter = 0;
        @(posedge clk);
        while (!gnt0) begin
            timeout_counter = timeout_counter + 1;
            if (timeout_counter > TIMEOUT_LIMIT) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: Timeout waiting for gnt0 assertion", scenario);
            end
            @(posedge clk);
        end
    endtask

    // Task to release master 0 request and wait for grant deassertion
    task automatic release_master0;
        @(negedge clk);
        req0    <= 1'b0;
        addr0_i <= 8'h00;
        data0_i <= 8'h00;
        stb0_i  <= 1'b0;
        we0_i   <= 1'b0;

        // Wait for gnt0 to deassert with timeout
        timeout_counter = 0;
        @(posedge clk);
        while (gnt0) begin
            timeout_counter = timeout_counter + 1;
            if (timeout_counter > TIMEOUT_LIMIT) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: Timeout waiting for gnt0 deassertion", scenario);
            end
            @(posedge clk);
        end
    endtask

    // Task to check outputs against expected values
    task automatic check_outputs(
        input [7:0] exp_addr,
        input [7:0] exp_data,
        input       exp_stb,
        input       exp_we,
        input       exp_gnt0,
        input       exp_gnt1,
        input       exp_gnt2
    );
        if (addr_o !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: addr_o mismatch. Expected %h, got %h",
                   scenario, exp_addr, addr_o);
        end
        if (data_o !== exp_data) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: data_o mismatch. Expected %h, got %h",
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

    // Main test sequence
    initial begin
        // Initialize
        clk = 1'b0;
        init_masters();

        // Apply reset
        apply_reset();

        // Verify reset state: all grants deasserted per specification
        if (gnt0 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] After reset, gnt0 expected 0, got %b", gnt0);
        end
        if (gnt1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] After reset, gnt1 expected 0, got %b", gnt1);
        end
        if (gnt2 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] After reset, gnt2 expected 0, got %b", gnt2);
        end

        // Wait an extra cycle to ensure state machine is in REQ_0 and stable
        @(posedge clk);

        // ------------------------------------------------------------
        // Scenario: mux_selects_master0
        // Description: When muxSel selects master 0 (value 2'b00), the arbiter
        // forwards master 0's address, data, strobe, and write-enable signals
        // to the bus outputs.
        // ------------------------------------------------------------
        scenario = "mux_selects_master0";
        // Drive master 0 with known values, read transaction (we=0)
        drive_master0_and_wait_grant(8'hAA, 8'h55, 1'b1, 1'b0);

        // Check outputs: should reflect master 0 inputs
        check_outputs(8'hAA, 8'h55, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0);

        // Release master 0
        release_master0();

        // ------------------------------------------------------------
        // Scenario: mux_selects_master0_with_strobe
        // Description: Verify that when master 0 is selected, the strobe
        // signal is correctly forwarded to stb_o.
        // ------------------------------------------------------------
        scenario = "mux_selects_master0_with_strobe";
        // Drive master 0 with strobe high
        drive_master0_and_wait_grant(8'h12, 8'h34, 1'b1, 1'b0);

        // Check strobe is forwarded
        check_outputs(8'h12, 8'h34, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0);

        // Release master 0
        release_master0();

        // Now drive master 0 with strobe low
        drive_master0_and_wait_grant(8'h56, 8'h78, 1'b0, 1'b0);

        // Check strobe is low
        check_outputs(8'h56, 8'h78, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0);

        // Release master 0
        release_master0();

        // ------------------------------------------------------------
        // Scenario: mux_selects_master0_write
        // Description: Verify that when master 0 is selected and we0_i is
        // asserted, the write-enable signal is correctly forwarded to we_o.
        // ------------------------------------------------------------
        scenario = "mux_selects_master0_write";
        // Drive master 0 with write enable high
        drive_master0_and_wait_grant(8'h9A, 8'hBC, 1'b1, 1'b1);

        // Check write enable is forwarded
        check_outputs(8'h9A, 8'hBC, 1'b1, 1'b1, 1'b1, 1'b0, 1'b0);

        // Release master 0
        release_master0();

        // Drive master 0 with write enable low
        drive_master0_and_wait_grant(8'hDE, 8'hF0, 1'b1, 1'b0);

        // Check write enable is low
        check_outputs(8'hDE, 8'hF0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0);

        // Release master 0
        release_master0();

        // ------------------------------------------------------------
        // Scenario: distinct_master_data
        // Description: Verify that when master 0 is selected, the outputs
        // reflect master 0's data and not data from other masters.
        // Set all masters to different values, then grant master 0.
        // ------------------------------------------------------------
        scenario = "distinct_master_data";
        // Set all masters to distinct values on negedge
        @(negedge clk);
        addr0_i <= 8'h01; data0_i <= 8'h11; stb0_i <= 1'b1; we0_i <= 1'b0;
        addr1_i <= 8'h02; data1_i <= 8'h22; stb1_i <= 1'b1; we1_i <= 1'b1;
        addr2_i <= 8'h03; data2_i <= 8'h33; stb2_i <= 1'b0; we2_i <= 1'b0;

        // Request only master 0
        req0 <= 1'b1;
        req1 <= 1'b0;
        req2 <= 1'b0;

        // Wait for grant with timeout
        timeout_counter = 0;
        @(posedge clk);
        while (!gnt0) begin
            timeout_counter = timeout_counter + 1;
            if (timeout_counter > TIMEOUT_LIMIT) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: Timeout waiting for gnt0 assertion", scenario);
            end
            @(posedge clk);
        end

        // Check outputs match master 0 only
        check_outputs(8'h01, 8'h11, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0);

        // Release master 0
        release_master0();

        // Now request master 0 while other masters also request
        // Master 0 has highest priority, so it should be granted
        @(negedge clk);
        req0 <= 1'b1;
        req1 <= 1'b1;
        req2 <= 1'b1;

        // Keep distinct values
        addr0_i <= 8'h0A; data0_i <= 8'hA0; stb0_i <= 1'b0; we0_i <= 1'b1;
        addr1_i <= 8'h0B; data1_i <= 8'hB0; stb1_i <= 1'b1; we1_i <= 1'b0;
        addr2_i <= 8'h0C; data2_i <= 8'hC0; stb2_i <= 1'b1; we2_i <= 1'b1;

        // Wait for grant (should be gnt0 due to priority) with timeout
        timeout_counter = 0;
        @(posedge clk);
        while (!gnt0) begin
            timeout_counter = timeout_counter + 1;
            if (timeout_counter > TIMEOUT_LIMIT) begin
                $fatal(1, "FAIL: [REQ_OUTPUT_MUX_MASTER0] %s: Timeout waiting for gnt0 assertion with competing requests", scenario);
            end
            @(posedge clk);
        end

        // Check outputs match master 0 only, not other masters
        check_outputs(8'h0A, 8'hA0, 1'b0, 1'b1, 1'b1, 1'b0, 1'b0);

        // Release all
        release_master0();
        @(negedge clk);
        req1 <= 1'b0;
        req2 <= 1'b0;
        @(posedge clk);

        // All tests passed
        $display("PASS: [REQ_OUTPUT_MUX_MASTER0]");
        $finish;
    end

endmodule
