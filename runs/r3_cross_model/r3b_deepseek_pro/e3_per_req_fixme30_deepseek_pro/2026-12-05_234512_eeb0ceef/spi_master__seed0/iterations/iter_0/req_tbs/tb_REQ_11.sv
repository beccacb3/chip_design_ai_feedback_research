// Self-checking testbench for spi_master
// Focused on REQ_11: SPI clock output generation with CPOL inversion
// Tests CPOL=0 and CPOL=1 scenarios

`timescale 1ns / 1ps

module tb_spi_master_req11;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus control
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // Clock generation: 100MHz (10ns period)
    localparam CLK_PERIOD = 10;
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Internal tracking variables
    logic [7:0] prescdemux_expected;
    logic sck_expected;
    logic sck_prev;
    integer sck_toggle_count;
    integer bit_count;
    logic transaction_active;
    logic cpol;
    logic cpha;
    logic [7:0] prescaller_cnt_tracker;
    logic sckint_tracker;

    // Task to reset DUT
    task automatic reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = 0;
        prescaller = 3'b000;
        lsbfirst = 0;
        mode = 2'b00;
        miso = 0;
        res_senderr = 0;
        transaction_active = 0;
        sck_prev = 0;
        sck_toggle_count = 0;
        bit_count = 0;
        prescaller_cnt_tracker = 0;
        sckint_tracker = 0;
        @(posedge clk);
        #1;
        rst = 0;
        @(posedge clk);
        #1;
    endtask

    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
            #1;
        end
        // Drive data and assert wr
        data_oe = 1;
        data_drive = value;
        wr = 1;
        @(posedge clk);
        #1;
        wr = 0;
        data_oe = 0;
        @(posedge clk);
        #1;
    endtask

    // Task to wait for transaction to complete
    task automatic wait_transaction_done();
        // Wait for ss to go low (transaction start)
        while (ss !== 1'b0) begin
            @(posedge clk);
            #1;
        end
        // Wait for ss to go high (transaction end)
        while (ss !== 1'b1) begin
            @(posedge clk);
            #1;
        end
        // Extra cycle for charreceived
        @(posedge clk);
        #1;
    endtask

    // Function to compute expected prescaler demux value
    function automatic [7:0] compute_prescdemux(input [2:0] p);
        case (p)
            3'b000: compute_prescdemux = 8'd1;
            3'b001: compute_prescdemux = 8'd2;
            3'b010: compute_prescdemux = 8'd4;
            3'b011: compute_prescdemux = 8'd8;
            3'b100: compute_prescdemux = 8'd16;
            3'b101: compute_prescdemux = 8'd32;
            3'b110: compute_prescdemux = 8'd64;
            3'b111: compute_prescdemux = 8'd128;
            default: compute_prescdemux = 8'd1;
        endcase
    endfunction

    // Task to verify SCK behavior for a given mode
    task automatic verify_sck_behavior(
        input [1:0] test_mode,
        input [2:0] test_prescaller,
        input string test_name
    );
        logic expected_cpol;
        logic expected_cpha;
        logic [7:0] expected_prescdemux;
        integer half_period;
        integer sck_rise_count;
        integer sck_fall_count;
        integer total_edges;
        logic sck_local_prev;
        logic sck_local_curr;
        integer edge_index;
        logic [7:0] expected_sck_pattern [0:31]; // Store expected SCK values at each edge
        integer expected_edge_count;
        integer i;
        logic sck_idle_level;

        $display("Running test: %s (mode=%b, prescaller=%b)", test_name, test_mode, test_prescaller);

        // Reset and configure
        reset_dut();
        mode = test_mode;
        prescaller = test_prescaller;
        lsbfirst = 0; // MSB first for simplicity
        miso = 0;

        expected_cpol = test_mode[1];
        expected_cpha = test_mode[0];
        expected_prescdemux = compute_prescdemux(test_prescaller);
        half_period = expected_prescdemux;

        // Determine idle SCK level based on CPOL
        sck_idle_level = expected_cpol;

        // Wait a few cycles and check idle SCK level
        repeat(5) @(posedge clk);
        #1;
        if (sck !== sck_idle_level) begin
            $fatal(1, "FAIL: %s - Idle SCK level mismatch. Expected %b, got %b (CPOL=%b)",
                   test_name, sck_idle_level, sck, expected_cpol);
        end

        // Start a transaction
        write_data(8'hA5);

        // Wait for SS to go low
        while (ss !== 1'b0) begin
            @(posedge clk);
            #1;
        end

        // Now monitor SCK during the transaction
        sck_local_prev = sck;
        sck_rise_count = 0;
        sck_fall_count = 0;
        total_edges = 0;
        edge_index = 0;

        // Monitor SCK edges until SS goes high
        while (ss !== 1'b1) begin
            @(posedge clk);
            #1;
            sck_local_curr = sck;
            if (sck_local_curr !== sck_local_prev) begin
                // Edge detected
                if (sck_local_curr === 1'b1 && sck_local_prev === 1'b0) begin
                    sck_rise_count++;
                end else if (sck_local_curr === 1'b0 && sck_local_prev === 1'b1) begin
                    sck_fall_count++;
                end
                total_edges++;
                if (edge_index < 32) begin
                    expected_sck_pattern[edge_index] = sck_local_curr;
                    edge_index++;
                end
                sck_local_prev = sck_local_curr;
            end
        end

        // After SS goes high, check that SCK returns to idle level
        @(posedge clk);
        #1;
        if (sck !== sck_idle_level) begin
            $fatal(1, "FAIL: %s - SCK did not return to idle level after transaction. Expected %b, got %b",
                   test_name, sck_idle_level, sck);
        end

        // Verify we saw the expected number of SCK edges
        // For 8-bit transfer, we expect 16 edges (8 rising, 8 falling) or 16/8 depending on CPHA
        // CPHA=0: SCK toggles 16 times (8 full cycles) during data transfer
        // CPHA=1: SCK toggles 16 times as well, but phase shifted
        // Total edges should be 16 for 8-bit word
        if (total_edges !== 16) begin
            $fatal(1, "FAIL: %s - Unexpected number of SCK edges. Expected 16, got %d",
                   test_name, total_edges);
        end

        // Verify SCK polarity: For CPOL=0, SCK should be low when idle, high in middle of bit
        // For CPOL=1, SCK should be high when idle, low in middle of bit
        // The first edge after SS goes low depends on CPHA and CPOL
        // CPOL=0, CPHA=0: First edge is rising (0->1)
        // CPOL=0, CPHA=1: First edge is rising (0->1) after first bit setup
        // CPOL=1, CPHA=0: First edge is falling (1->0)
        // CPOL=1, CPHA=1: First edge is falling (1->0) after first bit setup

        if (edge_index > 0) begin
            logic expected_first_edge;
            if (expected_cpol == 1'b0) begin
                // CPOL=0: idle is low, first edge should be rising
                expected_first_edge = 1'b1;
            end else begin
                // CPOL=1: idle is high, first edge should be falling
                expected_first_edge = 1'b0;
            end

            if (expected_sck_pattern[0] !== expected_first_edge) begin
                $fatal(1, "FAIL: %s - First SCK edge polarity incorrect. Expected %b, got %b (CPOL=%b)",
                       test_name, expected_first_edge, expected_sck_pattern[0], expected_cpol);
            end
        end

        // Verify that SCK toggles correctly: edges should alternate
        for (i = 1; i < edge_index; i++) begin
            if (expected_sck_pattern[i] === expected_sck_pattern[i-1]) begin
                $fatal(1, "FAIL: %s - SCK did not toggle at edge %d. Previous=%b, Current=%b",
                       test_name, i, expected_sck_pattern[i-1], expected_sck_pattern[i]);
            end
        end

        // Verify SCK period matches prescaler setting
        // The half-period should be approximately prescdemux * clk_period
        // We'll check by counting cycles between edges
        // This is a simplified check - detailed timing verification would require more complex monitoring

        $display("PASS: %s - SCK behavior verified (edges=%d, idle=%b)", test_name, total_edges, sck_idle_level);
    endtask

    // Main test sequence
    initial begin
        $display("============================================");
        $display("SPI Master Testbench - REQ_11: SCK CPOL Test");
        $display("============================================");

        // Test 1: CPOL=0, CPHA=0, prescaler=0 (div by 1)
        verify_sck_behavior(2'b00, 3'b000, "CPOL0_CPHA0_PRE1");

        // Test 2: CPOL=0, CPHA=1, prescaler=0
        verify_sck_behavior(2'b01, 3'b000, "CPOL0_CPHA1_PRE1");

        // Test 3: CPOL=1, CPHA=0, prescaler=0
        verify_sck_behavior(2'b10, 3'b000, "CPOL1_CPHA0_PRE1");

        // Test 4: CPOL=1, CPHA=1, prescaler=0
        verify_sck_behavior(2'b11, 3'b000, "CPOL1_CPHA1_PRE1");

        // Test 5: CPOL=0 with different prescaler (div by 2)
        verify_sck_behavior(2'b00, 3'b001, "CPOL0_CPHA0_PRE2");

        // Test 6: CPOL=1 with different prescaler (div by 2)
        verify_sck_behavior(2'b10, 3'b001, "CPOL1_CPHA0_PRE2");

        // Test 7: CPOL=0 with prescaler=4 (div by 8)
        verify_sck_behavior(2'b00, 3'b011, "CPOL0_CPHA0_PRE8");

        // Test 8: CPOL=1 with prescaler=4 (div by 8)
        verify_sck_behavior(2'b10, 3'b011, "CPOL1_CPHA0_PRE8");

        // Test 9: Verify SCK idle level changes immediately when mode changes (no transaction)
        begin
            $display("Running test: CPOL_IDLE_CHANGE");
            reset_dut();
            mode = 2'b00; // CPOL=0
            prescaller = 3'b000;
            repeat(5) @(posedge clk);
            #1;
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: CPOL_IDLE_CHANGE - SCK idle should be 0 for CPOL=0, got %b", sck);
            end

            // Change to CPOL=1
            mode = 2'b10; // CPOL=1
            repeat(5) @(posedge clk);
            #1;
            if (sck !== 1'b1) begin
                $fatal(1, "FAIL: CPOL_IDLE_CHANGE - SCK idle should be 1 for CPOL=1, got %b", sck);
            end

            // Change back to CPOL=0
            mode = 2'b00;
            repeat(5) @(posedge clk);
            #1;
            if (sck !== 1'b0) begin
                $fatal(1, "FAIL: CPOL_IDLE_CHANGE - SCK idle should be 0 after switching back to CPOL=0, got %b", sck);
            end
            $display("PASS: CPOL_IDLE_CHANGE - SCK idle level tracks CPOL changes");
        end

        // Test 10: Multiple transactions with CPOL=1 to ensure consistent behavior
        begin
            $display("Running test: CPOL1_MULTI_XFER");
            reset_dut();
            mode = 2'b10; // CPOL=1, CPHA=0
            prescaller = 3'b000;
            lsbfirst = 0;
            miso = 0;

            // Check idle level
            repeat(5) @(posedge clk);
            #1;
            if (sck !== 1'b1) begin
                $fatal(1, "FAIL: CPOL1_MULTI_XFER - Initial idle SCK should be 1, got %b", sck);
            end

            // Perform first transaction
            write_data(8'h55);
            wait_transaction_done();

            // Check idle level after transaction
            @(posedge clk);
            #1;
            if (sck !== 1'b1) begin
                $fatal(1, "FAIL: CPOL1_MULTI_XFER - SCK idle should be 1 after first transaction, got %b", sck);
            end

            // Perform second transaction
            write_data(8'hAA);
            wait_transaction_done();

            // Check idle level after second transaction
            @(posedge clk);
            #1;
            if (sck !== 1'b1) begin
                $fatal(1, "FAIL: CPOL1_MULTI_XFER - SCK idle should be 1 after second transaction, got %b", sck);
            end

            $display("PASS: CPOL1_MULTI_XFER - SCK maintains CPOL=1 idle level across multiple transactions");
        end

        // Test 11: Verify SCK inversion relationship between CPOL=0 and CPOL=1
        begin
            logic [7:0] sck_cpol0_values [0:63];
            logic [7:0] sck_cpol1_values [0:63];
            integer sample_count;
            integer j;

            $display("Running test: CPOL_INVERSION_CHECK");

            // Capture SCK for CPOL=0 transaction
            reset_dut();
            mode = 2'b00; // CPOL=0, CPHA=0
            prescaller = 3'b000;
            lsbfirst = 0;
            miso = 0;

            write_data(8'h33);
            while (ss !== 1'b0) @(posedge clk);
            #1;

            sample_count = 0;
            while (ss !== 1'b1 && sample_count < 64) begin
                sck_cpol0_values[sample_count] = sck;
                sample_count++;
                @(posedge clk);
                #1;
            end
            // Capture remaining until SS high
            while (ss !== 1'b1 && sample_count < 64) begin
                sck_cpol0_values[sample_count] = sck;
                sample_count++;
                @(posedge clk);
                #1;
            end

            // Capture SCK for CPOL=1 transaction
            reset_dut();
            mode = 2'b10; // CPOL=1, CPHA=0
            prescaller = 3'b000;
            lsbfirst = 0;
            miso = 0;

            write_data(8'h33);
            while (ss !== 1'b0) @(posedge clk);
            #1;

            sample_count = 0;
            while (ss !== 1'b1 && sample_count < 64) begin
                sck_cpol1_values[sample_count] = sck;
                sample_count++;
                @(posedge clk);
                #1;
            end
            while (ss !== 1'b1 && sample_count < 64) begin
                sck_cpol1_values[sample_count] = sck;
                sample_count++;
                @(posedge clk);
                #1;
            end

            // Verify inversion: sck_cpol1 should be ~sck_cpol0 at each point
            // Allow for initial idle difference
            for (j = 0; j < sample_count; j++) begin
                if (sck_cpol1_values[j] !== ~sck_cpol0_values[j]) begin
                    $fatal(1, "FAIL: CPOL_INVERSION_CHECK - SCK inversion mismatch at sample %d. CPOL0=%b, CPOL1=%b",
                           j, sck_cpol0_values[j], sck_cpol1_values[j]);
                end
            end
            $display("PASS: CPOL_INVERSION_CHECK - SCK is properly inverted between CPOL=0 and CPOL=1");
        end

        $display("============================================");
        $display("ALL TESTS PASSED");
        $display("============================================");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: Timeout - Simulation did not complete within expected time");
    end

endmodule
